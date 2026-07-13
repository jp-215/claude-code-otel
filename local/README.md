# Local Deployment (Docker Compose)

Runs the full observability stack on your machine with Docker Compose. This is the original stack from [ColeMurray/claude-code-otel](https://github.com/ColeMurray/claude-code-otel) — good for trying things out, personal use, and dashboard development. For an always-on cloud deployment, see [../railway/](../railway/README.md).

## Prerequisites

- Docker with the Compose plugin (`docker compose`)
- `make` (optional but convenient)

## Quick Start

### 1. Start the stack

```bash
cd local
make up        # or: docker compose up -d
make status
```

| Service | URL | Notes |
|---------|-----|-------|
| Grafana | http://localhost:3000 | login `admin` / `admin` |
| Prometheus | http://localhost:9090 | |
| Loki | http://localhost:3100 | no UI |
| OTel Collector | localhost:4317 (gRPC), localhost:4318 (HTTP) | OTLP ingest |

### 2. Configure Claude Code

```bash
export CLAUDE_CODE_ENABLE_TELEMETRY=1
export OTEL_METRICS_EXPORTER=otlp
export OTEL_LOGS_EXPORTER=otlp
export OTEL_EXPORTER_OTLP_PROTOCOL=grpc
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4317

# Optional: faster export intervals while testing
export OTEL_METRIC_EXPORT_INTERVAL=10000
export OTEL_LOGS_EXPORT_INTERVAL=5000

claude
```

(`make setup-claude` prints these instructions.)

### 3. Open the dashboard

Grafana → http://localhost:3000 (admin/admin). The **Claude Code Observability** dashboard is provisioned automatically. Use Claude Code for a few minutes and panels start filling in.

## Files

```
local/
├── docker-compose.yml       # otel-collector, prometheus, loki, grafana
├── Makefile                 # Management commands (run from this directory)
├── collector-config.yaml    # OTLP in → Prometheus exporter + Loki (OTLP push)
├── prometheus.yml           # Scrapes the collector's :8889 endpoint
└── grafana/
    ├── provisioning/
    │   ├── datasources/datasources.yml   # prometheus + loki datasources
    │   └── dashboards/dashboards.yml     # file-based dashboard provider
    └── dashboards/
        └── claude-code-dashboard.json    # Main dashboard
```

Any `*.json` dashboard dropped into `grafana/dashboards/` is picked up automatically (the whole directory is mounted; the provider rescans every 10 seconds).

## Management Commands

Run from this directory:

```bash
make up                # Start all services
make down              # Stop all services
make restart           # Restart services
make clean             # Remove containers and volumes
make logs              # Tail all logs
make logs-collector    # Tail collector logs only
make status            # Service status + URLs
make validate-config   # Validate compose + collector configs
make setup-claude      # Print Claude Code telemetry setup
```

## Troubleshooting

- **Panels show "No data"** — confirm Claude Code ran with the env vars set, then check Prometheus → Status → Targets: `otel-collector:8889` should be UP. Collector logs (`make logs-collector`) print received telemetry at `debug` verbosity.
- **Port conflicts** — the stack binds 3000, 3100, 4317, 4318, 8889, and 9090 on localhost; stop anything else using those ports or edit the port mappings in `docker-compose.yml`.
- **Config changes not applying** — `docker compose up -d` again after editing mounted configs (collector/prometheus only read them at startup).
