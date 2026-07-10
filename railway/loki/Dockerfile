ARG VERSION=latest

FROM grafana/loki:${VERSION}

# Run as root so a Railway volume mounted at /loki is writable.
USER root

RUN mkdir -p /loki/chunks /loki/rules /loki/tsdb-index /loki/tsdb-cache \
             /loki/compactor /loki/rules-temp \
    && chmod -R 0777 /loki

COPY loki-config.yaml /etc/loki/loki-config.yaml

# Internal-only service.
EXPOSE 3100

ENTRYPOINT ["/usr/bin/loki"]
CMD ["-config.file=/etc/loki/loki-config.yaml"]
