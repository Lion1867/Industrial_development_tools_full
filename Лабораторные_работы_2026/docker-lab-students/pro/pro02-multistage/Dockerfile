FROM python:3.8-slim AS builder
WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential libpq-dev \
    && rm -rf /var/lib/apt/lists/*
COPY requirements.txt .
RUN python -m pip install --no-cache-dir --no-binary=psycopg2 \
    --prefix=/install -r requirements.txt

FROM python:3.8-slim AS runtime
WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq5 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=builder /install/ /usr/local/
COPY app.py .
EXPOSE 5001
CMD ["python", "app.py"]
