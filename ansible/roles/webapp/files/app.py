#!/usr/bin/env python3
"""Minimal PostgreSQL-backed status & visits service for techno-lab."""

import datetime
import html
import json
import os
import socket
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import psycopg2

DB_HOST = os.environ["DB_HOST"]
DB_PORT = int(os.environ.get("DB_PORT", "5432"))
DB_NAME = os.environ["DB_NAME"]
DB_USER = os.environ["DB_USER"]
CRED_DIR = os.environ["CREDENTIALS_DIRECTORY"]
DB_PASS_FILE = os.path.join(CRED_DIR, "db_pass")
MAX_BODY = 4096


def read_db_password() -> str:
    with open(DB_PASS_FILE, "r", encoding="utf-8") as fh:
        return fh.read().strip()


def db_connect():
    return psycopg2.connect(
        host=DB_HOST,
        port=DB_PORT,
        dbname=DB_NAME,
        user=DB_USER,
        password=read_db_password(),
        connect_timeout=3,
    )


def fetch_visits(limit: int = 20):
    with db_connect() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT count(*) FROM public.visits;")
            total = cur.fetchone()[0]
            cur.execute(
                "SELECT id, visited_at, note FROM public.visits "
                "ORDER BY id DESC LIMIT %s;",
                (limit,),
            )
            rows = [
                {"id": r[0], "visited_at": r[1].isoformat(), "note": r[2]}
                for r in cur.fetchall()
            ]
    return total, rows


def add_visit(note: str):
    clean_note = (note or "visit").strip()[:200] or "visit"
    with db_connect() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO public.visits (note) VALUES (%s) "
                "RETURNING id, visited_at, note;",
                (clean_note,),
            )
            row = cur.fetchone()
    return {"id": row[0], "visited_at": row[1].isoformat(), "note": row[2]}


class Handler(BaseHTTPRequestHandler):
    server_version = "techno-app"
    sys_version = ""

    def log_message(self, fmt, *args):
        print(f"{self.address_string()} - {fmt % args}", flush=True)

    def send_json(self, code: int, payload: dict):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def send_html(self, code: int, content: str):
        body = content.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = urllib.parse.urlsplit(self.path).path

        if path == "/health":
            try:
                with db_connect() as conn:
                    with conn.cursor() as cur:
                        cur.execute("SELECT 1;")
                self.send_json(200, {"status": "ok", "db": "connected"})
            except Exception as exc:
                self.send_json(503, {"status": "error", "detail": str(exc)})
            return

        if path == "/visits":
            try:
                total, rows = fetch_visits()
                self.send_json(200, {"count": total, "visits": rows})
            except Exception as exc:
                self.send_json(500, {"status": "error", "detail": str(exc)})
            return

        if path == "/":
            try:
                total, rows = fetch_visits(10)
                db_state = "connected"
            except Exception:
                total, rows = 0, []
                db_state = "unavailable"

            items_html = "".join(
                f"<tr><td>{r['id']}</td><td>{html.escape(r['visited_at'])}</td>"
                f"<td>{html.escape(r['note'])}</td></tr>"
                for r in rows
            ) or "<tr><td colspan='3'>No entries yet</td></tr>"

            now = datetime.datetime.now(datetime.timezone.utc).isoformat()
            page = f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>techno-lab app</title>
  <style>
    body {{ font-family: system-ui, sans-serif; max-width: 760px; margin: 2rem auto; padding: 0 1rem; color: #1f2937; }}
    table {{ border-collapse: collapse; width: 100%; margin-top: 1rem; }}
    th, td {{ border: 1px solid #d1d5db; padding: 0.45rem 0.6rem; text-align: left; font-size: 0.9rem; }}
    th {{ background: #f3f4f6; }}
    form {{ margin-top: 1rem; display: flex; gap: 0.5rem; }}
    input[type=text] {{ flex: 1; padding: 0.4rem 0.6rem; }}
    button {{ padding: 0.4rem 0.9rem; cursor: pointer; }}
  </style>
</head>
<body>
  <h1>techno-lab service</h1>
  <p>Host: <b>{html.escape(socket.gethostname())}</b> | DB: <b>{db_state}</b> | Total visits: <b>{total}</b></p>
  <p><small>UTC: {html.escape(now)}</small></p>
  <form method="post" action="/visit">
    <input type="text" name="note" maxlength="200" placeholder="Add a note..." required>
    <button type="submit">Record visit</button>
  </form>
  <table>
    <thead><tr><th>ID</th><th>Timestamp (UTC)</th><th>Note</th></tr></thead>
    <tbody>{items_html}</tbody>
  </table>
</body>
</html>
"""
            self.send_html(200, page)
            return

        self.send_json(404, {"error": "not found"})

    def do_POST(self):
        path = urllib.parse.urlsplit(self.path).path
        if path != "/visit":
            self.send_json(404, {"error": "not found"})
            return

        length = int(self.headers.get("Content-Length", "0"))
        if length < 0 or length > MAX_BODY:
            self.send_json(400, {"error": "invalid body size"})
            return

        raw = self.rfile.read(length).decode("utf-8", errors="replace")
        ctype = self.headers.get("Content-Type", "")
        is_form = "application/x-www-form-urlencoded" in ctype

        if is_form:
            params = urllib.parse.parse_qs(raw)
            note = params.get("note", [""])[0]
        else:
            try:
                data = json.loads(raw) if raw else {}
                note = str(data.get("note", ""))
            except json.JSONDecodeError:
                self.send_json(400, {"error": "invalid json"})
                return

        try:
            row = add_visit(note)
        except Exception as exc:
            self.send_json(500, {"status": "error", "detail": str(exc)})
            return

        if is_form:
            self.send_response(303)
            self.send_header("Location", "/")
            self.end_headers()
        else:
            self.send_json(201, row)


if __name__ == "__main__":
    httpd = ThreadingHTTPServer(("127.0.0.1", 8080), Handler)
    httpd.serve_forever()
