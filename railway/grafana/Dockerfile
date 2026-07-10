ARG VERSION=latest

FROM grafana/grafana-oss:${VERSION}

USER root

# Internal DNS defaults (override in Railway service variables if renamed).
ENV PROMETHEUS_INTERNAL_URL=http://prometheus.railway.internal:9090
ENV LOKI_INTERNAL_URL=http://loki.railway.internal:3100

# Public, single-user hardening: no self sign-up. The admin password MUST be
# supplied at runtime via GF_SECURITY_ADMIN_PASSWORD (Railway service variable).
ENV GF_USERS_ALLOW_SIGN_UP=false
ENV GF_AUTH_ANONYMOUS_ENABLED=false
ENV GF_FEATURE_TOGGLES_ENABLE=logsSampleInExplore

# Grafana listens on a fixed port 3000 (its default). Set Railway's target
# port to 3000. We intentionally do NOT bind to Railway's injected $PORT —
# doing so put Grafana on a random port while the proxy targeted 3000, which
# made the app unreachable and crash-looped the healthcheck.
ENV GF_SERVER_HTTP_PORT=3000

# Provisioning: datasources (uid-pinned), dashboard provider, and dashboard JSON.
COPY provisioning/datasources/datasources.yml /etc/grafana/provisioning/datasources/datasources.yml
COPY provisioning/dashboards/dashboards.yml   /etc/grafana/provisioning/dashboards/dashboards.yml
COPY dashboards/claude-code-dashboard.json    /var/lib/grafana/dashboards/claude-code-dashboard.json

EXPOSE 3000

# Inherit the stock Grafana entrypoint (/run.sh) from the base image.
