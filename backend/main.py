"""
main.py - FastAPI Backend for Job Hunting Automation App
"""

import logging
import os
from contextlib import asynccontextmanager
from dotenv import load_dotenv

load_dotenv()

from fastapi import FastAPI, HTTPException, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr
from typing import Optional

import db
import job_service
import resume_service
import email_service
import scheduler

# ── Logging ───────────────────────────────────────────────────────────────────

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)


# ── Lifespan ──────────────────────────────────────────────────────────────────

@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Starting Job Hunting App backend...")
    db.init_db()
    scheduler.start_scheduler()
    yield
    scheduler.stop_scheduler()
    logger.info("Backend shutdown complete.")


# ── App ───────────────────────────────────────────────────────────────────────

app = FastAPI(
    title="Job Hunting Automation API",
    description="Automates job search, resume tailoring, and application emails",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Schemas ───────────────────────────────────────────────────────────────────

class ApplyRequest(BaseModel):
    job_id: int
    job_title: str
    company: str
    job_description: str
    hr_email: str


class TestEmailRequest(BaseModel):
    recipient: str


class SettingRequest(BaseModel):
    key: str
    value: str


# ── Health ────────────────────────────────────────────────────────────────────

@app.get("/")
def root():
    return {"status": "ok", "app": "Job Hunting Automation API", "version": "1.0.0"}


@app.get("/health")
def health():
    return {"status": "healthy", "scheduler": scheduler.get_scheduler_status()}


# ── Dashboard ─────────────────────────────────────────────────────────────────

@app.get("/api/stats")
def get_stats():
    """Get dashboard statistics."""
    return db.get_stats()


# ── Jobs ──────────────────────────────────────────────────────────────────────

@app.get("/api/jobs")
def list_jobs(status: Optional[str] = None):
    """List all fetched jobs."""
    return job_service.get_jobs(status)


@app.post("/api/jobs/fetch")
def fetch_jobs():
    """Manually trigger job fetch."""
    result = scheduler.trigger_job_fetch_now()
    return result or {"message": "Job fetch triggered"}


# ── Resume ────────────────────────────────────────────────────────────────────

@app.post("/api/resume/upload")
async def upload_resume(file: UploadFile = File(...)):
    """Upload resume as text file."""
    try:
        content = await file.read()
        raw_text = content.decode("utf-8", errors="ignore")
        result = resume_service.process_resume_upload(raw_text, file.filename)
        return result
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))


@app.post("/api/resume/upload-text")
def upload_resume_text(text: str = Form(...), filename: str = Form("resume.txt")):
    """Upload resume as raw text."""
    result = resume_service.process_resume_upload(text, filename)
    return result


@app.get("/api/resume")
def get_resume():
    """Get current resume."""
    resume = resume_service.get_current_resume()
    if not resume:
        raise HTTPException(status_code=404, detail="No resume uploaded yet")
    return resume


@app.post("/api/resume/tailor")
def tailor_resume(job_id: int, job_title: str, company: str, job_description: str):
    """Preview tailored resume for a job."""
    resume = resume_service.get_current_resume()
    if not resume:
        raise HTTPException(status_code=404, detail="No resume uploaded")
    result = resume_service.tailor_resume(
        resume_text=resume["raw_text"],
        job_title=job_title,
        company=company,
        job_description=job_description,
    )
    return result


# ── Applications ──────────────────────────────────────────────────────────────

@app.post("/api/apply")
def apply_to_job(req: ApplyRequest):
    """Queue a job application (tailors resume + queues email)."""
    result = email_service.prepare_and_queue_application(
        job_id=req.job_id,
        job_title=req.job_title,
        company=req.company,
        job_description=req.job_description,
        hr_email=req.hr_email,
    )
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result.get("error"))
    return result


@app.get("/api/applications")
def list_applications():
    """List all applications."""
    return db.get_all_applications()


# ── Emails ────────────────────────────────────────────────────────────────────

@app.get("/api/emails")
def list_emails():
    """List all emails."""
    return email_service.get_email_history()


@app.post("/api/emails/send-now")
def send_emails_now():
    """Manually trigger sending of all pending emails."""
    result = scheduler.trigger_email_now()
    return result or {"message": "Email dispatch triggered"}


@app.post("/api/emails/test")
def test_email(req: TestEmailRequest):
    """Send a test email to verify SMTP config."""
    result = email_service.send_test_email(req.recipient)
    if not result["success"]:
        raise HTTPException(status_code=500, detail=result.get("error"))
    return result


# ── Scheduler ─────────────────────────────────────────────────────────────────

@app.get("/api/scheduler/status")
def scheduler_status():
    return scheduler.get_scheduler_status()


# ── Settings ──────────────────────────────────────────────────────────────────

@app.post("/api/settings")
def save_setting(req: SettingRequest):
    db.set_setting(req.key, req.value)
    return {"success": True, "key": req.key}


@app.get("/api/settings/{key}")
def get_setting(key: str):
    value = db.get_setting(key)
    if value is None:
        raise HTTPException(status_code=404, detail="Setting not found")
    return {"key": key, "value": value}
