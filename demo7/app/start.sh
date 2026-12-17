#!/bin/sh
# Container entrypoint: load demo orders once, then start the API.
python /app/seed.py
exec python /app/app.py
