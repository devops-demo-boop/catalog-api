# Read-only nginx containers (platform team)

Our standard for running nginx with a read-only root file system. nginx
writes its cache, its pid file and its logs, so each of these folders gets
a tmpfs. Add under the service in compose.yaml:

    read_only: true
    tmpfs:
      - /var/cache/nginx
      - /var/run
      - /var/log/nginx

A tmpfs lives in memory and starts empty every time the container starts.
