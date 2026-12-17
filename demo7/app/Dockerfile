FROM python:3.12.8-slim-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends iputils-ping procps \
    && rm -rf /var/lib/apt/lists/*
RUN setcap -r /usr/bin/ping
ENV PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
CMD ["sh", "/app/start.sh"]
