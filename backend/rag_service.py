import asyncio
import os

from embedding_service import generate_embedding, to_pgvector
from supabase_service import supabase

# Modifiables via .env pour le Défi 3 (aucune réindexation nécessaire)
MATCH_COUNT = int(os.getenv("MATCH_COUNT", "5"))
MATCH_THRESHOLD = float(os.getenv("MATCH_THRESHOLD", "0.45"))


async def retrieve_documents(question):
    embedding = await generate_embedding(question, kind="query")

    def search():
        return supabase.rpc(
            "match_documents",
            {
                "query_embedding": to_pgvector(embedding),
                "match_count": MATCH_COUNT,
            },
        ).execute()

    response = await asyncio.to_thread(search)

    return [
        doc for doc in (response.data or [])
        if doc["similarity"] >= MATCH_THRESHOLD
    ]


def build_context(documents):
    return "\n\n".join(
        f"Document : {doc['source']}\n"
        f"Page : {doc['page_number']}\n"
        f"Contenu : {doc['content']}"
        for doc in documents
    )
