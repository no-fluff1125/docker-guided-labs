FROM python:3.11-slim
RUN useradd --uid 10001 app
WORKDIR /app
COPY save.py .
USER app
CMD ["python", "save.py"]
