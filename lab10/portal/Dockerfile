FROM python:3.12.8-alpine
ENV PYTHONUNBUFFERED=1
WORKDIR /app
COPY app.py users.txt ./
USER 10001
CMD ["python", "app.py"]
