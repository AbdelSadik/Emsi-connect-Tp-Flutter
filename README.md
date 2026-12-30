# EMSI Connect

Application Flutter avec backend FastAPI, Supabase, Groq et recherche documentaire RAG.

## Prerequis

- Flutter SDK et Dart
- Python 3.11 ou plus recent
- Un projet Supabase
- Une cle API Groq
- Chrome pour le lancement Web

Verifier les installations :

```powershell
flutter doctor -v
python --version
```

## 1. Configurer Supabase

Dans le SQL Editor de votre projet Supabase, executer dans cet ordre :

1. `backend/supabase_tp8.sql`
2. `backend/supabase_tp9.sql`

Dans `backend/.env`, utiliser les variables de `backend/.env.example` :

```env
GROQ_API_KEY=votre_cle_groq
SUPABASE_URL=https://votre-projet.supabase.co
SUPABASE_SERVICE_ROLE_KEY=votre_cle_service_role

GROQ_MODEL=llama-3.3-70b-versatile
EMBEDDING_MODEL=intfloat/multilingual-e5-large
MATCH_COUNT=5
MATCH_THRESHOLD=0.45
TEMPERATURE=0.3
TOP_P=0.9
MAX_TOKENS=512
```

`SUPABASE_URL` doit être l'URL racine du projet Supabase (`https://<projet>.supabase.co`), sans `/rest/v1`.

Creer le fichier depuis PowerShell :

```powershell
Copy-Item backend\.env.example backend\.env
notepad backend\.env
```

Ne jamais publier `SUPABASE_SERVICE_ROLE_KEY` ni la cle Groq dans Git ou dans le code Flutter.

## 2. Installer les dependances Flutter

Depuis la racine du projet :

```powershell
flutter pub get
```

## 3. Installer et demarrer le backend

Depuis la racine du projet :

```powershell
cd backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m pip install -r requirements-dev.txt
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Verifier l'API :

```text
http://127.0.0.1:8000/health
http://127.0.0.1:8000/docs
```

Reponse attendue de `/health` :

```json
{"status":"ok"}
```

Pour les relances suivantes, il suffit d'activer l'environnement puis de lancer Uvicorn :

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

## 4. Indexer le PDF EMSI pour le RAG

Verifier que le fichier existe :

```text
backend/documents/Brochure-EMSI.pdf
```

Dans le terminal backend active :

```powershell
python test_embeddings.py
python test_extraction.py 4
python ingest_documents.py
python test_rag.py
```

Le premier chargement du modele d'embeddings peut telecharger environ 2,2 Go.

## 5. Demarrer Flutter

Dans un nouveau terminal, depuis la racine :

### Chrome

```powershell
flutter run -d chrome --web-port=3000
```

### Emulateur Android

Le code Flutter utilise `127.0.0.1:8000` par defaut. Dans l'emulateur Android, l'adresse Windows hote est `10.0.2.2:8000` :

```powershell
flutter emulators
flutter emulators --launch <id_emulateur>
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

### Windows desktop

```powershell
flutter run -d windows
```

Lister les appareils disponibles :

```powershell
flutter devices
```

## 6. Tests

Tests Flutter :

```powershell
flutter test
flutter analyze
```

Tests backend sans appel reseau :

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
pytest
```

## 7. Depannage

- `GROQ_API_KEY manquante` : verifier `backend/.env`.
- Erreur Supabase au demarrage : verifier les variables `SUPABASE_URL` et `SUPABASE_SERVICE_ROLE_KEY`.
- `Authentification requise` ou `401` : reconnecter l'utilisateur dans Flutter.
- Flutter ne joint pas le backend : verifier que Uvicorn tourne sur le port `8000`.
- Android : utiliser `http://10.0.2.2:8000`, pas `127.0.0.1`.
- Chrome : l'origine autorisee est `localhost` ou `127.0.0.1`, avec port dynamique.
- Premiere utilisation RAG : attendre le telechargement complet du modele d'embeddings.

## TP10 - Assistant vocal, avatar et localisation

### Supabase

Exécuter le contenu supplémentaire de `backend/supabase_tp9.sql`, notamment la colonne
`campus_id` ajoutée aux séances du planning :

```sql
alter table public.planning_sessions
  add column if not exists campus_id text;
```

### Dépendances ajoutées

Les nouveaux composants utilisent les packages suivants :

```powershell
flutter pub add speech_to_text flutter_tts geolocator flutter_map latlong2 shared_preferences url_launcher
flutter pub get
```

### Permissions

- Android : microphone et localisation configurés dans `android/app/src/main/AndroidManifest.xml`.
- iOS : descriptions configurées dans `ios/Runner/Info.plist`.
- Les positions ne sont acquises qu'à la demande.
- Les fichiers audio temporaires ne sont pas conservés durablement.

### Démarrage du TP10

Dans un terminal backend :

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Dans un terminal Flutter :

```powershell
flutter run -d chrome --web-port=3000
```

Pour l'émulateur Android :

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Pour un téléphone Android physique, remplacer `10.0.2.2` par l'adresse IPv4 locale de l'ordinateur :

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

Le téléphone et l'ordinateur doivent être sur le même réseau. Remplacer `192.168.1.10` par l'adresse de l'ordinateur.

### Fonctionnalités principales

- Microphone français avec transcription affichée et correction avant envoi.
- Synthèse vocale locale, vitesse réglable, arrêt et réécoute.
- Avatar animé piloté par les états Idle, Listening, Thinking, Speaking, Interrupted et Error.
- Carte OpenStreetMap avec position utilisateur, marqueurs EMSI et classement par proximité.
- Calcul de distance à vol d'oiseau avec la formule Haversine.
- Campuses enregistrés dans le référentiel Flutter/backend.
- Association d'un campus aux séances depuis le formulaire Planning.
- Outils géographiques exposés par `/geo/tools`, `/geo/campuses`, `/geo/nearest`,
  `/geo/distance` et `/geo/next-course`.

### Tests

```powershell
flutter analyze
flutter test
cd backend
python -m pytest
```
