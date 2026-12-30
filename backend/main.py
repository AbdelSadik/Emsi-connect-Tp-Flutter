import re
from datetime import datetime
from typing import Literal, Optional

import httpx
from fastapi import Depends, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from auth import current_user
from groq_service import generate_answer, rewrite_question
from planning_agent import PlanningAgent, Reply, detect_decision
from planning_nlu import extract_intent, route_message
from planning_repo import SupabaseRepo
from rag_service import build_context, retrieve_documents
from geo_service import CAMPUSES, campuses_sorted, geotools, get_campus, haversine_meters

app = FastAPI(title="EMSI Connect AI API")

app.add_middleware(
    CORSMiddleware,
    # Flutter Web utilise un port aléatoire (sauf --web-port) : on accepte
    # localhost / 127.0.0.1 sur n'importe quel port (développement uniquement).
    allow_origins=[
        "http://localhost:3000",
        "http://127.0.0.1:3000",
    ],
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type", "Authorization"],
)

PREFIX = re.compile(r"^@emsi\s+", re.IGNORECASE)

agent = PlanningAgent(SupabaseRepo(), extract_intent)


class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=8000)


class ChatRequest(BaseModel):
    messages: list[ChatMessage] = Field(min_length=1, max_length=30)
    # general | emsi | planning | auto (bonus : assistant unifié)
    mode: Optional[Literal["general", "emsi", "planning", "auto"]] = None
    conversation_id: Optional[str] = Field(default=None, max_length=64)
    latitude: Optional[float] = Field(default=None, ge=-90, le=90)
    longitude: Optional[float] = Field(default=None, ge=-180, le=180)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/geo/campuses")
def geo_campuses(uid: str = Depends(current_user)):
    return {"campuses": CAMPUSES}


@app.get("/geo/nearest")
def geo_nearest(latitude: float, longitude: float, uid: str = Depends(current_user)):
    ranked = campuses_sorted(latitude, longitude)
    return {"campus": ranked[0], "campuses": ranked}


@app.get("/geo/distance")
def geo_distance(
    campus_id: str,
    latitude: float,
    longitude: float,
    uid: str = Depends(current_user),
):
    campus = get_campus(campus_id)
    if campus is None:
        raise HTTPException(404, "Campus EMSI inconnu")
    distance = haversine_meters(
        latitude, longitude, campus["latitude"], campus["longitude"]
    )
    return {
        "campus": campus,
        "distance_m": round(distance),
        "calculation": "haversine",
    }


@app.get("/geo/tools")
def geo_tools(uid: str = Depends(current_user)):
    return {"tools": geotools()}


@app.get("/geo/next-course")
def geo_next_course(
    latitude: float,
    longitude: float,
    uid: str = Depends(current_user),
):
    sessions = SupabaseRepo().list_sessions(uid)
    now = datetime.now()
    upcoming = []
    for session in sessions:
        start = datetime.combine(session.date, datetime.min.time()).replace(
            hour=session.start // 60,
            minute=session.start % 60,
        )
        if start >= now:
            upcoming.append((start, session))
    if not upcoming:
        return {"session": None, "campus": None, "distance_m": None}
    _, session = min(upcoming, key=lambda item: item[0])
    campus = get_campus(session.campus_id) if session.campus_id else None
    distance = None
    if campus is not None:
        distance = round(haversine_meters(
            latitude, longitude, campus["latitude"], campus["longitude"]
        ))
    return {"session": {
        "id": session.id,
        "title": session.title,
        "date": session.date.isoformat(),
        "start": session.start,
        "campus_id": session.campus_id,
    }, "campus": campus, "distance_m": distance}


def _groq_error_message(response: httpx.Response) -> str:
    try:
        return response.json()["error"]["message"]
    except Exception:
        return response.text[:200]


# ------------------------------------------------------- modes existants
async def _answer_general(messages):
    return await generate_answer(messages)


async def _answer_rag(messages, question):
    """TP7/TP8 : assistant documentaire (reformulation + recherche + génération)."""
    history = [
        {"role": m["role"], "content": PREFIX.sub("", m["content"])}
        for m in messages[:-1]
    ]
    standalone = await rewrite_question(history, question) if history else question
    documents = await retrieve_documents(standalone)
    if not documents:
        return "Aucun passage pertinent trouvé."
    answer = await generate_answer(
        [{"role": "user", "content": standalone}],
        context=build_context(documents),
    )
    pages = sorted({d["page_number"] for d in documents})
    return answer + (
        "\n\nPages consultées (Brochure-EMSI.pdf) : " + ", ".join(map(str, pages))
    )


def _with_question(messages, question):
    return [*messages[:-1], {"role": "user", "content": question}]


@app.post("/chat")
async def chat(request: ChatRequest, uid: str = Depends(current_user)):
    try:
        messages = [m.model_dump() for m in request.messages]
        question = messages[-1]["content"].strip()
        conv = request.conversation_id

        if messages[-1]["role"] != "user" or not question:
            raise HTTPException(400, "Question utilisateur attendue")

        mode = request.mode
        if mode is None:  # compatibilité TP8 : préfixe @emsi
            mode = "emsi" if question.lower().startswith("@emsi") else "general"

        if mode == "emsi":
            question = PREFIX.sub("", question).strip()
            if not question or question.lower() == "@emsi":
                raise HTTPException(400, "Question documentaire manquante")
            answer, suggestions = await _answer_rag(messages, question), []

        elif mode == "planning":
            r: Reply = await agent.handle(uid, conv, messages[:-1], question)
            answer, suggestions = r.answer, r.suggestions

        elif mode == "auto":
            answer, suggestions = await _answer_auto(
                uid, conv, messages, question, request.latitude, request.longitude
            )

        else:
            answer, suggestions = await _answer_general(messages), []

        return {
            "answer": answer,
            "suggestions": suggestions,
            "pending_action": await agent.latest_pending_info(uid, conv),
        }

    except HTTPException:
        raise
    except Exception as error:
        raise _to_http_error(error)


async def _answer_auto(uid, conv, messages, question, latitude=None, longitude=None):
    """Bonus : le routeur choisit général / RAG / planning, éventuellement les trois."""
    geo_keywords = (
        "où suis-je", "ou suis-je", "coordonnées", "coordonnees",
        "campus", "distance", "position", "géolocalisation", "geolocalisation",
    )
    if any(word in question.lower() for word in geo_keywords):
        if latitude is None or longitude is None:
            return (
                "Votre position n'est pas disponible. Activez la localisation "
                "dans la rubrique Campus puis renouvelez votre demande.",
                [],
            )
        if "prochain cours" in question.lower():
            sessions = SupabaseRepo().list_sessions(uid)
            now = datetime.now().replace(second=0, microsecond=0)
            upcoming = []
            for session in sessions:
                start = datetime.combine(session.date, datetime.min.time()).replace(
                    hour=session.start // 60,
                    minute=session.start % 60,
                )
                if start >= now:
                    upcoming.append((start, session))
            if not upcoming:
                return "Vous n'avez aucun prochain cours enregistré.", []
            _, session = min(upcoming, key=lambda item: item[0])
            campus = get_campus(session.campus_id) if session.campus_id else None
            if campus is None:
                return (
                    f"Votre prochain cours est « {session.title} », mais aucun "
                    "campus n'est associé à cette séance.",
                    [],
                )
            distance = haversine_meters(
                latitude, longitude, campus["latitude"], campus["longitude"]
            )
            return (
                f"Votre prochain cours « {session.title} » se déroule au "
                f"{campus['name']}. Il est à environ {distance / 1000:.1f} km "
                "à vol d'oiseau de votre position.",
                [],
            )
        ranked = campuses_sorted(latitude, longitude)
        nearest = ranked[0]
        if "campus" in question.lower() and (
            "plus proche" in question.lower() or "où suis-je" in question.lower()
        ):
            return (
                f"Le campus EMSI le plus proche est {nearest['name']} à "
                f"{nearest['distance_m'] / 1000:.1f} km.",
                [],
            )
        return (
            f"Votre position est {latitude:.5f}, {longitude:.5f}. "
            f"Le campus EMSI le plus proche est {nearest['name']}",
            [],
        )
    pending = await agent.latest_pending_info(uid, conv)
    if pending and detect_decision(question):
        r = await agent.handle(uid, conv, messages[:-1], question)
        return r.answer, r.suggestions

    parts = await route_message(messages[:-1], question, has_pending=bool(pending))
    answers, suggestions = [], []
    for part in parts:
        sub = _with_question(messages, part["question"])
        if part["route"] == "planning":
            r = await agent.handle(uid, conv, sub[:-1], part["question"])
            answers.append(r.answer)
            suggestions += r.suggestions
        elif part["route"] == "rag":
            answers.append(await _answer_rag(sub, part["question"]))
        else:
            answers.append(await _answer_general(sub))
    return "\n\n".join(answers), suggestions


# ------------------------------------------------ confirmation (boutons)
@app.post("/planning/actions/{action_id}/confirm")
async def confirm_action(action_id: str, uid: str = Depends(current_user)):
    try:
        r = await agent.confirm(uid, action_id)
        return {"answer": r.answer}
    except Exception as error:
        raise _to_http_error(error)


@app.post("/planning/actions/{action_id}/cancel")
async def cancel_action(action_id: str, uid: str = Depends(current_user)):
    try:
        r = await agent.cancel(uid, action_id)
        return {"answer": r.answer}
    except Exception as error:
        raise _to_http_error(error)


@app.get("/planning/pending")
async def pending_action(conversation_id: str, uid: str = Depends(current_user)):
    try:
        return {"pending_action": await agent.latest_pending_info(uid, conversation_id)}
    except Exception as error:
        raise _to_http_error(error)


# --------------------------------------------------------------- erreurs
def _to_http_error(error: Exception) -> HTTPException:
    if isinstance(error, HTTPException):
        return error
    if isinstance(error, RuntimeError):
        return HTTPException(500, str(error))
    if isinstance(error, httpx.TimeoutException):
        return HTTPException(504, "Temps de traitement dépassé")
    if isinstance(error, httpx.ConnectError):
        return HTTPException(503, "Service injoignable (vérifiez internet)")
    if isinstance(error, httpx.HTTPStatusError):
        status = error.response.status_code
        if status in (401, 403):
            return HTTPException(502, "Clé API Groq invalide ou refusée")
        if status == 429:
            return HTTPException(
                429, "Limite de requêtes Groq atteinte, réessayez dans un instant"
            )
        return HTTPException(
            502, f"Erreur Groq ({status}) : {_groq_error_message(error.response)}"
        )
    if isinstance(error, httpx.HTTPError):
        return HTTPException(502, "Erreur de communication")
    print("Erreur backend :", type(error).__name__, error)
    return HTTPException(500, f"Erreur interne ({type(error).__name__})")
