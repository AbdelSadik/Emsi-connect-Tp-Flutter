"""Pipeline d'indexation : extraction -> chunking -> embeddings -> Supabase.

Usage :
  python ingest_documents.py                       # configuration B (800/150)
  python ingest_documents.py --size 400 --overlap 50    # configuration A
  python ingest_documents.py --size 1200 --overlap 200  # configuration C
"""
import argparse
import asyncio
import time
from pathlib import Path

import pymupdf

from embedding_service import generate_embeddings, to_pgvector
from supabase_service import supabase

PDF_PATH = Path(__file__).parent / "documents" / "Brochure-EMSI.pdf"


def split_text(text, chunk_size, chunk_overlap):
    if not 0 <= chunk_overlap < chunk_size:
        raise ValueError("Chevauchement invalide")

    chunks = []
    start = 0

    while start < len(text):
        end = min(start + chunk_size, len(text))
        chunk = text[start:end].strip()

        if chunk:
            chunks.append(chunk)

        if end == len(text):
            break

        start = end - chunk_overlap

    return chunks


async def main(chunk_size, chunk_overlap, batch_size):
    t0 = time.perf_counter()
    records = []

    # 1. Extraction, nettoyage et chunking (page par page)
    with pymupdf.open(PDF_PATH) as document:
        for page_number, page in enumerate(document, 1):
            text = " ".join(page.get_text(sort=True).split())

            for chunk in split_text(text, chunk_size, chunk_overlap):
                records.append({
                    "source": PDF_PATH.name,
                    "page_number": page_number,
                    "content": chunk,
                })

    if not records:
        raise ValueError("Aucun texte extrait")

    print(f"Configuration : taille={chunk_size}, chevauchement={chunk_overlap}")
    print("Nombre de chunks :", len(records))

    # 2. Vectorisation par lots
    for start in range(0, len(records), batch_size):
        batch = records[start:start + batch_size]
        vectors = await generate_embeddings(
            [r["content"] for r in batch], kind="passage"
        )

        for record, vector in zip(batch, vectors):
            record["embedding"] = to_pgvector(vector)

        print("Embeddings :", start + len(batch), "/", len(records))

    # 3. Suppression de l'ancienne indexation de ce document
    supabase.table("document_chunks").delete().eq("source", PDF_PATH.name).execute()

    # 4. Enregistrement des nouveaux chunks
    for start in range(0, len(records), batch_size):
        supabase.table("document_chunks").insert(
            records[start:start + batch_size]
        ).execute()

    print("Indexation terminée en", round(time.perf_counter() - t0, 2), "secondes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--size", type=int, default=800)
    parser.add_argument("--overlap", type=int, default=150)
    parser.add_argument("--batch", type=int, default=8)
    args = parser.parse_args()

    asyncio.run(main(args.size, args.overlap, args.batch))
