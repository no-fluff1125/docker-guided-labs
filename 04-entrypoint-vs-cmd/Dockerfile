FROM python:3.11-slim
WORKDIR /app
COPY app.py start.sh ./
RUN chmod +x start.sh
ENTRYPOINT /app/start.sh
CMD ["--port", "8000"]
