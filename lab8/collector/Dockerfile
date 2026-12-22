FROM python:3.12.8-alpine
ENV PYTHONUNBUFFERED=1
WORKDIR /app
COPY collector.py ./
RUN mkdir /evidence && chown 10001 /evidence
USER 10001
CMD ["python", "collector.py"]
