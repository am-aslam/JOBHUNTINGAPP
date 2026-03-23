"""
test_backend.py - Quick smoke tests for all backend modules
Run: python test_backend.py
"""

import sys
import os

# Add backend to path
sys.path.insert(0, os.path.dirname(__file__))

print("=" * 55)
print("  JobHunter Backend — Module Smoke Tests")
print("=" * 55)

errors = []

# ── Test 1: DB ────────────────────────────────────────────────────────────────
print("\n[1/5] Testing database (db.py)...")
try:
    import db
    db.init_db()
    db.insert_job("Test Job", "Test Corp", description="Python FastAPI remote junior",
                  url="https://example.com", salary="$50k", tags="python,remote",
                  source="test", location="Remote", date_posted="2024-01-01")
    jobs = db.get_all_jobs()
    assert len(jobs) >= 1
    stats = db.get_stats()
    assert "total_jobs" in stats
    db.set_setting("test_key", "hello")
    val = db.get_setting("test_key")
    assert val == "hello"
    print("   ✅ DB: init, insert, query, settings — OK")
except Exception as e:
    print(f"   ❌ DB FAILED: {e}")
    errors.append(f"db: {e}")

# ── Test 2: Resume Service ────────────────────────────────────────────────────
print("\n[2/5] Testing resume_service.py...")
try:
    import resume_service as rs
    sample_resume = """
    John Doe | john@email.com
    Skills: Python, FastAPI, React, SQL, Docker, Git
    Experience: 1 year backend development
    """
    result = rs.process_resume_upload(sample_resume, "test_resume.txt")
    assert result["success"]
    assert result["keyword_count"] > 0
    print(f"   ✅ Resume upload: {result['keyword_count']} keywords detected")

    tailored = rs.tailor_resume(
        resume_text=sample_resume,
        job_title="Junior Python Developer",
        company="TestCorp",
        job_description="We need Python, FastAPI, Docker, Git experience. Remote team.",
    )
    assert tailored["match_score"] > 0
    assert "cover_letter" in tailored
    print(f"   ✅ Resume tailor: match={tailored['match_score']}%, "
          f"keywords={tailored['matched_keywords']}")
except Exception as e:
    print(f"   ❌ Resume FAILED: {e}")
    errors.append(f"resume: {e}")

# ── Test 3: Job Service ───────────────────────────────────────────────────────
print("\n[3/5] Testing job_service.py...")
try:
    import job_service as js
    result = js.fetch_and_store_jobs(use_mock_fallback=True)
    assert result["stored"] > 0
    print(f"   ✅ Job fetch: {result['fetched']} fetched → {result['stored']} stored "
          f"(source: {result['source']})")
    jobs = js.get_jobs()
    print(f"   ✅ Job query: {len(jobs)} jobs in DB")
except Exception as e:
    print(f"   ❌ Job service FAILED: {e}")
    errors.append(f"job_service: {e}")

# ── Test 4: Email Service (no SMTP — just prep) ───────────────────────────────
print("\n[4/5] Testing email_service.py (queue only, no SMTP)...")
try:
    import email_service as es
    jobs = db.get_all_jobs()
    if jobs:
        job = jobs[0]
        result = es.prepare_and_queue_application(
            job_id=job["id"],
            job_title=job["title"],
            company=job["company"],
            job_description=job.get("description", "Python remote developer"),
            hr_email="test@example.com",
        )
        assert result["success"]
        print(f"   ✅ Application queued: app_id={result['application_id']}, "
              f"email_id={result['email_id']}, score={result['match_score']}%")
        pending = db.get_pending_emails()
        print(f"   ✅ Pending emails: {len(pending)}")
    else:
        print("   ⚠️  No jobs in DB to test application queuing")
except Exception as e:
    print(f"   ❌ Email service FAILED: {e}")
    errors.append(f"email_service: {e}")

# ── Test 5: Scheduler ─────────────────────────────────────────────────────────
print("\n[5/5] Testing scheduler.py...")
try:
    import scheduler
    scheduler.start_scheduler()
    status = scheduler.get_scheduler_status()
    assert status["running"]
    assert len(status["jobs"]) == 2
    print(f"   ✅ Scheduler running: {len(status['jobs'])} jobs scheduled")
    for job in status["jobs"]:
        print(f"      → {job['name']} | Next: {job['next_run']}")
    scheduler.stop_scheduler()
    print("   ✅ Scheduler stopped cleanly")
except Exception as e:
    print(f"   ❌ Scheduler FAILED: {e}")
    errors.append(f"scheduler: {e}")

# ── Summary ───────────────────────────────────────────────────────────────────
print("\n" + "=" * 55)
if errors:
    print(f"❌ {len(errors)} test(s) FAILED:")
    for err in errors:
        print(f"   • {err}")
    sys.exit(1)
else:
    print("✅ ALL TESTS PASSED — Backend is ready!")
    print("\nStart the server with:")
    print("   uvicorn main:app --reload --host 0.0.0.0 --port 8000")
print("=" * 55)
