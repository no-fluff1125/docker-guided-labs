FROM alpine:3
ENV APP_ENV=development
ENV LOG_LEVEL=debug
COPY app.sh /app/app.sh
RUN echo "Welcome to the $APP_ENV site" > /app/welcome.txt
CMD ["sh", "/app/app.sh"]
