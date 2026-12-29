FROM python:3.11-slim
WORKDIR /app
RUN python -c "open('/sales.csv', 'w').writelines(f'{i},{i % 100}\n' for i in range(3_000_000))"
COPY app.py report.py ./
CMD ["python", "app.py"]
