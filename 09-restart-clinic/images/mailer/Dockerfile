FROM alpine:3
RUN mkdir /app && printf '#!/bin/sh\necho "mailer: up"\nexec sleep 86400\n' > /app/run.sh && chmod +x /app/run.sh
CMD ["/app/run.sh"]
