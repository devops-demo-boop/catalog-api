#!/bin/sh
# Container entrypoint: load demo orders once, then start the API.
exec python /app/app.py
