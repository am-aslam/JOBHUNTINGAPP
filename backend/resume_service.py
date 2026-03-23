"""
resume_service.py - Tailor resume to job description using keyword matching
"""

import logging
import re
from db import get_resume, save_resume

logger = logging.getLogger(__name__)

# Common technical keywords grouped by category
TECH_KEYWORDS = {
    "languages": ["python", "javascript", "typescript", "java", "c++", "c#", "go", "rust", "ruby", "php", "swift", "kotlin", "dart", "flutter"],
    "frameworks": ["react", "angular", "vue", "django", "fastapi", "flask", "spring", "express", "nextjs", "nodejs", "laravel"],
    "databases": ["sql", "mysql", "postgresql", "mongodb", "sqlite", "redis", "cassandra", "dynamodb"],
    "cloud": ["aws", "azure", "gcp", "docker", "kubernetes", "terraform", "ci/cd", "devops"],
    "tools": ["git", "github", "gitlab", "jira", "linux", "bash", "rest", "graphql", "api"],
    "soft_skills": ["communication", "teamwork", "problem-solving", "agile", "scrum", "leadership"],
}

ALL_KEYWORDS = [kw for group in TECH_KEYWORDS.values() for kw in group]


def extract_keywords_from_jd(job_description: str) -> list[str]:
    """Extract relevant tech keywords from a job description."""
    jd_lower = job_description.lower()
    found = []
    for kw in ALL_KEYWORDS:
        # Use word boundary matching
        pattern = r'\b' + re.escape(kw) + r'\b'
        if re.search(pattern, jd_lower):
            found.append(kw)
    return list(set(found))


def extract_keywords_from_resume(resume_text: str) -> list[str]:
    """Extract keywords present in the resume."""
    resume_lower = resume_text.lower()
    found = []
    for kw in ALL_KEYWORDS:
        pattern = r'\b' + re.escape(kw) + r'\b'
        if re.search(pattern, resume_lower):
            found.append(kw)
    return list(set(found))


def compute_match_score(resume_keywords: list[str], jd_keywords: list[str]) -> float:
    """Compute a simple match score (0-100)."""
    if not jd_keywords:
        return 50.0
    matches = set(resume_keywords) & set(jd_keywords)
    return round(len(matches) / len(jd_keywords) * 100, 1)


def tailor_resume(resume_text: str, job_title: str, company: str, job_description: str) -> dict:
    """
    Create a tailored resume summary + cover letter for the job.
    Uses keyword matching to highlight relevant skills.
    """
    jd_keywords = extract_keywords_from_jd(job_description)
    resume_keywords = extract_keywords_from_resume(resume_text)

    matched_keywords = list(set(resume_keywords) & set(jd_keywords))
    missing_keywords = list(set(jd_keywords) - set(resume_keywords))
    match_score = compute_match_score(resume_keywords, jd_keywords)

    # Build tailored summary
    matched_str = ", ".join(matched_keywords[:10]) if matched_keywords else "various technical skills"

    tailored_summary = f"""
TAILORED APPLICATION SUMMARY
=============================
Position: {job_title}
Company: {company}
Match Score: {match_score}%

KEY SKILLS MATCHED:
{matched_str}

{resume_text}
""".strip()

    cover_letter = generate_cover_letter(
        resume_text=resume_text,
        job_title=job_title,
        company=company,
        job_description=job_description,
        matched_keywords=matched_keywords,
    )

    return {
        "tailored_resume": tailored_summary,
        "cover_letter": cover_letter,
        "match_score": match_score,
        "matched_keywords": matched_keywords,
        "missing_keywords": missing_keywords[:5],  # top 5 gaps
        "jd_keywords": jd_keywords,
    }


def generate_cover_letter(
    resume_text: str,
    job_title: str,
    company: str,
    job_description: str,
    matched_keywords: list[str],
) -> str:
    """Generate a personalized cover letter."""

    skills_highlight = ", ".join(matched_keywords[:5]) if matched_keywords else "software development"

    # Extract applicant name from resume (simple heuristic: first line)
    first_line = resume_text.strip().split("\n")[0] if resume_text else "Applicant"
    applicant_name = first_line.strip() if len(first_line) < 50 else "I"

    cover_letter = f"""Dear Hiring Manager at {company},

I am writing to express my strong interest in the {job_title} position at {company}. Having reviewed the job description carefully, I am confident that my background aligns well with your requirements.

My experience with {skills_highlight} positions me as a strong candidate for this role. I am passionate about building efficient, scalable solutions and thrive in remote, collaborative environments.

What excites me most about {company} is the opportunity to contribute to impactful projects while continuing to grow as a developer. I am a quick learner, detail-oriented, and committed to delivering high-quality work.

I would love the opportunity to discuss how my skills can contribute to your team. Please find my resume attached for your review.

Thank you for your time and consideration.

Best regards,
{applicant_name}
"""
    return cover_letter.strip()


def process_resume_upload(raw_text: str, filename: str = "resume.txt") -> dict:
    """Save uploaded resume to DB."""
    save_resume(raw_text, filename)
    keywords = extract_keywords_from_resume(raw_text)
    return {
        "success": True,
        "filename": filename,
        "detected_keywords": keywords,
        "keyword_count": len(keywords),
    }


def get_current_resume() -> dict | None:
    return get_resume()
