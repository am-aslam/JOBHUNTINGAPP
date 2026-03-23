"""
db.py - SQLite database handler for Job Hunting App
"""

import sqlite3
import logging
from contextlib import contextmanager
from pathlib import Path

logger = logging.getLogger(__name__)

DB_PATH = Path(__file__).parent / "jobhunter.db"


@contextmanager
def get_connection():
    """Context manager for safe DB connections."""
    conn = sqlite3.connect(str(DB_PATH))
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    except Exception as e:
        conn.rollback()
        logger.error(f"DB error: {e}")
        raise
    finally:
        conn.close()


def init_db():
    """Initialize all tables if not exist."""
    with get_connection() as conn:
        cursor = conn.cursor()

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS jobs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                company TEXT NOT NULL,
                location TEXT DEFAULT 'Remote',
                description TEXT,
                url TEXT,
                salary TEXT,
                tags TEXT,
                source TEXT,
                date_posted TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                status TEXT DEFAULT 'new'
            )
        """)

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS applications (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                job_id INTEGER REFERENCES jobs(id),
                status TEXT DEFAULT 'pending',
                applied_at TIMESTAMP,
                resume_version TEXT,
                cover_letter TEXT,
                hr_email TEXT,
                notes TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS emails (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                application_id INTEGER REFERENCES applications(id),
                recipient TEXT NOT NULL,
                subject TEXT,
                body TEXT,
                sent_at TIMESTAMP,
                status TEXT DEFAULT 'pending',
                message_id TEXT,
                reply_received INTEGER DEFAULT 0,
                follow_up_sent INTEGER DEFAULT 0,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS resume (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                raw_text TEXT,
                filename TEXT,
                uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)

        cursor.execute("""
            CREATE TABLE IF NOT EXISTS settings (
                key TEXT PRIMARY KEY,
                value TEXT
            )
        """)

        logger.info("Database initialized successfully.")


# ── Jobs ──────────────────────────────────────────────────────────────────────

def insert_job(title, company, description="", url="", salary="", tags="", source="", location="Remote", date_posted=""):
    with get_connection() as conn:
        conn.execute("""
            INSERT OR IGNORE INTO jobs (title, company, description, url, salary, tags, source, location, date_posted)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, (title, company, description, url, salary, tags, source, location, date_posted))


def get_all_jobs(status=None):
    with get_connection() as conn:
        if status:
            rows = conn.execute("SELECT * FROM jobs WHERE status=? ORDER BY created_at DESC", (status,)).fetchall()
        else:
            rows = conn.execute("SELECT * FROM jobs ORDER BY created_at DESC").fetchall()
        return [dict(r) for r in rows]


def update_job_status(job_id, status):
    with get_connection() as conn:
        conn.execute("UPDATE jobs SET status=? WHERE id=?", (status, job_id))


# ── Applications ──────────────────────────────────────────────────────────────

def insert_application(job_id, hr_email, resume_version="", cover_letter=""):
    with get_connection() as conn:
        cursor = conn.execute("""
            INSERT INTO applications (job_id, hr_email, resume_version, cover_letter, status)
            VALUES (?, ?, ?, ?, 'pending')
        """, (job_id, hr_email, resume_version, cover_letter))
        return cursor.lastrowid


def get_all_applications():
    with get_connection() as conn:
        rows = conn.execute("""
            SELECT a.*, j.title as job_title, j.company
            FROM applications a
            LEFT JOIN jobs j ON a.job_id = j.id
            ORDER BY a.created_at DESC
        """).fetchall()
        return [dict(r) for r in rows]


def update_application_status(app_id, status):
    with get_connection() as conn:
        conn.execute("UPDATE applications SET status=? WHERE id=?", (status, app_id))


# ── Emails ────────────────────────────────────────────────────────────────────

def insert_email(application_id, recipient, subject, body):
    with get_connection() as conn:
        cursor = conn.execute("""
            INSERT INTO emails (application_id, recipient, subject, body, status)
            VALUES (?, ?, ?, ?, 'pending')
        """, (application_id, recipient, subject, body))
        return cursor.lastrowid


def mark_email_sent(email_id, message_id=""):
    with get_connection() as conn:
        conn.execute("""
            UPDATE emails SET status='sent', sent_at=CURRENT_TIMESTAMP, message_id=?
            WHERE id=?
        """, (message_id, email_id))


def get_pending_emails():
    with get_connection() as conn:
        rows = conn.execute("SELECT * FROM emails WHERE status='pending'").fetchall()
        return [dict(r) for r in rows]


def get_all_emails():
    with get_connection() as conn:
        rows = conn.execute("SELECT * FROM emails ORDER BY created_at DESC").fetchall()
        return [dict(r) for r in rows]


# ── Resume ────────────────────────────────────────────────────────────────────

def save_resume(raw_text, filename="resume.txt"):
    with get_connection() as conn:
        conn.execute("DELETE FROM resume")  # keep only one active resume
        conn.execute("INSERT INTO resume (raw_text, filename) VALUES (?, ?)", (raw_text, filename))


def get_resume():
    with get_connection() as conn:
        row = conn.execute("SELECT * FROM resume ORDER BY uploaded_at DESC LIMIT 1").fetchone()
        return dict(row) if row else None


# ── Settings ──────────────────────────────────────────────────────────────────

def set_setting(key, value):
    with get_connection() as conn:
        conn.execute("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", (key, value))


def get_setting(key, default=None):
    with get_connection() as conn:
        row = conn.execute("SELECT value FROM settings WHERE key=?", (key,)).fetchone()
        return row["value"] if row else default


def get_stats():
    with get_connection() as conn:
        jobs_count = conn.execute("SELECT COUNT(*) as c FROM jobs").fetchone()["c"]
        apps_count = conn.execute("SELECT COUNT(*) as c FROM applications").fetchone()["c"]
        emails_sent = conn.execute("SELECT COUNT(*) as c FROM emails WHERE status='sent'").fetchone()["c"]
        pending_emails = conn.execute("SELECT COUNT(*) as c FROM emails WHERE status='pending'").fetchone()["c"]
        return {
            "total_jobs": jobs_count,
            "total_applications": apps_count,
            "emails_sent": emails_sent,
            "emails_pending": pending_emails,
        }
