FROM python:3.11-slim
WORKDIR /app
COPY app/ .
# This stands in for "pip install" or "npm install": it puts a library inside /app/vendor
RUN mkdir vendor && echo 'def greet(name): return f"hello {name}, the library works"' > vendor/greetings.py
ENV PYTHONPATH=/app/vendor
CMD ["python", "main.py"]
