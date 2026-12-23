"""Small link shortener: save a long URL, get a short code back."""

import os
import secrets
import string
from contextlib import asynccontextmanager

import psycopg
from fastapi import FastAPI, HTTPException
from fastapi.responses import RedirectResponse
from pydantic import BaseModel, HttpUrl

# The database address comes from outside, so no password is in the code.
DATABASE_URL = os.environ["DATABASE_URL"]
CODE_CHARS = string.ascii_letters + string.digits
CODE_LENGTH = 7


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Runs once when the app starts: create the table if it is missing.
    with psycopg.connect(DATABASE_URL) as db:
        db.execute(
            "CREATE TABLE IF NOT EXISTS links (code TEXT PRIMARY KEY, url TEXT NOT NULL)"
        )
    yield


app = FastAPI(title="Link shortener", lifespan=lifespan)


class LinkIn(BaseModel):
    url: HttpUrl  # only valid http/https addresses are accepted


@app.get("/healthz")
def healthz():
    # Says only that the app is alive. It does not check the database.
    return {"status": "ok"}


@app.post("/links", status_code=201)
def create_link(link: LinkIn):
    code = "".join(secrets.choice(CODE_CHARS) for _ in range(CODE_LENGTH))
    with psycopg.connect(DATABASE_URL) as db:
        # %s keeps the values separate from the SQL (no SQL injection).
        db.execute("INSERT INTO links (code, url) VALUES (%s, %s)", (code, str(link.url)))
    return {"code": code}


@app.get("/{code}")
def follow_link(code: str):
    with psycopg.connect(DATABASE_URL) as db:
        row = db.execute("SELECT url FROM links WHERE code = %s", (code,)).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Link not found")
    return RedirectResponse(row[0], status_code=307)
