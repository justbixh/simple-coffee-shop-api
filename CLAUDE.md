# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

A small FastAPI app that runs plain SQL against MySQL 8.4 (a coffee-shop `menu` table). It's a teaching project, so the code stays small and heavily commented on purpose. There is no ORM, no migrations tool and no linter configured.

## Commands

```bash
docker compose up -d --wait                              # MySQL on :3306 (creates db, user, table, 8 seed rows on first start only)
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt
uvicorn app.main:app --reload --no-access-log            # API on :8000, docs at /docs. --no-access-log because our middleware logs requests
pytest -q                                                # needs the MySQL above running
pytest tests/test_api.py::test_filter_by_category -q     # one test
docker compose down -v                                   # wipe the data volume; the next `up` re-runs init.sql
```

Tests hit the **real** database and the `menu` table the dev server uses (no test DB, no mocks). They clean up after themselves, but a failed run can leave a "Test Latte" row.

No Docker? `README-WITHOUT-DOCKER.md` creates the same database and user by hand on an installed MySQL. `DATABASE.md` is the `mysql` CLI guide.

## Architecture

Request path: `app/main.py` middleware → route → `db.run_query()` → pooled MySQL connection. Things that span files:

- **All SQL goes through `db.run_query(sql, params)`** (`app/db.py`). It logs the SQL, the row preview and the timing, and returns a `QueryResult(rows, rowcount, lastrowid)`. Routes never open connections or cursors. Values always go in `params` as `%s` placeholders, never into the SQL string.
- **Request logging is a middleware** (`log_requests` in `main.py`), which tags each request with an 8-char id stored in the `request_id` ContextVar (`app/log.py`). A loguru patcher copies it onto every log record, so the SQL lines logged inside `db.py` carry the same id as their request without it being passed around. The last line of a request is logged with `bind(end=True)`, which adds a blank line after it in text mode.
- **`LOG_JSON=true`** switches loguru to one-JSON-object-per-line output (same fields, `serialize=True`) instead of the coloured text format.
- **The pool opens in the FastAPI `lifespan`**, not at import, so importing `app.main` needs no database. Tests use `with TestClient(app)` to trigger it. The `MySQLConnectionPool` raises `PoolError` when all `DB_POOL_SIZE` connections are busy instead of waiting (a known, commented shortcut).
- **Config** is `app/settings.py` (pydantic-settings, `.env` optional). The defaults match `docker-compose.yml`, so nothing needs configuring locally.
- Routes are sync `def` on purpose: the driver blocks, and FastAPI runs sync routes in a thread pool.

## Gotchas

- **`ClientFlag.FOUND_ROWS`** (set in `open_pool`) makes UPDATE report rows *matched*, not *changed*. `update_item` relies on `rowcount == 0` meaning "not found". Dropping the flag makes re-saving identical values return 404 (a test covers this).
- **Money is `DECIMAL(6,2)` → Python `Decimal` → a JSON string** (`"4.50"`), never a float. Keep it that way.
- **MySQL has no `INSERT ... RETURNING`**, so create/update read the row back with `get_item(...)`.
- **`app/__init__.py` is a Python 3.15 shim**: `mysql-connector-python` 26.x reads `ssl.PROTOCOL_TLSv1*` constants that 3.15 removed. Tested on 3.13 and 3.15. Try deleting the shim after each connector upgrade.
- `init.sql` only runs on a volume's first start. To change the schema or seed data, `docker compose down -v` (this deletes all data).
- The Compose project name comes from the folder name, so the container is `simple-coffee-shop-api-mysql-1`. Renaming the folder changes it, and starts a fresh volume.

## Docs and demo assets

`docs/*.html` are standalone explainer pages (three.js scenes, inline SVG logos) and are not served by the app. `docs/demo.webp` is the README clip, recorded from `docs/demo.tape` with VHS and `gif2webp`; the re-record command is in the tape's header comment. `postman/` holds a Postman collection for the same endpoints.
