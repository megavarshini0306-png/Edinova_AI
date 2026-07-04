# Edinova AI — Intelligent Resume Analyzer & Career Recommendation System

> Final Year Project | AI + Full Stack | Flutter + Python Flask + NLP + ML

---

## Project Overview

**Edinova AI** is an intelligent career assistant for students. It analyses resumes, recommends suitable jobs, identifies skill gaps, generates personalised learning roadmaps, prepares users for interviews, detects fake job postings, and calculates career readiness — all powered by AI and NLP.

---

## Features

| # | Module | Description |
|---|--------|-------------|
| 1 | **Resume Analyzer** | Upload PDF → extract text, detect skills using NLP, score resume (0–100) |
| 2 | **Job Recommendation** | TF-IDF + Cosine Similarity matching against 20 job roles; shows confidence % |
| 3 | **Skill Gap Analyzer** | Compare user skills vs target role; shows owned vs missing skills |
| 4 | **Learning Roadmap** | Priority-sorted learning plan with topics + resources for each missing skill |
| 5 | **Interview Preparation** | Role-specific technical + HR questions with copy-to-clipboard |
| 6 | **Fake Job Detection** | Scans job descriptions for red flags, suspicious keywords, missing info |
| 7 | **Career Readiness Score** | Weighted score: skill diversity + resume quality + job alignment |
| 8 | **Dashboard UI** | Professional dark-themed dashboard linking all modules |

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter (Dart) — cross-platform (Android, iOS, Web, Desktop) |
| Backend | Python Flask (REST API) |
| AI/ML | Scikit-learn, TF-IDF, Cosine Similarity, NLP (regex-based skill extraction) |
| PDF Parsing | pdfplumber |
| Visualisation | fl_chart, percent_indicator |
| Fonts | Google Fonts (Poppins) |

---

## Project Structure

```
Edinova_AI/
├── backend/
│   ├── app.py              # Flask API (all 9 endpoints)
│   ├── skills.txt          # Master skills list (80+ skills)
│   ├── requirements.txt    # Python dependencies
│   └── uploads/            # Temporary PDF storage (auto-created)
├── dataset/
│   └── jobs.csv            # 20 job roles with skills, companies, descriptions
├── frontend/
│   └── edinova_app/
│       ├── lib/
│       │   ├── main.dart
│       │   ├── services/
│       │   │   └── api_service.dart       # HTTP client
│       │   ├── utils/
│       │   │   ├── app_theme.dart         # Design tokens
│       │   │   └── widgets.dart           # Shared UI components
│       │   └── screens/
│       │       ├── resume_screen.dart
│       │       ├── dashboard_screen.dart
│       │       ├── job_recommendation_screen.dart
│       │       ├── skill_gap_screen.dart
│       │       ├── learning_roadmap_screen.dart
│       │       ├── interview_screen.dart
│       │       ├── fake_job_screen.dart
│       │       └── career_readiness_screen.dart
│       └── pubspec.yaml
├── setup.bat               # One-click setup script
└── README.md
```

---

## Installation & Setup

### Prerequisites
- Python 3.9+
- Flutter SDK 3.x
- pip

### Step 1 — Clone / Open the project
Open the `Edinova_AI` folder in your IDE.

### Step 2 — Backend setup (run once)
```cmd
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
python -c "import nltk; nltk.download('punkt'); nltk.download('stopwords')"
```

### Step 3 — Flutter setup (run once)
```cmd
cd frontend\edinova_app
flutter pub get
```

---

## Running the Application

### Start the Backend
```cmd
cd backend
venv\Scripts\activate
python app.py
```
Backend runs at: **http://127.0.0.1:5000**

### Start the Flutter App

**For Chrome (web):**
```cmd
cd frontend\edinova_app
flutter run -d chrome
```

**For Android device/emulator:**
```cmd
flutter run
```

**For Windows desktop:**
```cmd
flutter run -d windows
```

---

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/` | Health check |
| POST | `/analyze_resume` | Upload PDF, get skills + score |
| POST | `/recommend_jobs` | Get top 5 job matches |
| POST | `/skill_gap` | Skills owned vs missing for a role |
| POST | `/learning_roadmap` | Learning plan for missing skills |
| POST | `/interview_questions` | Technical + HR interview questions |
| POST | `/fake_job_detection` | Detect suspicious job descriptions |
| POST | `/career_readiness` | Overall readiness score |
| GET | `/skills_list` | Full master skills list |

---

## How It Works

### Resume Analysis
1. User uploads PDF resume
2. `pdfplumber` extracts all text
3. NLP regex matching detects 80+ technical skills
4. Resume score is computed from: skills (40%) + sections (30%) + content richness (30%)

### Job Recommendation (TF-IDF + Cosine Similarity)
1. User's skill set is converted to a text string
2. Job dataset skills are vectorized using TF-IDF
3. Cosine similarity ranks all 20 jobs
4. Top 5 matches are returned with confidence %

### Skill Gap Analysis
1. User selects a target role
2. Backend finds the role's required skills from `jobs.csv`
3. Set difference identifies missing skills
4. Gap and match percentages are calculated

### Fake Job Detection
- Scans for 20+ suspicious keywords (e.g., "guaranteed salary", "processing fee")
- Checks for missing essential info (salary, qualifications, contact)
- Risk score = suspicious keywords (70%) + missing info (30%)

---

## Viva Questions & Answers

**Q1. What AI techniques did you use in this project?**
A: TF-IDF (Term Frequency–Inverse Document Frequency) for vectorising skills text, Cosine Similarity for measuring job-match distance, and regex-based NLP for skill extraction from unstructured resume text.

**Q2. Why TF-IDF over simple keyword matching for job recommendation?**
A: TF-IDF accounts for the relative importance of skills across all job descriptions, not just their presence. Rare but important skills like "kubernetes" get higher weight than common ones like "python".

**Q3. How does the Cosine Similarity work in your system?**
A: We represent both the user's skills and each job's required skills as TF-IDF vectors in a high-dimensional space. The cosine of the angle between vectors measures their similarity — a value of 1 means identical, 0 means no overlap.

**Q4. How does fake job detection work?**
A: It uses a rule-based NLP approach — scanning for red-flag phrases (e.g., "send money first", "no interview required") and checking for missing essential information like contact details, salary range, and qualifications.

**Q5. What is pdfplumber and why did you use it?**
A: pdfplumber is a Python library that extracts text from PDFs while preserving layout. It handles multi-column resumes better than PyPDF2 and supports table extraction.

**Q6. How did you calculate the resume score?**
A: The score (0–100) is a weighted sum: skills detected (40 pts max), presence of key sections like education/experience/projects (30 pts max), and content richness/word count (30 pts max).

**Q7. What is Flutter and why use it for the frontend?**
A: Flutter is Google's open-source UI framework using Dart. It produces native-compiled apps for mobile, web, and desktop from a single codebase, making it ideal for cross-platform projects.

**Q8. How is the career readiness score calculated?**
A: Weighted average: Skill Diversity (30%) + Resume Quality (35%) + Job Role Alignment (35%). This reflects that resume quality and role fit are the most important hiring factors.

**Q9. What are the limitations of this project?**
A: Current skill extraction is pattern-based (not deep learning), so context-aware skills (e.g., "React" in a non-technical sentence) may be false positives. The job dataset is limited to 20 roles. A production system would use a larger dataset and a fine-tuned BERT model for skill extraction.

**Q10. How would you scale this for production?**
A: Replace the in-memory job matching with a vector database (e.g., Pinecone), use a fine-tuned NLP model (e.g., BERT) for skill extraction, add a proper database (PostgreSQL), add authentication, and deploy the backend to AWS/GCP with Docker + Kubernetes.

**Q11. What is CORS and why is it needed here?**
A: CORS (Cross-Origin Resource Sharing) is a browser security feature that blocks requests from a different origin. Since Flutter Web runs on a different port than Flask, we use flask-cors to allow these cross-origin requests.

**Q12. How does the learning roadmap prioritize skills?**
A: Skills are assigned a priority (1=High, 2=Medium, 3=Low) based on industry demand. Foundational skills like Python and SQL are Priority 1. Specialized skills like Kubernetes are Priority 3.

---

## Dependencies

### Python Backend
```
flask==3.0.3           — Web framework
flask-cors==4.0.1      — Cross-origin support for Flutter
pdfplumber==0.11.4     — PDF text extraction
scikit-learn==1.5.1    — TF-IDF, Cosine Similarity
pandas==2.2.2          — Job dataset management
numpy==1.26.4          — Numerical operations
nltk==3.8.1            — Tokenisation
```

### Flutter Frontend
```
http                   — HTTP API calls
file_picker            — PDF file selection
percent_indicator      — Score visualisation
google_fonts           — Poppins font
fl_chart               — Charts
shared_preferences     — Local storage
provider               — State management
lottie                 — Animations
```

---

*Edinova AI — Built with ❤️ as a Final Year Project*
