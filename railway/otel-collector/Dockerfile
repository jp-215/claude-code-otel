ARG VERSION=latest

FROM otel/opentelemetry-collector-contrib:${VERSION}

# Loki internal DNS default (override in Railway service variables if renamed).
ENV LOKI_INTERNAL_URL=http://loki.railway.internal:3100

# Bake in the config; env vars (OTEL_INGEST_TOKEN, LOKI_INTERNAL_URL) are
# resolved at runtime via ${env:...} substitution.
COPY collector-config.yaml /etc/otel/collector-config.yaml

# 4317 gRPC (internal) · 4318 OTLP HTTP (public ingress) · 8889 Prometheus scrape (internal)
EXPOSE 4317 4318 8889

CMD ["--config=/etc/otel/collector-config.yaml"]
