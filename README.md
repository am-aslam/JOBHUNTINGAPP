# JobHunter – Job Hunting Automation App

> Automate your remote job search: Find USD-paying remote jobs, tailor your resume, send application emails at 9 AM, and track replies — all from a Flutter mobile app.

---

## Architecture

```
JOBHUNTINGAPP/
├── backend/
│   ├── main.py              # FastAPI app (14 endpoints)
│   ├── db.py                # SQLite database handler
│   ├── job_service.py       # Job fetching (RemoteOK + mock)
│   ├── resume_service.py    # Resume tailoring + cover letter
│   ├── email_service.py     # Gmail SMTP sender
│   ├── scheduler.py         # APScheduler (8 AM / 9 AM)
│   ├── test_backend.py      # Module smoke tests
│   ├── requirements.txt
│   └── .env.example
│
└── flutter_app/
    ├── lib/
    │   ├── main.dart
    │   ├── theme.dart
    │   ├── models/models.dart
    │   ├── providers/app_provider.dart
    │   ├── services/api_service.dart
    │   └── screens/
    │       ├── dashboard_screen.dart
    │       ├── jobs_screen.dart
    │       ├── resume_screen.dart
    │       ├── applications_screen.dart
    │       └── settings_screen.dart
    ├── android/
    │   ├── app/
    │   │   ├── build.gradle         # Signing config wired in
    │   │   ├── jobhunter-release.jks  # Release keystore (pre-generated)
    │   │   └── src/main/
    │   │       ├── AndroidManifest.xml
    │   │       ├── kotlin/com/jobhunter/app/MainActivity.kt
    │   │       └── res/             # Icons (all densities)
    │   ├── key.properties           # Keystore credentials
    │   └── gradle/wrapper/
    └── pubspec.yaml
```

---

## Backend Setup

```bash
cd backend
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env
```

Edit `.env`:
```env
SENDER_EMAIL=your_gmail@gmail.com
SENDER_PASSWORD=xxxx xxxx xxxx xxxx   # Gmail App Password (16 chars)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SCHEDULER_TIMEZONE=Asia/Kolkata
```

Start backend:
```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
# API docs: http://localhost:8000/docs
```

---

## Flutter Setup

```bash
cd flutter_app
flutter pub get
flutter run
```

Set backend URL in the app Settings tab:
- Android Emulator: `http://10.0.2.2:8000`
- Physical device: `http://192.168.x.x:8000`

---

## Build Release APK (3 options)

### Option A — One command (recommended)
```bash
./build_apk.sh
# Output: JobHunter-release.apk in root folder
```

### Option B — Manual Flutter command
```bash
cd flutter_app
flutter build apk --release
# Output: flutter_app/build/app/outputs/flutter-apk/app-release.apk
```

### Option C — GitHub Actions cloud build (no local Flutter needed)
```bash
# 1. Push secrets to GitHub
./setup_github_secrets.sh

# 2. Push a version tag to trigger the build
./push_and_release.sh tag v1.0

# GitHub Actions builds APK and creates a release automatically
# Monitor: https://github.com/am-aslam/JOBHUNTINGAPP/actions
```

---

## GitHub Deployment

### First push
```bash
git init
git remote add origin https://github.com/am-aslam/JOBHUNTINGAPP.git
git branch -M main
git add .
git commit -m "Initial MVP build"
git push -u origin main
```

### Shortcut scripts
```bash
./push_and_release.sh              # Push code only
./push_and_release.sh tag v1.0     # Push + tag + cloud APK build
./push_and_release.sh release      # Push + build locally + GitHub release
```

---

## Keystore Info

A release keystore has been pre-generated at:
`flutter_app/android/app/jobhunter-release.jks`

Credentials (change these for production):
- Store password: `jobhunter2024`
- Key password: `jobhunter2024`
- Key alias: `jobhunter`

For GitHub Actions cloud builds, upload the keystore as a secret:
```bash
./setup_github_secrets.sh
```

---

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/stats` | Dashboard statistics |
| GET | `/api/jobs` | List all jobs |
| POST | `/api/jobs/fetch` | Trigger job fetch |
| POST | `/api/resume/upload` | Upload resume |
| GET | `/api/resume` | Get current resume |
| POST | `/api/apply` | Queue job application |
| GET | `/api/applications` | List applications |
| GET | `/api/emails` | Email history |
| POST | `/api/emails/send-now` | Send pending emails |
| POST | `/api/emails/test` | Send test email |
| GET | `/api/scheduler/status` | Scheduler info |

---

## Scheduler

| Time | Action |
|---|---|
| 8:00 AM | Fetch new remote jobs from RemoteOK |
| 9:00 AM | Send all queued application emails |

Timezone configurable via `SCHEDULER_TIMEZONE` in `.env` (default: `Asia/Kolkata`).

---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile Frontend | Flutter 3.x + Provider |
| Backend API | Python FastAPI |
| Database | SQLite |
| Email | Gmail SMTP |
| Scheduler | APScheduler |
| Job Source | RemoteOK API + mock fallback |
| CI/CD | GitHub Actions |

---

## Roadmap

- [ ] HR email finder (Hunter.io API)
- [ ] IMAP reply tracking
- [ ] Follow-up automation (Day 5, Day 10)
- [ ] LLM resume tailoring (Claude/OpenAI)
- [ ] PDF resume generation
- [ ] LinkedIn Easy Apply automation
