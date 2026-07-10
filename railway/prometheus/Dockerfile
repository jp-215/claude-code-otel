ARG VERSION=latest

FROM prom/prometheus:${VERSION}

# Run as root so a Railway volume mounted at /prometheus is writable.
USER root

RUN mkdir -p /prometheus && chmod 0777 /prometheus

COPY prometheus.yml /etc/prometheus/prometheus.yml

# Internal-only service (scraped/queried over railway.internal).
EXPOSE 9090

CMD ["--config.file=/etc/prometheus/prometheus.yml", \
     "--storage.tsdb.path=/prometheus", \
     "--storage.tsdb.retention.time=15d", \
     "--web.enable-lifecycle"]
