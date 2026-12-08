# City lookup API (demo3)

Small FastAPI service that answers city lookups from `data/cities.csv`.

    docker compose up -d --build
    curl localhost:8083/health
    curl localhost:8083/cities/hanoi

The service reads `MAPS_API_KEY` from `.env` at runtime (compose `env_file`).
`.env` is for local development only and must never end up in an image.

## Team build rules (CI)

- The API image must be at most 500 MB (registry limit).
- A code-only change must rebuild in under 10 seconds, so CI does not
  reinstall the Python packages on every push.
- No secrets inside the image. `.env` is passed at runtime only.
- After every build, run `sh scripts/image-check.sh`. It checks the size limit
  and the .env rule and appends a line to `build-checks.txt`.

## Notes from the last change (unfinished)

The image got very big after the notebook exports were added to `data/raw/`.
I added `docker/.dockerignore` next to the Dockerfile and a `RUN rm -rf data/raw`
step, but the image is still big and every push still takes a long time.
`data/raw/` is in `.gitignore`, so I don't know where the size comes from.
