FROM python:3.11-slim
RUN useradd --uid 10001 app
COPY get_secret.py /app/get_secret.py
USER app
CMD ["python", "/app/get_secret.py"]
