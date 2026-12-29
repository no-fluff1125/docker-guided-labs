FROM alpine:3
WORKDIR /app
ADD app.sh .
ADD backup.tar.gz /backups/
ADD http://127.0.0.1:8003/tool.tar.gz /tools/
CMD ["sh", "/app/app.sh"]
