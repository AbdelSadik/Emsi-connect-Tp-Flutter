# TP8 - RAG EMSI Connect (Groq + Supabase pgvector)

Extraire ce zip A LA RACINE du projet Flutter (fusion avec backend/ et lib/).

## 1. Supabase
Executer backend/supabase_tp8.sql dans SQL Editor.

## 2. Backend (terminal dans backend, venv active)
python -m pip install pymupdf supabase python-dotenv fastembed
python -m pip freeze > requirements.txt

- Copier .env.example vers .env et ajouter (en plus de GROQ_API_KEY) :
  SUPABASE_URL et SUPABASE_SERVICE_ROLE_KEY (cle secrete, backend uniquement).
- Placer Brochure-EMSI.pdf dans backend/documents/

## 3. Tests dans l'ordre
python test_embeddings.py          # dimension 1024 (1er lancement : telechargement ~2,2 Go)
python test_extraction.py 4        # texte de la page 4 (essayer aussi 11)
python ingest_documents.py         # indexation (config B 800/150)
python test_rag.py                 # recherche semantique
python -m uvicorn main:app --reload

## 4. Defis
- Defi 2 : python ingest_documents.py --size 400 --overlap 50  (A) / --size 1200 --overlap 200 (C)
- Defi 3 : MATCH_COUNT et MATCH_THRESHOLD dans .env (aucune reindexation)
- Defi 4 : TEMPERATURE, TOP_P, MAX_TOKENS dans .env
- Defi 1 et 5 : deja implementes (selecteur Flutter, query rewriting)

## 5. Flutter
flutter run -d chrome --web-port=3000
