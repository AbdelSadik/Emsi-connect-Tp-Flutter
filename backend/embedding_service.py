"""Service d'embeddings local (sans Ollama).

Le sujet utilise BGE-M3 via Ollama. Comme nous n'utilisons pas Ollama, on
utilise ici un modèle multilingue de même dimension (1024) exécuté
localement avec fastembed (ONNX) : intfloat/multilingual-e5-large.
La table document_chunks (vector(1024)) reste donc inchangée.

Le modèle (~2,2 Go) est téléchargé automatiquement au premier appel.
"""
import asyncio
import os

from dotenv import load_dotenv
from fastembed import TextEmbedding

load_dotenv()

EMBEDDING_MODEL = os.getenv("EMBEDDING_MODEL", "intfloat/multilingual-e5-large")
EMBEDDING_DIM = 1024

_model = None


def _get_model():
    global _model
    if _model is None:
        _model = TextEmbedding(model_name=EMBEDDING_MODEL)
    return _model


def _prefix(kind: str) -> str:
    # Les modèles E5 attendent les préfixes « query: » / « passage: ».
    if "e5" in EMBEDDING_MODEL.lower():
        return "query: " if kind == "query" else "passage: "
    return ""


def _embed_sync(texts, kind):
    model = _get_model()
    prefix = _prefix(kind)
    vectors = [v.tolist() for v in model.embed([prefix + t for t in texts])]
    if len(vectors) != len(texts) or any(len(v) != EMBEDDING_DIM for v in vectors):
        raise ValueError("Embeddings invalides (dimension différente de 1024)")
    return vectors


async def generate_embeddings(texts, kind="passage"):
    """Vectorise une liste de textes (kind = 'passage' ou 'query')."""
    return await asyncio.to_thread(_embed_sync, texts, kind)


async def generate_embedding(text, kind="query"):
    return (await generate_embeddings([text], kind))[0]


def to_pgvector(vector) -> str:
    """Format texte attendu par pgvector : [0.1,0.2,...]"""
    return "[" + ",".join(f"{x:.8f}" for x in vector) + "]"
