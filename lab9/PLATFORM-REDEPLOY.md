# Weekly site redeploy (platform team)

Every Sunday at 03:00 we redeploy each site from its project folder, so that
no site runs on old images or keeps stale cache data in its volumes:

    docker compose down -v --rmi local
    docker compose up -d --build

Please do not change these commands. Ask us.

## Volumes that must survive the redeploy

Declare the volume as external in compose.yaml, so that compose never
creates or removes it:

    volumes:
      evidence:
        external: true

Create it once on the Docker host, before the next deploy, in Docker
Desktop (Volumes, Create) or with: docker volume create evidence
