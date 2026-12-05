ARG PYTHON_BASE=python:3.8-slim
FROM ${PYTHON_BASE}
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --only-binary=:all: -r requirements.txt
COPY . .
EXPOSE 5001
CMD ["python", "app.py"]
