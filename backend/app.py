"""
Edinova AI Backend - Flask API Server
======================================
Provides all AI-powered career analysis endpoints:
 - /analyze_resume       : PDF upload, skill extraction, resume scoring
 - /recommend_jobs       : TF-IDF cosine similarity job matching
 - /skill_gap            : Missing skills vs required industry skills
 - /learning_roadmap     : Topic-wise learning plan for missing skills
 - /interview_questions  : Role-based technical + HR questions
 - /fake_job_detection   : Suspicious job description detector
 - /career_readiness     : Overall career readiness score
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
import pdfplumber
import pandas as pd
import numpy as np
import os
import re
import nltk
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

# ---------------------------------------------------------------------------
# App Initialisation
# ---------------------------------------------------------------------------
app = Flask(__name__)
CORS(app)  # Allow Flutter web/mobile to call this API

# Download NLTK data silently (only first run)
try:
    nltk.data.find("tokenizers/punkt")
except LookupError:
    nltk.download("punkt", quiet=True)
try:
    nltk.data.find("corpora/stopwords")
except LookupError:
    nltk.download("stopwords", quiet=True)

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATASET_PATH = os.path.join(BASE_DIR, "..", "dataset", "jobs.csv")
SKILLS_PATH = os.path.join(BASE_DIR, "skills.txt")
UPLOAD_FOLDER = os.path.join(BASE_DIR, "uploads")
os.makedirs(UPLOAD_FOLDER, exist_ok=True)


# ---------------------------------------------------------------------------
# Load dataset and skills list
# ---------------------------------------------------------------------------
def load_jobs():
    """
    Load jobs CSV and return a DataFrame.
    Skills are stored as pipe-separated values (e.g. python|machine learning|sql).
    We keep the raw pipe-separated string AND add a list column for set operations.
    """
    df = pd.read_csv(DATASET_PATH)
    df.columns = df.columns.str.strip()
    df["skills"] = df["skills"].fillna("").str.lower().str.strip()
    # Pre-compute a list of skills per row for gap analysis
    df["skills_list"] = df["skills"].apply(
        lambda s: [x.strip() for x in s.split("|") if x.strip()]
    )
    # TF-IDF needs a single string — replace pipes with spaces
    df["skills_tfidf"] = df["skills"].str.replace("|", " ", regex=False)
    return df


def load_skills():
    """Return the master skills list (lowercase)."""
    with open(SKILLS_PATH, "r") as f:
        return [s.strip().lower() for s in f.readlines() if s.strip()]


JOBS_DF = load_jobs()
MASTER_SKILLS = load_skills()

# ---------------------------------------------------------------------------
# Helper utilities
# ---------------------------------------------------------------------------

def extract_text_from_pdf(filepath: str) -> str:
    """Extract plain text from a PDF file using pdfplumber."""
    text = ""
    with pdfplumber.open(filepath) as pdf:
        for page in pdf.pages:
            page_text = page.extract_text()
            if page_text:
                text += page_text + "\n"
    return text.lower()


def extract_skills_from_text(text: str) -> list:
    """
    Detect technical skills in resume text.
    Matches both single-word and multi-word skills from master list.
    """
    found = []
    for skill in MASTER_SKILLS:
        # Use word-boundary matching for multi-word skills
        pattern = r"\b" + re.escape(skill) + r"\b"
        if re.search(pattern, text):
            found.append(skill)
    return list(set(found))


def calculate_resume_score(skills: list, text: str) -> int:
    """
    Calculate a resume quality score (0-100) based on:
    - Number of skills detected         (40 pts)
    - Presence of key sections           (30 pts)
    - Word count / content richness      (30 pts)
    """
    skill_score = min(40, len(skills) * 4)

    sections = ["experience", "education", "projects", "skills",
                "achievements", "objective", "summary", "certifications"]
    section_hits = sum(1 for s in sections if s in text)
    section_score = min(30, section_hits * 5)

    word_count = len(text.split())
    richness_score = min(30, int(word_count / 20))

    return skill_score + section_score + richness_score


# ---------------------------------------------------------------------------
# Route 1: Health check
# ---------------------------------------------------------------------------
@app.route("/", methods=["GET"])
def home():
    """Health check endpoint."""
    return jsonify({"status": "ok", "message": "Edinova AI Backend Running"})


# ---------------------------------------------------------------------------
# Route 2: Resume Analyzer
# ---------------------------------------------------------------------------
@app.route("/analyze_resume", methods=["POST"])
def analyze_resume():
    """
    Accepts a PDF resume via multipart/form-data (field: 'resume').
    Works with both file-path uploads (mobile) and byte uploads (Flutter Web).
    Returns: extracted skills, resume score, raw text preview.
    """
    if "resume" not in request.files:
        return jsonify({"error": "No resume file uploaded. Make sure the field name is 'resume'."}), 400

    file = request.files["resume"]
    if file.filename == "":
        return jsonify({"error": "Empty filename received."}), 400

    # Sanitise filename and always force .pdf extension
    safe_name = re.sub(r"[^\w\-.]", "_", file.filename)
    if not safe_name.lower().endswith(".pdf"):
        safe_name += ".pdf"

    filepath = os.path.join(UPLOAD_FOLDER, safe_name)
    file.save(filepath)

    try:
        text = extract_text_from_pdf(filepath)

        # If PDF has no extractable text (scanned image), return graceful response
        if len(text.strip()) < 20:
            return jsonify({
                "skills": [],
                "resume_score": 10,
                "text_preview": "",
                "word_count": 0,
                "warning": "Could not extract text from this PDF. It may be a scanned image. Please use a text-based PDF."
            })

        skills = extract_skills_from_text(text)
        score = calculate_resume_score(skills, text)

        return jsonify({
            "skills": skills,
            "resume_score": score,
            "text_preview": text[:500].strip(),
            "word_count": len(text.split())
        })
    except Exception as e:
        return jsonify({"error": f"Failed to process PDF: {str(e)}"}), 500
    finally:
        # Always clean up temp file
        try:
            if os.path.exists(filepath):
                os.remove(filepath)
        except Exception:
            pass


# ---------------------------------------------------------------------------
# Route 3: Job Recommendation (TF-IDF + Cosine Similarity)
# ---------------------------------------------------------------------------
@app.route("/recommend_jobs", methods=["POST"])
def recommend_jobs():
    """
    Accepts JSON: {"skills": ["python", "sql", ...]}
    Returns top 5 job matches with confidence percentage.
    """
    data = request.get_json()
    if not data or "skills" not in data:
        return jsonify({"error": "skills list required"}), 400

    user_skills_str = " ".join(data["skills"]).lower()
    # Use the TF-IDF-friendly column (pipes replaced with spaces)
    job_skills = JOBS_DF["skills_tfidf"].tolist()

    # Build TF-IDF matrix
    corpus = job_skills + [user_skills_str]
    vectorizer = TfidfVectorizer()
    tfidf_matrix = vectorizer.fit_transform(corpus)

    # Cosine similarity between user and each job
    user_vec = tfidf_matrix[-1]
    job_vecs = tfidf_matrix[:-1]
    similarities = cosine_similarity(user_vec, job_vecs).flatten()

    # Build ranked results
    top_indices = similarities.argsort()[::-1][:5]
    recommendations = []
    for idx in top_indices:
        row = JOBS_DF.iloc[idx]
        confidence = round(float(similarities[idx]) * 100, 1)
        companies = [c.strip() for c in str(row.get("company", "")).split()]
        recommendations.append({
            "role": row["role"],
            "skills_required": row["skills_list"],   # list of individual skills
            "companies": companies,
            "confidence": confidence,
            "description": row.get("description", "")
        })

    return jsonify({"recommendations": recommendations})


# ---------------------------------------------------------------------------
# Route 4: Skill Gap Analyzer
# ---------------------------------------------------------------------------
@app.route("/skill_gap", methods=["POST"])
def skill_gap():
    """
    Accepts JSON: {"skills": [...], "role": "Data Scientist"}
    Returns: missing skills, owned skills, gap percentage.
    """
    data = request.get_json()
    if not data or "skills" not in data or "role" not in data:
        return jsonify({"error": "skills and role required"}), 400

    user_skills = set(s.lower().strip() for s in data["skills"])
    target_role = data["role"].lower().strip()

    # Find matching job row
    match = JOBS_DF[JOBS_DF["role"].str.lower() == target_role]
    if match.empty:
        # Fuzzy fallback: partial match
        match = JOBS_DF[JOBS_DF["role"].str.lower().str.contains(target_role.split()[0])]

    if match.empty:
        return jsonify({"error": f"Role '{data['role']}' not found in dataset"}), 404

    row = match.iloc[0]
    # Use the pre-parsed list column so multi-word skills stay intact
    required_skills = set(row["skills_list"])

    owned = user_skills.intersection(required_skills)
    missing = required_skills - user_skills
    gap_percentage = round((len(missing) / len(required_skills)) * 100, 1) if required_skills else 0

    return jsonify({
        "role": row["role"],
        "required_skills": list(required_skills),
        "owned_skills": list(owned),
        "missing_skills": list(missing),
        "gap_percentage": gap_percentage,
        "match_percentage": round(100 - gap_percentage, 1)
    })
# ---------------------------------------------------------------------------
# Route 5: Learning Roadmap Generator
# ---------------------------------------------------------------------------

# Curated learning resources per skill
LEARNING_RESOURCES = {
    "python": {"priority": 1, "duration": "4 weeks",
               "topics": ["Syntax & Data Types", "OOP", "Libraries (NumPy, Pandas)", "File I/O"],
               "resources": ["Python.org Docs", "Automate the Boring Stuff (free book)", "CS50P on edX"]},
    "machine learning": {"priority": 1, "duration": "8 weeks",
                         "topics": ["Supervised Learning", "Unsupervised Learning", "Model Evaluation", "Feature Engineering"],
                         "resources": ["Andrew Ng ML Course (Coursera)", "Hands-On ML (O'Reilly)", "Scikit-Learn Docs"]},
    "deep learning": {"priority": 2, "duration": "8 weeks",
                      "topics": ["Neural Networks", "CNNs", "RNNs", "Transfer Learning"],
                      "resources": ["DeepLearning.ai Specialization", "Fast.ai", "PyTorch Tutorials"]},
    "sql": {"priority": 1, "duration": "3 weeks",
            "topics": ["SELECT Queries", "Joins", "Aggregations", "Stored Procedures", "Indexing"],
            "resources": ["SQLZoo", "Mode Analytics SQL Tutorial", "W3Schools SQL"]},
    "tensorflow": {"priority": 2, "duration": "6 weeks",
                   "topics": ["Tensors", "Keras API", "Model Training", "TF Serving"],
                   "resources": ["TensorFlow.org tutorials", "TF Developer Certificate", "Hands-On ML Book"]},
    "pytorch": {"priority": 2, "duration": "6 weeks",
                "topics": ["Tensors", "Autograd", "nn.Module", "DataLoader"],
                "resources": ["PyTorch.org tutorials", "Fast.ai", "Deep Learning with PyTorch (free book)"]},
    "flutter": {"priority": 1, "duration": "6 weeks",
                "topics": ["Widgets", "State Management", "Navigation", "REST API integration", "Firebase"],
                "resources": ["Flutter.dev docs", "Flutter & Dart Udemy course", "FlutterFire docs"]},
    "docker": {"priority": 2, "duration": "3 weeks",
               "topics": ["Images & Containers", "Dockerfile", "Docker Compose", "Networking"],
               "resources": ["Docker Docs", "Play with Docker", "Docker Mastery (Udemy)"]},
    "aws": {"priority": 2, "duration": "6 weeks",
            "topics": ["EC2", "S3", "Lambda", "RDS", "IAM", "CloudFormation"],
            "resources": ["AWS Training", "A Cloud Guru", "AWS Certified Solutions Architect Guide"]},
    "react": {"priority": 1, "duration": "5 weeks",
              "topics": ["JSX", "Components", "Hooks", "Redux", "React Router"],
              "resources": ["React Docs (react.dev)", "Full Stack Open", "Scrimba React Course"]},
    "javascript": {"priority": 1, "duration": "4 weeks",
                   "topics": ["ES6+", "Async/Await", "DOM", "Fetch API", "TypeScript basics"],
                   "resources": ["MDN Web Docs", "JavaScript.info", "The Odin Project"]},
    "nlp": {"priority": 2, "duration": "6 weeks",
            "topics": ["Tokenisation", "POS Tagging", "NER", "Transformers", "Sentiment Analysis"],
            "resources": ["NLTK Book (free)", "HuggingFace Course", "Stanford NLP Course"]},
    "power bi": {"priority": 2, "duration": "3 weeks",
                 "topics": ["Data Import", "DAX", "Dashboards", "Power Query"],
                 "resources": ["Microsoft Learn Power BI", "Guy in a Cube (YouTube)", "SQLBI"]},
    "kubernetes": {"priority": 3, "duration": "4 weeks",
                   "topics": ["Pods & Deployments", "Services", "Helm", "kubectl"],
                   "resources": ["Kubernetes.io docs", "CKAD Study Guide", "KodeKloud"]},
    "firebase": {"priority": 1, "duration": "2 weeks",
                 "topics": ["Auth", "Firestore", "Storage", "Cloud Functions"],
                 "resources": ["Firebase.google.com docs", "Firebase Udemy Course", "Fireship.io"]},
}

DEFAULT_RESOURCE = {
    "priority": 3, "duration": "3 weeks",
    "topics": ["Core concepts", "Practical projects", "Documentation review"],
    "resources": ["Official documentation", "YouTube tutorials", "Udemy/Coursera courses"]
}


@app.route("/learning_roadmap", methods=["POST"])
def learning_roadmap():
    """
    Accepts JSON: {"missing_skills": ["nlp", "pytorch", ...]}
    Returns: prioritised learning plan for each missing skill.
    """
    data = request.get_json()
    if not data or "missing_skills" not in data:
        return jsonify({"error": "missing_skills list required"}), 400

    missing = data["missing_skills"]
    if not missing:
        return jsonify({"roadmap": [], "message": "No skills to learn — you are already well-equipped!"})

    roadmap = []
    for skill in missing:
        skill_lower = skill.lower()
        info = LEARNING_RESOURCES.get(skill_lower, DEFAULT_RESOURCE)
        roadmap.append({
            "skill": skill,
            "priority": info["priority"],
            "estimated_duration": info["duration"],
            "topics": info["topics"],
            "recommended_resources": info["resources"]
        })

    # Sort by priority (1 = most important)
    roadmap.sort(key=lambda x: x["priority"])
    return jsonify({"roadmap": roadmap, "total_skills_to_learn": len(roadmap)})


# ---------------------------------------------------------------------------
# Route 6: AI Interview Questions Generator
# ---------------------------------------------------------------------------

INTERVIEW_QUESTIONS = {
    "data scientist": {
        "technical": [
            "Explain the bias-variance tradeoff.",
            "What is cross-validation and why is it used?",
            "Difference between supervised and unsupervised learning?",
            "How does a Random Forest work?",
            "What is gradient descent? Explain variants.",
            "How do you handle missing values in a dataset?",
            "What is regularisation (L1 vs L2)?",
            "Explain Principal Component Analysis (PCA).",
            "What metrics would you use for an imbalanced classification problem?",
            "How do you prevent overfitting?"
        ],
        "hr": [
            "Tell me about yourself.",
            "Where do you see yourself in 5 years?",
            "Describe a challenging project and how you solved it.",
            "How do you stay updated with AI/ML trends?",
            "Why do you want to join our company?"
        ]
    },
    "flutter developer": {
        "technical": [
            "What is the difference between StatelessWidget and StatefulWidget?",
            "Explain the widget tree in Flutter.",
            "How does state management work? Compare Provider vs Riverpod vs Bloc.",
            "What is the BuildContext and why is it important?",
            "How do you make REST API calls in Flutter?",
            "Explain hot reload vs hot restart.",
            "What is Isolate in Flutter/Dart?",
            "How do you integrate Firebase in a Flutter app?",
            "What are keys in Flutter and when should you use them?",
            "How would you optimise a Flutter app for performance?"
        ],
        "hr": [
            "Tell me about yourself.",
            "Describe a mobile app you built from scratch.",
            "How do you handle client feedback during development?",
            "What is your approach to learning new technologies?",
            "Why Flutter over React Native?"
        ]
    },
    "web developer": {
        "technical": [
            "What is the difference between == and === in JavaScript?",
            "Explain event delegation in JavaScript.",
            "What is the Virtual DOM in React?",
            "How does CSS specificity work?",
            "What are RESTful API principles?",
            "Explain the difference between GET and POST.",
            "What is CORS and how do you handle it?",
            "How does async/await work in JavaScript?",
            "What is the box model in CSS?",
            "How would you optimise a website for performance?"
        ],
        "hr": [
            "Tell me about yourself.",
            "Describe your most challenging web project.",
            "How do you keep your frontend skills current?",
            "How do you handle tight deadlines?",
            "What coding practices do you follow for maintainability?"
        ]
    },
    "data analyst": {
        "technical": [
            "What is the difference between INNER JOIN and LEFT JOIN?",
            "How do you handle outliers in data analysis?",
            "What is the purpose of GROUP BY in SQL?",
            "Explain the difference between OLAP and OLTP.",
            "How would you create a KPI dashboard in Power BI?",
            "What statistical tests do you use for hypothesis testing?",
            "Explain window functions in SQL.",
            "How do you ensure data quality?",
            "What is data normalisation?",
            "Describe ETL pipeline design."
        ],
        "hr": [
            "Tell me about yourself.",
            "Describe an insight you discovered that impacted a business decision.",
            "How do you present technical findings to non-technical stakeholders?",
            "How do you prioritise when handling multiple data requests?",
            "What tools do you prefer for data visualisation and why?"
        ]
    }
}

DEFAULT_QUESTIONS = {
    "technical": [
        "Describe your experience with the primary technologies in this role.",
        "How do you approach debugging a complex problem?",
        "What design patterns do you commonly use?",
        "How do you ensure code quality in your projects?",
        "Describe a technical challenge you overcame.",
        "How do you approach learning a new technology?",
        "What is version control and why is it important?",
        "How do you write unit tests?",
        "Explain CI/CD and its importance.",
        "What are SOLID principles?"
    ],
    "hr": [
        "Tell me about yourself.",
        "Why do you want this role?",
        "Describe a time you worked in a team under pressure.",
        "What are your greatest strengths and weaknesses?",
        "Where do you see yourself in 5 years?"
    ]
}


@app.route("/interview_questions", methods=["POST"])
def interview_questions():
    """
    Accepts JSON: {"role": "Data Scientist"}
    Returns technical + HR interview questions for the role.
    """
    data = request.get_json()
    if not data or "role" not in data:
        return jsonify({"error": "role required"}), 400

    role_key = data["role"].lower().strip()
    questions = INTERVIEW_QUESTIONS.get(role_key, DEFAULT_QUESTIONS)

    return jsonify({
        "role": data["role"],
        "technical_questions": questions["technical"],
        "hr_questions": questions["hr"],
        "total_questions": len(questions["technical"]) + len(questions["hr"])
    })


# ---------------------------------------------------------------------------
# Route 7: Fake Job Detection
# ---------------------------------------------------------------------------

SUSPICIOUS_KEYWORDS = [
    "guaranteed salary", "no experience needed", "work from home unlimited",
    "make money fast", "easy money", "earn thousands weekly",
    "no interview required", "immediate joining", "send money first",
    "processing fee", "training fee", "registration fee", "pay to apply",
    "lottery", "inheritance", "wire transfer", "western union",
    "too good to be true", "dream job waiting", "get rich",
    "upfront payment", "advance payment"
]

MISSING_INFO_FLAGS = [
    "company name", "salary range", "job responsibilities",
    "required qualifications", "contact information",
    "office location", "working hours"
]


@app.route("/fake_job_detection", methods=["POST"])
def fake_job_detection():
    """
    Accepts JSON: {"description": "Job description text..."}
    Analyses for suspicious keywords and missing information.
    Returns verdict with risk percentage.
    """
    data = request.get_json()
    if not data or "description" not in data:
        return jsonify({"error": "description required"}), 400

    text = data["description"].lower()
    word_count = len(text.split())

    # Check suspicious keywords
    found_suspicious = [kw for kw in SUSPICIOUS_KEYWORDS if kw in text]

    # Check missing essential information flags (heuristic)
    missing_flags = []
    if not any(c.isdigit() for c in text):
        missing_flags.append("salary range (no numbers found)")
    if len(text.split()) < 50:
        missing_flags.append("job responsibilities (description too short)")
    if "@" not in text and "contact" not in text and "apply" not in text:
        missing_flags.append("contact information")
    if not any(word in text for word in ["experience", "qualification", "degree", "skills required"]):
        missing_flags.append("required qualifications")

    # Risk score calculation
    suspicious_score = min(70, len(found_suspicious) * 15)
    missing_score = min(30, len(missing_flags) * 8)
    risk_percentage = min(100, suspicious_score + missing_score)

    # Verdict
    if risk_percentage >= 60:
        verdict = "SUSPICIOUS"
        verdict_color = "red"
    elif risk_percentage >= 30:
        verdict = "MODERATE RISK"
        verdict_color = "orange"
    else:
        verdict = "SAFE"
        verdict_color = "green"

    return jsonify({
        "verdict": verdict,
        "verdict_color": verdict_color,
        "risk_percentage": risk_percentage,
        "suspicious_keywords_found": found_suspicious,
        "missing_information": missing_flags,
        "word_count": word_count
    })


# ---------------------------------------------------------------------------
# Route 8: Career Readiness Score
# ---------------------------------------------------------------------------
@app.route("/career_readiness", methods=["POST"])
def career_readiness():
    """
    Accepts JSON:
        {
          "skills": [...],
          "resume_score": 75,
          "recommended_role": "Data Scientist",
          "match_percentage": 60
        }
    Returns: overall career readiness score with breakdown.
    """
    data = request.get_json()
    if not data:
        return jsonify({"error": "JSON body required"}), 400

    skills = data.get("skills", [])
    resume_score = float(data.get("resume_score", 0))
    match_pct = float(data.get("match_percentage", 0))
    role = data.get("recommended_role", "")

    # Component scores (out of 100)
    skill_diversity = min(100, len(skills) * 8)       # breadth of skills
    resume_quality = min(100, resume_score)             # resume score
    job_alignment = min(100, match_pct)                 # skills vs job match

    # Weighted overall score
    overall = round(
        (skill_diversity * 0.30) +
        (resume_quality  * 0.35) +
        (job_alignment   * 0.35),
        1
    )

    # Strengths and improvements
    strengths = []
    improvements = []

    if len(skills) >= 6:
        strengths.append("Diverse skill portfolio")
    else:
        improvements.append("Add more skills to your profile (target 6+)")

    if resume_score >= 70:
        strengths.append("Well-structured resume")
    else:
        improvements.append("Improve resume structure: add sections like Projects, Certifications")

    if match_pct >= 60:
        strengths.append(f"Strong alignment with {role} role" if role else "Good job role alignment")
    else:
        improvements.append("Work on closing skill gaps for your target role")

    if overall >= 75:
        readiness_level = "Job Ready"
    elif overall >= 50:
        readiness_level = "Nearly Ready"
    else:
        readiness_level = "Needs Improvement"

    return jsonify({
        "overall_score": overall,
        "readiness_level": readiness_level,
        "breakdown": {
            "skill_diversity_score": skill_diversity,
            "resume_quality_score": resume_quality,
            "job_alignment_score": job_alignment
        },
        "strengths": strengths,
        "improvements": improvements
    })


# ---------------------------------------------------------------------------
# Route 9: Skills autocomplete helper (utility)
# ---------------------------------------------------------------------------
@app.route("/skills_list", methods=["GET"])
def skills_list():
    """Returns the full master skills list."""
    return jsonify({"skills": MASTER_SKILLS})


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------
if __name__ == "__main__":
    print("=== Edinova AI Backend starting on http://127.0.0.1:5000 ===")
    app.run(debug=True, host="0.0.0.0", port=5000)
