"""
One-off script to load realistic demo data into client_backend.db for
Stellenbosch, using the same zone names already defined in
site_config.dart's `stellenbosch` config, so the demo story matches
what the operator side actually models.

Run once, from the backend folder, with the FastAPI server stopped
(SQLite doesn't love concurrent writers):

    python seed_demo.py

Then start uvicorn again as normal.
"""

import sqlite3
import time

DB_PATH = "client_backend.db"

SITE_ID = "stellenbosch"
SITE_NAME = "Stellenbosch, Pilot Deployment"

# Roughly centred on the real town, matching site_config.dart's comment.
DRONE_LAT = -33.9346
DRONE_LNG = 18.8602

now = time.time()

alerts = [
    {
        "id": "seed-1",
        "title": "Person detected on Dorp Street after hours",
        "action": "Drone dispatched, operator confirmed pedestrian, no concern",
        "time": now - 3 * 3600,
        "resolved": 1,
    },
    {
        "id": "seed-2",
        "title": "Vehicle detected near the restricted entrance",
        "action": "Operator reviewed footage, confirmed authorised delivery vehicle",
        "time": now - 9 * 3600,
        "resolved": 1,
    },
    {
        "id": "seed-3",
        "title": "Recurring presence flagged on Bird Street corridor",
        "action": "Operator verified as normal foot traffic, not escalated",
        "time": now - 1 * 86400 - 2 * 3600,
        "resolved": 1,
    },
    {
        "id": "seed-4",
        "title": "Person detected in Die Boord after hours",
        "action": "Drone dispatched, awaiting operator review",
        "time": now - 25 * 60,
        "resolved": 0,
    },
]

conn = sqlite3.connect(DB_PATH)

# Wipe the placeholder demo site and any existing seed rows first, so
# this script can be re-run cleanly before a demo without duplicating.
conn.execute("DELETE FROM sites")
conn.execute("DELETE FROM alerts")

conn.execute(
    "INSERT INTO sites (id, name, patrol_state, last_patrol_completed, "
    "next_patrol, drone_lat, drone_lng) VALUES (?, ?, ?, ?, ?, ?, ?)",
    (SITE_ID, SITE_NAME, "patrolling", now - 20 * 60, now + 90 * 60,
     DRONE_LAT, DRONE_LNG),
)

for a in alerts:
    conn.execute(
        "INSERT INTO alerts (id, site_id, title, action, time, resolved) "
        "VALUES (?, ?, ?, ?, ?, ?)",
        (a["id"], SITE_ID, a["title"], a["action"], a["time"], a["resolved"]),
    )

conn.commit()
conn.close()

print(f"Seeded site '{SITE_ID}' with {len(alerts)} alerts.")
print("Remember: client app's ApiClient.configure(siteId: ...) must be "
      f"changed from 'demo-farm' to '{SITE_ID}' to see this data.")
