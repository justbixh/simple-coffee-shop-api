# Coffee Shop API

A small, real-looking Python API for a coffee shop menu. It runs **plain SQL** against **MySQL**
and **logs every step** of every request, so you can see exactly what happens between
"someone called the API" and "the database answered".

```
21:33:25.740 | INFO  | 4e841ee1 | → request  GET /menu?category=coffee  client=127.0.0.1  agent=curl/8.7.1
21:33:25.741 | INFO  | 4e841ee1 | sql      SELECT id, name, category, price, available, created_at FROM menu WHERE 1=1 AND category = %s ORDER BY id  params=('coffee',)
21:33:25.744 | INFO  | 4e841ee1 | result   4 rows in 3.0ms  [{"id": 1, "name": "Espresso", "category": "coffee", "price": "3.00", "available": 1, ...}, ...]
21:33:25.746 | INFO  | 4e841ee1 | ← response 200  5.7ms
```

## What it's built with

| Piece | Tool | Why this one |
|---|---|---|
| Web framework | [FastAPI](https://fastapi.tiangolo.com) | Modern standard; free interactive docs at `/docs`; checks input for you |
| Database | MySQL 8.4 in Docker | One command to start, nothing to install on your Mac |
| Database driver | `mysql-connector-python` | Official MySQL driver, has a built-in connection pool |
| SQL | Hand-written, no ORM | You see the exact SQL that runs |
| Logging | [loguru](https://github.com/Delgan/loguru) | Pretty logs with zero setup, JSON logs with one switch |
| Config | `pydantic-settings` + `.env` | No passwords hard-coded in the code |
| Tests | `pytest` | The Python standard |

## Run it

**Using VS Code?** Open the folder and click **Install** on the extensions prompt. It adds Python,
Excalidraw and an HTML previewer. Then follow the steps below in VS Code's terminal.

![Starting MySQL and the API on the left, then calling it with curl on the right: each request's SQL and result appear in the logs](docs/demo.webp)

*Left: MySQL starts, then the API. Right: two curl calls. Every request logs its SQL and the rows that came back.
The clip leaves out step 2 and `--reload`. To re-record it, see the top of [docs/demo.tape](docs/demo.tape).*

You need **Docker Desktop** (running) and **Python 3**. MySQL already installed and you'd
rather not use Docker? Follow [README-WITHOUT-DOCKER.md](README-WITHOUT-DOCKER.md) instead.

> Don't have them? `brew install python` and `brew install --cask docker-desktop`.
> Tested on Python 3.13 and 3.15.

```bash
# 0. Get the code. Run every command below from this simple-coffee-shop-api folder.
git clone https://github.com/justbixh/simple-coffee-shop-api && cd simple-coffee-shop-api

# 1. Start MySQL. The first start creates the table and 8 menu items from init.sql.
# The very first time, Docker also downloads the MySQL image (about 1 GB).
docker compose up -d --wait

# 2. Install the Python packages into a virtual environment.
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt

# 3. Start the API. --reload restarts it whenever you save a file.
uvicorn app.main:app --reload --no-access-log
```

`--no-access-log` turns off uvicorn's own one-line request log, because our middleware
already logs every request (with more detail).

This terminal is now busy showing the logs: keep it visible. Open a **second terminal** for
everything else:

```bash
cd simple-coffee-shop-api && source .venv/bin/activate
```

`port is already allocated` on 3306? Another MySQL is already running on your Mac. Stop it
(`brew services stop mysql`), or change the left-hand port in `docker-compose.yml` and set
`DB_PORT` to match in `.env`.

Optional: `cp .env.example .env` and edit it. Without a `.env` the defaults in
`app/settings.py` are used, and they already match `docker-compose.yml`.

## Try it

Open **http://localhost:8000/docs**. Every endpoint has a **Try it out** button.
Watch your terminal while you click.

Or with curl, in the second terminal:

```bash
curl "localhost:8000/menu?category=coffee"
curl "localhost:8000/menu?available=true"
curl localhost:8000/menu/1
curl -X POST localhost:8000/menu -H 'content-type: application/json' \
     -d '{"name": "Mocha", "category": "coffee", "price": "4.95"}'
curl -X PUT localhost:8000/menu/1 -H 'content-type: application/json' \
     -d '{"name": "Double Espresso", "category": "coffee", "price": "3.50"}'
curl -X DELETE localhost:8000/menu/1
curl localhost:8000/health
```

The PUT and DELETE lines change the sample data (Espresso is renamed, then removed), and each
POST adds another Mocha. To get the original 8 items back: `docker compose down -v && docker compose up -d --wait`
(this deletes all data). In the clip above, `| jq` only makes the JSON readable: `brew install jq`,
or leave it off.

| Method | Path | Does |
|---|---|---|
| GET | `/menu?category=&available=` | List items, optionally filtered |
| GET | `/menu/{id}` | One item, or 404 |
| POST | `/menu` | Create an item, returns 201 |
| PUT | `/menu/{id}` | Replace an item, or 404 |
| DELETE | `/menu/{id}` | Delete an item, returns 204, or 404 |
| GET | `/health` | 200 if the database answers, 503 if not |

### With Postman

Import `postman/simple-coffee-shop-api.postman_collection.json` (Postman → Import → drop the file). It has
16 requests in three folders:

1. **Health**: is the API up, and can it reach MySQL?
2. **Menu: full lifecycle**: list, filter, get, create, update, delete, then a 404 for the
   deleted item. Create saves the new id in the `itemId` variable for the requests after it.
3. **Errors on purpose**: a 404 and five 422s, to show what clean errors look like.

Each request has a short description and tests that check the response. To run them all at
once, right-click the collection → **Run collection**. Keep your terminal visible while it runs:
every request prints its log lines there. If the API isn't on `localhost:8000`, change `baseUrl`
in the collection's **Variables** tab.

### Straight to the database

To skip the API and type SQL into MySQL yourself, see [DATABASE.md](DATABASE.md):

```bash
docker compose exec mysql mysql -ucoffee -p coffee   # password: coffee
```

## What each file does

```
simple-coffee-shop-api/
├── app/
│   ├── main.py       the API: logging middleware, error handling, endpoints
│   ├── db.py         connection pool + run_query(), the one place SQL runs and gets logged
│   ├── schemas.py    what valid input and output look like (Pydantic)
│   ├── log.py        loguru setup: format, request id on every line, JSON switch
│   └── settings.py   reads config from environment variables / .env
├── tests/test_api.py tests that call the real API against the real database
├── postman/          Postman collection: every request, ready to click
├── init.sql          creates the menu table and sample data (first start only)
├── DATABASE.md       use the mysql command line: connect, query, back up, reset
├── README-WITHOUT-DOCKER.md  run it on a MySQL you already have installed
├── docker-compose.yml runs MySQL
├── .env.example      every setting you can change
├── docs/architecture.excalidraw   the diagram (see below)
├── docs/*.html       explainer pages (see "Explainer pages")
└── docs/demo.tape    script that records docs/demo.webp, the clip above
```

## Follow one request through the logs

Open `docs/architecture.excalidraw` at [excalidraw.com](https://excalidraw.com) (menu → Open)
or with the VS Code "Excalidraw" extension. The top half shows the pieces. The bottom half
follows the request below step by step, and each step shows the log line it produces.

Run `curl "localhost:8000/menu?category=coffee"` and read the four lines it logs:

**1. `→ request  GET /menu?category=coffee  client=127.0.0.1  agent=curl/8.7.1`**
The middleware in `main.py` runs before anything else. It gives the request a short random
id (`4e841ee1`) and logs the method, the path with its query string, who sent it and with
what program. Every later line for this request carries the same id, so you can pick out
one request even when hundreds are mixed together.

**2. FastAPI checks the input (no log line).**
`category` must be `coffee`, `tea` or `pastry` (see `Category` in `schemas.py`). Try
`?category=juice`: you get a 422 explaining what's wrong, and no SQL runs at all.

**3. `sql  SELECT ... WHERE 1=1 AND category = %s ORDER BY id  params=('coffee',)`**
`list_items()` builds the SQL. Notice that `coffee` is **not** inside the SQL string. It
travels separately in `params`, and the driver inserts it safely. This is what stops
SQL injection. Never build SQL with f-strings from user input.

**4. MySQL runs the query (no log line: it happens inside MySQL).**
`run_query()` in `db.py` borrows an already-open connection from the pool, so it doesn't
have to log in to MySQL again on every request, and sends the SQL and params.

**5. `result  4 rows in 3.0ms  [{"id": 1, "name": "Espresso", ...}]`**
The rows come back as Python dicts. `run_query()` logs how many there were, how long it
took and the first 5 rows, then gives the connection back to the pool.

**6. `← response 200  5.7ms`**
The rows are turned into JSON (Pydantic turns MySQL's `available: 1` into `true`). The
middleware adds an `X-Request-ID: 4e841ee1` header to the response and logs the status
and total time. Database 3.0 ms out of 5.7 ms total.

A **POST** logs two `sql`/`result` pairs: the `INSERT`, then a `SELECT` to read the new
row back.

## Errors

| Situation | Caller gets | Log shows |
|---|---|---|
| Item doesn't exist | `404 {"detail": "Menu item 999 not found"}` | the SELECT returning `0 rows` |
| Bad input | `422` with which field is wrong and why | request + response only (no SQL ran) |
| Database down | `503 {"detail": "Database unreachable"}` on `/health`<br>`500 {"detail": "Internal server error"}` elsewhere | `ERROR` with the full traceback, under the same request id |

The 500 on purpose says nothing useful to the caller: internal details help attackers. The
full story is in the log, and the caller can quote the `X-Request-ID` header when reporting
it.

## Configuration

All settings are in `.env.example`. Two worth trying:

- `LOG_JSON=true`: every log line becomes one JSON object. Harder for you to read, but
  this is what production log tools (Datadog, Grafana Loki, CloudWatch) want, because they can
  search by field, e.g. "all lines with request_id = 4e841ee1".
- `LOG_LEVEL=WARNING`: hides the INFO lines, so you only see problems.

## Tests

With MySQL running, in a terminal where the venv is active:

```bash
source .venv/bin/activate   # if this terminal doesn't show (.venv) yet
pytest -q
```

The tests call the API like a real client and use the real database. Tests that change data
create their own item and delete it again; the filter test reads the sample data from `init.sql`.

## Things that might surprise you

- **Prices come back as strings** (`"price": "4.50"`). This is deliberate. Prices are stored as
  `DECIMAL(6,2)` and handled as Python `Decimal`, never `float`, because floats can't store
  money exactly (in Python `0.1 + 0.2` is `0.30000000000000004`). JSON numbers *are* floats
  in most languages, so the exact value is sent as a string.
- **`available` is `1`/`0` in the `result` log, `true`/`false` in the API.** MySQL has no
  real boolean type. `BOOLEAN` is just a tiny number. Pydantic converts it.
- **No `RETURNING` in MySQL.** Postgres can return the new row from an `INSERT`. MySQL can't,
  so `create_item()` reads `lastrowid` and runs a `SELECT`.
- **Database times are UTC.** `created_at` comes from the MySQL container's clock.
- **Edited `init.sql` but nothing changed?** It only runs when the database is empty.
  Reset with `docker compose down -v && docker compose up -d --wait` (this deletes all data).

## Explainer pages

Open these in a browser. In VS Code, open this folder and accept the recommended extensions
(listed in `.vscode/extensions.json`). Then right-click an `.html` file → **Show Preview** to open
it in your browser, and click `docs/architecture.excalidraw` to see the diagram.

- `docs/how-it-connects.html`: a 3D model of browser, backend and MySQL that you can turn by
  dragging, with the request played step by step. It also explains database servers and clients,
  connection pools, and what MySQL does with a query.
- `docs/tool-map.html`: every layer of this project, the common alternatives at each one, and
  why we picked what we did. It starts with "Does Python come with MySQL?" (No, it comes with
  SQLite.)
- `docs/tool-path.html`: the same choices as a picture: product logos, with a pink line through
  the tool picked at each layer and the alternatives beside it.

## Ideas for next steps

- Add `orders` and `order_items` tables to learn JOINs and transactions.
- Add pagination (`?limit=20&offset=40`).
- Use Alembic for database migrations instead of `init.sql`.
- Add login with API keys or JWT.
- Run the API itself in Docker too, next to MySQL.
- Run the tests automatically on every push with GitHub Actions.
