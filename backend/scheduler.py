"""
scheduler.py - APScheduler for automated 9 AM email dispatch
"""

import logging
import os
from apscheduler.schedulers.background import BackgroundScheduler
from apscheduler.triggers.cron import CronTrigger
from datetime import datetime

logger = logging.getLogger(__name__)

_scheduler = None


def run_daily_email_job():
    """The job that runs every day at 9 AM."""
    logger.info(f"[SCHEDULER] Running daily email job at {datetime.now()}")
    try:
        from email_service import send_pending_emails
        result = send_pending_emails()
        logger.info(f"[SCHEDULER] Email job result: {result}")
        return result
    except Exception as e:
        logger.error(f"[SCHEDULER] Email job failed: {e}")


def run_daily_job_fetch():
    """Fetch new jobs every day at 8 AM."""
    logger.info(f"[SCHEDULER] Fetching new jobs at {datetime.now()}")
    try:
        from job_service import fetch_and_store_jobs
        result = fetch_and_store_jobs()
        logger.info(f"[SCHEDULER] Job fetch result: {result}")
        return result
    except Exception as e:
        logger.error(f"[SCHEDULER] Job fetch failed: {e}")


def get_scheduler() -> BackgroundScheduler:
    global _scheduler
    if _scheduler is None:
        timezone = os.getenv("SCHEDULER_TIMEZONE", "Asia/Kolkata")
        _scheduler = BackgroundScheduler(timezone=timezone)
        logger.info(f"Scheduler created with timezone: {timezone}")
    return _scheduler


def start_scheduler():
    """Start the background scheduler with daily jobs."""
    scheduler = get_scheduler()

    if scheduler.running:
        logger.warning("Scheduler already running.")
        return

    # Job fetch at 8:00 AM daily
    scheduler.add_job(
        run_daily_job_fetch,
        CronTrigger(hour=8, minute=0),
        id="daily_job_fetch",
        replace_existing=True,
        name="Daily Job Fetch",
    )

    # Email dispatch at 9:00 AM daily
    scheduler.add_job(
        run_daily_email_job,
        CronTrigger(hour=9, minute=0),
        id="daily_email_dispatch",
        replace_existing=True,
        name="Daily Email Dispatch",
    )

    scheduler.start()
    logger.info("Scheduler started. Jobs scheduled for 8:00 AM (fetch) and 9:00 AM (emails).")


def stop_scheduler():
    """Stop the scheduler gracefully."""
    global _scheduler
    if _scheduler and _scheduler.running:
        _scheduler.shutdown(wait=False)
        logger.info("Scheduler stopped.")


def get_scheduler_status() -> dict:
    """Return current scheduler status and scheduled jobs."""
    scheduler = get_scheduler()
    jobs = []
    if scheduler.running:
        for job in scheduler.get_jobs():
            jobs.append({
                "id": job.id,
                "name": job.name,
                "next_run": str(job.next_run_time) if job.next_run_time else "N/A",
            })
    return {
        "running": scheduler.running,
        "jobs": jobs,
        "timezone": os.getenv("SCHEDULER_TIMEZONE", "Asia/Kolkata"),
    }


def trigger_email_now() -> dict:
    """Manually trigger email dispatch (for testing/manual use)."""
    logger.info("Manual email dispatch triggered.")
    return run_daily_email_job()


def trigger_job_fetch_now() -> dict:
    """Manually trigger job fetch."""
    logger.info("Manual job fetch triggered.")
    return run_daily_job_fetch()
