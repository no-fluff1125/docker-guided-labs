FROM python:3.11-slim
WORKDIR /app
RUN useradd --uid 10001 app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# The price list comes from a partner. Their server wants a token.
COPY fetch_prices.py .
RUN API_TOKEN=tok-old-4711 python fetch_prices.py

ENV DB_PASSWORD=pw-old-summer2024
COPY app.py .
USER app
CMD ["python", "app.py"]
