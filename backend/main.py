"""
SGT client backend — minimal FastAPI service backing the client app's
5 endpoints. Reads/writes a small SQLite db (client_backend.db),
separate from patrol_events.db (detector.py's own log) so this can
later front multiple sites without touching the detector schema.

Run:
    pip install -r requirements.txt
    uvicorn main:app --host 0.0.0.0 --port 8090

This is intentionally a starting point, not the multi-site version —
one sites table, one alerts table, no auth yet (add a real auth
dependency before this goes anywhere near production / real client
data).
"""

import sqlite3
import time
import uuid
from contextlib import contextmanager
from typing import Optional

from fastapi import FastAPI, HTTPException, Query
from pydantic import BaseModel

DB_PATH = "client_backend.db"

app = FastAPI(title="SGT Client Backend")


# ─── db ──────────────────────────────────────────────────────────────

def init_db():
    conn = sqlite3.connect(DB_PATH)
    conn.execute("""
        CREATE TABLE IF NOT EXISTS sites (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            patrol_state TEXT NOT NULL DEFAULT 'standby',
            last_patrol_completed REAL,
            next_patrol REAL,
            drone_lat REAL,
            drone_lng REAL
        )
    """)
    conn.execute("""
        CREATE TABLE IF NOT EXISTS alerts (
            id TEXT PRIMARY KEY,
            site_id TEXT NOT NULL,
            title TEXT NOT NULL,
            action TEXT,
            time REAL NOT NULL,
            resolved INTEGER NOT NULL DEFAULT 0
        )
    """)
    conn.execute("""
        CREATE TABLE IF NOT EXISTS push_tokens (
            token TEXT PRIMARY KEY,
            site_id TEXT NOT NULL,
            registered_at REAL NOT NULL
        )
    """)
    conn.execute("""
        CREATE TABLE IF NOT EXISTS check_requests (
            id TEXT PRIMARY KEY,
            site_id TEXT NOT NULL,
            requested_at REAL NOT NULL
        )
    """)

    # Seed one demo site if the table is empty, so the client app has
    # something to show on first run without any manual setup.
    if conn.execute("SELECT COUNT(*) FROM sites").fetchone()[0] == 0:
        conn.execute(
            "INSERT INTO sites (id, name, patrol_state, last_patrol_completed, "
            "next_patrol, drone_lat, drone_lng) VALUES (?, ?, ?, ?, ?, ?, ?)",
            ("demo-farm", "Demo Farm — Cape Town", "patrolling",
             time.time() - 2500, time.time() + 7200, -33.919, 18.423),
        )
    conn.commit()
    conn.close()


@contextmanager
def db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()


def _iso(ts: Optional[float]) -> Optional[str]:
    if ts is None:
        return None
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(ts))


# ─── models ──────────────────────────────────────────────────────────

class PushTokenIn(BaseModel):
    token: str


# ─── endpoints — must match api_client.dart exactly ─────────────────

@app.get("/api/client/status")
def get_status(site_id: str = Query(...)):
    with db() as conn:
        row = conn.execute("SELECT * FROM sites WHERE id = ?", (site_id,)).fetchone()
    if row is None:
        raise HTTPException(404, f"unknown site_id {site_id!r}")
    return {
        "site_name": row["name"],
        "patrol_state": row["patrol_state"],
        "last_patrol_completed": _iso(row["last_patrol_completed"]),
        "next_patrol": _iso(row["next_patrol"]),
        "drone_lat": row["drone_lat"],
        "drone_lng": row["drone_lng"],
    }


@app.get("/api/client/alerts")
def get_alerts(site_id: str = Query(...), limit: int = 50):
    with db() as conn:
        rows = conn.execute(
            "SELECT * FROM alerts WHERE site_id = ? ORDER BY time DESC LIMIT ?",
            (site_id, limit),
        ).fetchall()
    return {
        "alerts": [
            {
                "id": r["id"],
                "title": r["title"],
                "action": r["action"] or "",
                "time": _iso(r["time"]),
                "resolved": bool(r["resolved"]),
            }
            for r in rows
        ]
    }


@app.get("/api/client/summary")
def get_summary(site_id: str = Query(...)):
    cutoff = time.time() - 7 * 86400
    with db() as conn:
        total_alerts = conn.execute(
            "SELECT COUNT(*) FROM alerts WHERE site_id = ? AND time >= ?",
            (site_id, cutoff),
        ).fetchone()[0]
        unresolved = conn.execute(
            "SELECT COUNT(*) FROM alerts WHERE site_id = ? AND time >= ? "
            "AND resolved = 0",
            (site_id, cutoff),
        ).fetchone()[0]
    # Patrol count / response time aren't tracked yet in this minimal
    # version — wire these up once detector.py / gcs_web.py events flow
    # into this db instead of staying purely in patrol_events.db.
    return {
        "patrols_run": 0,
        "incidents_logged": total_alerts,
        "alerts_sent": total_alerts,
        "avg_response_seconds": 0,
        "_note": "patrols_run and avg_response_seconds are not wired up yet",
    }


@app.post("/api/client/push-token")
def register_push_token(body: PushTokenIn, site_id: str = Query(...)):
    with db() as conn:
        conn.execute(
            "INSERT INTO push_tokens (token, site_id, registered_at) "
            "VALUES (?, ?, ?) "
            "ON CONFLICT(token) DO UPDATE SET site_id = excluded.site_id, "
            "registered_at = excluded.registered_at",
            (body.token, site_id, time.time()),
        )
    return {"ok": True}


@app.post("/api/client/request-check")
def request_check(site_id: str = Query(...)):
    with db() as conn:
        row = conn.execute("SELECT id FROM sites WHERE id = ?", (site_id,)).fetchone()
        if row is None:
            raise HTTPException(404, f"unknown site_id {site_id!r}")
        conn.execute(
            "INSERT INTO check_requests (id, site_id, requested_at) VALUES (?, ?, ?)",
            (str(uuid.uuid4()), site_id, time.time()),
        )
    # TODO: this is where a real dispatch trigger would fire — e.g. call
    # gcs_web.py's /api/dispatch for that site's vehicle, or push the
    # request into whatever queues operator-side work.
    return {"ok": True}


init_db()
