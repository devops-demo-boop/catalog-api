# City lookup API image. Compose builds it from the repo root (context: .)
FROM python:3.12.8-bookworm
WORKDIR /app
COPY . .
RUN pip install --no-cache-dir -r requirements.txt
# the raw exports are only for the notebooks, delete them to keep the image small
RUN rm -rf data/raw
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
