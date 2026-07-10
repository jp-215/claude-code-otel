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

# Provisioning: datasources (uid-pinned), dashboard provider, and dashboard JSON.
COPY provisioning/datasources/datasources.yml /etc/grafana/provisioning/datasources/datasources.yml
COPY provisioning/dashboards/dashboards.yml   /etc/grafana/provisioning/dashboards/dashboards.yml
COPY dashboards/claude-code-dashboard.json    /var/lib/grafana/dashboards/claude-code-dashboard.json

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3000

ENTRYPOINT ["/entrypoint.sh"]
