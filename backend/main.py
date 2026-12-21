import re
from typing import Literal

import httpx
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from groq_service import generate_answer, rewrite_question
from rag_service import build_context, retrieve_documents

app = FastAPI(title="EMSI Connect AI API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:3000",
        "http://127.0.0.1:3000",
    ],
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)

PREFIX = re.compile(r"^@emsi\s+", re.IGNORECASE)


class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=8000)


class ChatRequest(BaseModel):
    messages: list[ChatMessage] = Field(min_length=1, max_length=30)


@app.get("/health")
def health():
    return {"status": "ok"}


def _groq_error_message(response: httpx.Response) -> str:
    try:
        return response.json()["error"]["message"]
    except Exception:
        return response.text[:200]


@app.post("/chat")
async def chat(request: ChatRequest):
    try:
        messages = [m.model_dump() for m in request.messages]
        question = messages[-1]["content"].strip()

        if messages[-1]["role"] != "user" or not question:
            raise HTTPException(400, "Question utilisateur attendue")

        if question.lower() == "@emsi":
            raise HTTPException(400, "Question documentaire manquante")

        if question.lower().startswith("@emsi "):
            question = PREFIX.sub("", question).strip()

            # Défi 5 : reformulation à partir de l'historique de CETTE conversation
            history = [
                {"role": m["role"], "content": PREFIX.sub("", m["content"])}
                for m in messages[:-1]
            ]
            standalone = (
                await rewrite_question(history, question) if history else question
            )

            documents = await retrieve_documents(standalone)

            if not documents:
                return {"answer": "Aucun passage pertinent trouvé."}

            context = build_context(documents)
            answer = await generate_answer(
                [{"role": "user", "content": standalone}],
                context=context,
            )

            pages = sorted({d["page_number"] for d in documents})
            answer += (
                "\n\nPages consultées (Brochure-EMSI.pdf) : "
                + ", ".join(map(str, pages))
            )
        else:
            answer = await generate_answer(messages)

        return {"answer": answer}

    except HTTPException:
        raise

    except RuntimeError as e:
        raise HTTPException(500, str(e))

    except httpx.TimeoutException:
        raise HTTPException(504, "Temps de traitement dépassé")

    except httpx.ConnectError:
        raise HTTPException(503, "Service injoignable (vérifiez internet)")

    except httpx.HTTPStatusError as e:
        status = e.response.status_code
        if status in (401, 403):
            raise HTTPException(502, "Clé API Groq invalide ou refusée")
        if status == 429:
            raise HTTPException(
                429, "Limite de requêtes Groq atteinte, réessayez dans un instant"
            )
        raise HTTPException(
            502, f"Erreur Groq ({status}) : {_groq_error_message(e.response)}"
        )

    except httpx.HTTPError:
        raise HTTPException(502, "Erreur de communication")

    except Exception as error:
        print("Erreur backend :", type(error).__name__, error)
        raise HTTPException(500, f"Erreur interne ({type(error).__name__})")
