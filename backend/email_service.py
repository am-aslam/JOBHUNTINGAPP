"""
email_service.py - Send job application emails via Gmail SMTP
"""

import smtplib
import logging
import os
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.mime.base import MIMEBase
from email import encoders
from datetime import datetime
from pathlib import Path

from db import (
    insert_application, insert_email, mark_email_sent,
    update_application_status, get_pending_emails, get_all_emails
)
from resume_service import tailor_resume, get_current_resume

logger = logging.getLogger(__name__)


def get_smtp_config() -> dict:
    return {
        "host": os.getenv("SMTP_HOST", "smtp.gmail.com"),
        "port": int(os.getenv("SMTP_PORT", 587)),
        "email": os.getenv("SENDER_EMAIL", ""),
        "password": os.getenv("SENDER_PASSWORD", ""),
    }


def send_email(
    recipient: str,
    subject: str,
    body: str,
    attachment_text: str = None,
    attachment_filename: str = "resume.txt",
) -> dict:
    """Send a single email via SMTP."""
    config = get_smtp_config()

    if not config["email"] or not config["password"]:
        logger.error("SMTP credentials not configured.")
        return {"success": False, "error": "SMTP credentials not set in .env"}

    try:
        msg = MIMEMultipart()
        msg["From"] = config["email"]
        msg["To"] = recipient
        msg["Subject"] = subject
        msg["Date"] = datetime.now().strftime("%a, %d %b %Y %H:%M:%S +0000")

        msg.attach(MIMEText(body, "plain"))

        # Attach resume if provided
        if attachment_text:
            part = MIMEBase("application", "octet-stream")
            part.set_payload(attachment_text.encode("utf-8"))
            encoders.encode_base64(part)
            part.add_header(
                "Content-Disposition",
                f'attachment; filename="{attachment_filename}"',
            )
            msg.attach(part)

        with smtplib.SMTP(config["host"], config["port"]) as server:
            server.ehlo()
            server.starttls()
            server.login(config["email"], config["password"])
            server.sendmail(config["email"], recipient, msg.as_string())

        message_id = msg.get("Message-ID", f"msg_{datetime.now().timestamp()}")
        logger.info(f"Email sent successfully to {recipient}")
        return {"success": True, "message_id": message_id}

    except smtplib.SMTPAuthenticationError:
        logger.error("SMTP Authentication failed. Check your email/password or App Password.")
        return {"success": False, "error": "SMTP Authentication failed"}
    except Exception as e:
        logger.error(f"Failed to send email to {recipient}: {e}")
        return {"success": False, "error": str(e)}


def prepare_and_queue_application(
    job_id: int,
    job_title: str,
    company: str,
    job_description: str,
    hr_email: str,
) -> dict:
    """
    Tailor resume, create application record, queue email for sending.
    """
    resume = get_current_resume()
    if not resume:
        return {"success": False, "error": "No resume uploaded. Please upload your resume first."}

    resume_text = resume["raw_text"]

    # Tailor resume to job
    tailored = tailor_resume(
        resume_text=resume_text,
        job_title=job_title,
        company=company,
        job_description=job_description,
    )

    cover_letter = tailored["cover_letter"]
    tailored_resume = tailored["tailored_resume"]
    match_score = tailored["match_score"]

    # Create application record
    app_id = insert_application(
        job_id=job_id,
        hr_email=hr_email,
        resume_version=tailored_resume,
        cover_letter=cover_letter,
    )

    # Compose email
    subject = f"Application for {job_title} at {company}"
    body = f"""{cover_letter}

---
Match Score: {match_score}%
Application submitted via JobHunter App
"""

    # Queue email
    email_id = insert_email(
        application_id=app_id,
        recipient=hr_email,
        subject=subject,
        body=body,
    )

    logger.info(f"Application queued: app_id={app_id}, email_id={email_id}, score={match_score}%")

    return {
        "success": True,
        "application_id": app_id,
        "email_id": email_id,
        "match_score": match_score,
        "matched_keywords": tailored["matched_keywords"],
    }


def send_pending_emails() -> dict:
    """Send all pending emails (called by scheduler at 9 AM)."""
    pending = get_pending_emails()
    logger.info(f"Processing {len(pending)} pending emails...")

    results = {"sent": 0, "failed": 0, "errors": []}

    for email_record in pending:
        result = send_email(
            recipient=email_record["recipient"],
            subject=email_record["subject"],
            body=email_record["body"],
            attachment_text=None,  # body already contains resume info
        )

        if result["success"]:
            mark_email_sent(email_record["id"], result.get("message_id", ""))
            update_application_status(email_record["application_id"], "sent")
            results["sent"] += 1
        else:
            results["failed"] += 1
            results["errors"].append({
                "email_id": email_record["id"],
                "recipient": email_record["recipient"],
                "error": result.get("error", "Unknown error"),
            })

    logger.info(f"Email batch complete: {results['sent']} sent, {results['failed']} failed")
    return results


def get_email_history() -> list[dict]:
    return get_all_emails()


def send_test_email(recipient: str) -> dict:
    """Send a test email to verify SMTP configuration."""
    return send_email(
        recipient=recipient,
        subject="JobHunter App - Test Email",
        body="This is a test email from your Job Hunting App. SMTP is configured correctly!",
    )
