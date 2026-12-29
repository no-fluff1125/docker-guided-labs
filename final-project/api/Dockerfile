FROM python:3.11
WORKDIR /app
COPY . .
RUN pip install -r requirements.txt
# Our customers can download this archive with sample notes.
ADD sample-notes.tar.gz /downloads/
ENV DB_PASSWORD=correct-horse-2024
CMD ["./start.sh"]
