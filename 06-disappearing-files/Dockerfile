FROM alpine:3
ARG VERSION=1
RUN mkdir /site \
 && echo "page from image version $VERSION" > /site/index.html \
 && echo "this file exists only in the image" > /site/extra.txt
CMD ["sh", "-c", "cd /site && grep -H . * 2>/dev/null || echo '(the folder is empty)'"]
