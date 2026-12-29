FROM python:3.11-slim
RUN useradd --uid 10001 app
COPY config.json /etc/app/config.json
COPY app.py /app/app.py
USER app
CMD ["python", "/app/app.py"]
