"""
job_service.py - Fetch remote jobs from RemoteOK API + mock fallback
"""

import logging
import httpx
import json
from datetime import datetime
from db import insert_job, get_all_jobs

logger = logging.getLogger(__name__)

REMOTEOK_URL = "https://remoteok.com/api"

MOCK_JOBS = [
    {
        "title": "Junior Python Developer",
        "company": "TechStartup Inc",
        "description": "We are looking for a junior Python developer with FastAPI/Django experience. Remote, worldwide. Entry-level position with mentorship.",
        "url": "https://remoteok.com/jobs/example1",
        "salary": "$40,000 - $60,000/yr",
        "tags": "python,fastapi,remote,junior",
        "source": "mock",
        "location": "Remote Worldwide",
        "date_posted": datetime.now().strftime("%Y-%m-%d"),
    },
    {
        "title": "Frontend React Developer (Entry Level)",
        "company": "GlobalApps Ltd",
        "description": "Entry-level React developer role. Full remote, open to candidates in India. Work on exciting SaaS products.",
        "url": "https://remoteok.com/jobs/example2",
        "salary": "$35,000 - $55,000/yr",
        "tags": "react,javascript,remote,entry-level",
        "source": "mock",
        "location": "Remote Worldwide",
        "date_posted": datetime.now().strftime("%Y-%m-%d"),
    },
    {
        "title": "Junior Full Stack Engineer",
        "company": "RemoteFirst Co",
        "description": "Looking for a junior full stack engineer. Node.js + React. India eligible. USD salary. Fully remote team.",
        "url": "https://remoteok.com/jobs/example3",
        "salary": "$45,000 - $65,000/yr",
        "tags": "nodejs,react,fullstack,remote,junior",
        "source": "mock",
        "location": "Remote Worldwide",
        "date_posted": datetime.now().strftime("%Y-%m-%d"),
    },
    {
        "title": "Backend Developer (Python/Django)",
        "company": "OpenSource Works",
        "description": "Remote backend developer. Python, Django, PostgreSQL. Entry-level to mid. Open to applicants globally including India.",
        "url": "https://remoteok.com/jobs/example4",
        "salary": "$50,000 - $70,000/yr",
        "tags": "python,django,backend,remote",
        "source": "mock",
        "location": "Remote Worldwide",
        "date_posted": datetime.now().strftime("%Y-%m-%d"),
    },
    {
        "title": "Junior Data Analyst",
        "company": "DataDriven LLC",
        "description": "Junior data analyst position. SQL, Python, Tableau. Full remote, worldwide hiring, USD pay.",
        "url": "https://remoteok.com/jobs/example5",
        "salary": "$38,000 - $52,000/yr",
        "tags": "data,sql,python,analyst,remote",
        "source": "mock",
        "location": "Remote Worldwide",
        "date_posted": datetime.now().strftime("%Y-%m-%d"),
    },
]

ENTRY_LEVEL_KEYWORDS = [
    "junior", "entry", "entry-level", "associate", "graduate",
    "trainee", "intern", "0-2 years", "1-2 years", "fresher"
]

INDIA_BLOCK_KEYWORDS = [
    "us only", "usa only", "united states only", "eu only",
    "europe only", "uk only", "canada only", "no india"
]


def is_entry_level(job: dict) -> bool:
    text = f"{job.get('title','')} {job.get('description','')} {job.get('tags','')}".lower()
    return any(kw in text for kw in ENTRY_LEVEL_KEYWORDS)


def is_india_eligible(job: dict) -> bool:
    text = f"{job.get('description','')} {job.get('location','')}".lower()
    return not any(kw in text for kw in INDIA_BLOCK_KEYWORDS)


def fetch_from_remoteok() -> list[dict]:
    """Fetch jobs from RemoteOK public API."""
    try:
        headers = {"User-Agent": "JobHunterApp/1.0"}
        with httpx.Client(timeout=15) as client:
            resp = client.get(REMOTEOK_URL, headers=headers)
            resp.raise_for_status()
            data = resp.json()
            # First item is metadata, skip it
            jobs_raw = data[1:] if isinstance(data, list) else []
            jobs = []
            for j in jobs_raw[:50]:  # limit to 50
                job = {
                    "title": j.get("position", ""),
                    "company": j.get("company", ""),
                    "description": j.get("description", ""),
                    "url": j.get("url", ""),
                    "salary": f"{j.get('salary_min','')} - {j.get('salary_max','')}".strip(" -"),
                    "tags": ",".join(j.get("tags", [])),
                    "source": "remoteok",
                    "location": "Remote Worldwide",
                    "date_posted": j.get("date", datetime.now().strftime("%Y-%m-%d")),
                }
                jobs.append(job)
            logger.info(f"Fetched {len(jobs)} jobs from RemoteOK")
            return jobs
    except Exception as e:
        logger.warning(f"RemoteOK fetch failed: {e}. Using mock data.")
        return []


def fetch_and_store_jobs(use_mock_fallback: bool = True) -> dict:
    """Main function: fetch, filter, and store jobs."""
    logger.info("Starting job fetch...")

    jobs_raw = fetch_from_remoteok()

    if not jobs_raw and use_mock_fallback:
        logger.info("Using mock job dataset.")
        jobs_raw = MOCK_JOBS

    # Filter: remote, entry-level, India eligible
    filtered = []
    for job in jobs_raw:
        if is_india_eligible(job):
            # For RemoteOK, all are remote. Add entry-level check only for description
            filtered.append(job)

    logger.info(f"Filtered down to {len(filtered)} eligible jobs.")

    stored = 0
    for job in filtered:
        try:
            insert_job(
                title=job["title"],
                company=job["company"],
                description=job.get("description", ""),
                url=job.get("url", ""),
                salary=job.get("salary", ""),
                tags=job.get("tags", ""),
                source=job.get("source", ""),
                location=job.get("location", "Remote"),
                date_posted=job.get("date_posted", ""),
            )
            stored += 1
        except Exception as e:
            logger.error(f"Failed to insert job '{job.get('title')}': {e}")

    return {
        "fetched": len(jobs_raw),
        "filtered": len(filtered),
        "stored": stored,
        "source": "remoteok" if jobs_raw and jobs_raw[0].get("source") == "remoteok" else "mock",
    }


def get_jobs(status: str = None) -> list[dict]:
    return get_all_jobs(status)
