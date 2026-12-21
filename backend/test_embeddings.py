import asyncio

from embedding_service import generate_embedding


async def main():
    for text in [
        "Intelligence artificielle",
        "L'EMSI est une école d'ingénieurs située à Casablanca.",
        "Un texte beaucoup plus long. " * 30,
    ]:
        vector = await generate_embedding(text)
        print("Texte :", text[:50], "...")
        print("Dimension :", len(vector))
        print("Vecteur :", vector[:5])
        print()


asyncio.run(main())
