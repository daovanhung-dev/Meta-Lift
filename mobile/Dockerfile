FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="metalift-web" \
      org.opencontainers.image.description="Meta Lift Flutter Web PWA served by Nginx"

ENV METALIFT_API_UPSTREAM="http://server:8000" \
    NGINX_ENVSUBST_FILTER="METALIFT_"

RUN rm -f /etc/nginx/conf.d/default.conf

COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY build/web /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=10s --timeout=5s --retries=6 \
    CMD wget -q -O /dev/null http://127.0.0.1:80/version.json || exit 1
