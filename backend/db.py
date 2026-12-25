"""Small SQLite / PostgreSQL adapter; one database, independent of previous projects."""
import os, sqlite3
from contextlib import contextmanager
from pathlib import Path
from datetime import datetime, timezone

ROOT=Path(__file__).resolve().parents[1]
def stamp():return datetime.now(timezone.utc).isoformat()
def postgres():return bool(os.getenv("DATABASE_URL"))
def connect():
    if postgres():
        import psycopg
        from psycopg.rows import dict_row
        url=os.environ["DATABASE_URL"].replace("postgres://","postgresql://",1) if os.environ["DATABASE_URL"].startswith("postgres://") else os.environ["DATABASE_URL"]
        return psycopg.connect(url,row_factory=dict_row)
    path=Path(os.getenv("DATABASE_PATH",str(ROOT/"storage/farmpik.db")))
    path.parent.mkdir(parents=True,exist_ok=True)
    db=sqlite3.connect(path,timeout=20);db.row_factory=sqlite3.Row
    db.execute("PRAGMA foreign_keys=ON");db.execute("PRAGMA journal_mode=WAL")
    return db
def sql(db,query,params=()):
    return db.execute(query.replace("?","%s") if postgres() else query,params)
@contextmanager
def transaction():
    db=connect()
    try:
        yield db
        db.commit()
    except Exception:
        db.rollback();raise
    finally:db.close()
def one(db,q,p=()):
    v=sql(db,q,p).fetchone();return dict(v) if v is not None else None
def all_rows(db,q,p=()):return [dict(r) for r in sql(db,q,p).fetchall()]
def init():
    with transaction() as d:
        for statement in [
        """CREATE TABLE IF NOT EXISTS accounts(id TEXT PRIMARY KEY, username TEXT UNIQUE NOT NULL, secret TEXT NOT NULL, role TEXT NOT NULL CHECK(role IN ('farmer','buyer','fpo')), name TEXT NOT NULL, district TEXT NOT NULL DEFAULT '', taluka TEXT NOT NULL DEFAULT '', village TEXT NOT NULL DEFAULT '', created TEXT NOT NULL)""",
        """CREATE TABLE IF NOT EXISTS sessions(token_hash TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, expires TEXT NOT NULL)""",
        """CREATE TABLE IF NOT EXISTS lots(id TEXT PRIMARY KEY, owner TEXT NOT NULL REFERENCES accounts(id), status TEXT NOT NULL CHECK(status IN ('DRAFT','ACTIVE','RESERVED','SOLD','CLOSED')), crop TEXT NOT NULL, quantity_kg DOUBLE PRECISION NOT NULL CHECK(quantity_kg>0), price DOUBLE PRECISION NOT NULL CHECK(price>=0), district TEXT NOT NULL, payload TEXT NOT NULL, created TEXT NOT NULL)""",
        """CREATE TABLE IF NOT EXISTS requirements(id TEXT PRIMARY KEY, owner TEXT NOT NULL REFERENCES accounts(id), status TEXT NOT NULL CHECK(status IN ('ACTIVE','CLOSED')), crop TEXT NOT NULL, payload TEXT NOT NULL, created TEXT NOT NULL)""",
        """CREATE TABLE IF NOT EXISTS offers(id TEXT PRIMARY KEY, lot_id TEXT NOT NULL REFERENCES lots(id), buyer TEXT NOT NULL REFERENCES accounts(id), quantity_kg DOUBLE PRECISION NOT NULL CHECK(quantity_kg>0), price DOUBLE PRECISION NOT NULL CHECK(price>=0), status TEXT NOT NULL CHECK(status IN ('PENDING','ACCEPTED','REJECTED','WITHDRAWN','COMPLETED')), created TEXT NOT NULL)""",
        """CREATE TABLE IF NOT EXISTS evidence(id TEXT PRIMARY KEY, lot_id TEXT NOT NULL REFERENCES lots(id), mime TEXT NOT NULL, bytes BYTEA NOT NULL, created TEXT NOT NULL)""",
        """CREATE TABLE IF NOT EXISTS ai_usage(day TEXT NOT NULL, scope TEXT NOT NULL, requests INTEGER NOT NULL CHECK(requests>0), PRIMARY KEY(day,scope))""",
        "CREATE INDEX IF NOT EXISTS lots_crop_status ON lots(crop,status)",
        "CREATE INDEX IF NOT EXISTS offers_lot ON offers(lot_id,status)",
        "CREATE INDEX IF NOT EXISTS requirements_crop ON requirements(crop,status)"]:
            sql(d,statement)
