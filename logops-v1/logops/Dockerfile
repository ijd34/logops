FROM nginx:alpine

RUN adduser -D -H -u 10001 appuser \
 && apk add --no-cache libcap \
 && setcap 'cap_net_bind_service=+ep' /usr/sbin/nginx \
 && mkdir -p /var/cache/nginx /var/run /usr/share/nginx/html/report \
 && chown -R appuser:appuser /var/cache/nginx /var/run /usr/share/nginx/html

COPY conf/default.conf /etc/nginx/conf.d/default.conf

RUN printf '<!doctype html><html><head><meta charset="utf-8"><title>logops</title></head><body><h1>logops web</h1><p><a href="/report/">/report/</a></p></body></html>\n' \
      > /usr/share/nginx/html/index.html \
 && chown -R appuser:appuser /usr/share/nginx/html

RUN sed -i 's/^user .*/# user nginx;/' /etc/nginx/nginx.conf \
 && sed -i 's#^pid .*#pid /tmp/nginx.pid;#' /etc/nginx/nginx.conf \
 && sed -i 's#^error_log .*#error_log /dev/stderr notice;#' /etc/nginx/nginx.conf \
 && sed -i 's#/var/log/nginx/access.log#/dev/stdout#' /etc/nginx/nginx.conf

USER appuser
EXPOSE 80

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
