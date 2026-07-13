# Claude Code Observability Stack

[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Docker](https://img.shields.io/badge/Docker-Ready-blue?logo=docker)](local/docker-compose.yml)
[![Railway](https://img.shields.io/badge/Railway-Deployable-purple?logo=railway)](railway/README.md)

A complete observability solution for monitoring **Claude Code** usage, performance, and costs. Claude Code emits OpenTelemetry metrics and events; this stack collects them and turns them into Grafana dashboards covering cost analysis, token usage, tool performance, session activity, and error tracking.

Forked from [ColeMurray/claude-code-otel](https://github.com/ColeMurray/claude-code-otel), which provides the original local docker-compose stack. This fork adds a production deployment of the same stack on [Railway](https://railway.app).

## How It Works

```
Claude Code → OpenTelemetry Collector → Prometheus (metrics) + Loki (events/logs)
                                     ↓
                              Grafana (visualization & analysis)
```

Claude Code is configured (via `OTEL_*` environment variables) to export telemetry to the OpenTelemetry Collector. The collector fans metrics out to Prometheus and events/logs out to Loki. Grafana is pre-provisioned with both datasources and ready-made dashboards.

See [docs/CLAUDE_OBSERVABILITY.md](docs/CLAUDE_OBSERVABILITY.md) for the full reference on Claude Code's telemetry: every metric, event, and configuration variable.

## Choose a Deployment

| | [`local/`](local/) | [`railway/`](railway/) |
|---|---|---|
| **What** | Docker Compose stack on your machine | Four Railway services in one project |
| **Best for** | Trying it out, personal use, development | Always-on, team-accessible dashboards |
| **Ingest security** | localhost only | Public OTLP endpoint guarded by a bearer token |
| **Get started** | [local/README.md](local/README.md) | [railway/README.md](railway/README.md) |

Both deployments run the same four components:

| Service | Purpose |
|---------|---------|
| **OpenTelemetry Collector** | Receives OTLP metrics/logs from Claude Code |
| **Prometheus** | Metrics storage & querying |
| **Loki** | Event/log aggregation & storage |
| **Grafana** | Dashboards & visualization |

## Repository Layout

```
├── local/                  # Local docker-compose deployment
│   ├── docker-compose.yml  #   The four-service stack
│   ├── Makefile            #   make up / down / logs / status ...
│   ├── collector-config.yaml
│   ├── prometheus.yml
│   └── grafana/            #   Provisioning (datasources, dashboard provider) + dashboards
├── railway/                # Railway cloud deployment (one directory per service)
│   ├── otel-collector/     #   Public OTLP ingest, bearer-token auth
│   ├── prometheus/
│   ├── loki/
│   └── grafana/            #   Provisioning + dashboards baked into the image
├── docs/
│   ├── CLAUDE_OBSERVABILITY.md  # Full Claude Code telemetry reference
│   └── images/             #   Dashboard screenshots
├── CONTRIBUTING.md
└── LICENSE
```

> **Note:** `local/` and `railway/` are intentionally self-contained and do not share files. Railway can't mount host files the way compose does, so each Railway service bakes its config into its own Docker image. Dashboard changes must be applied to both copies to stay in sync.

## Dashboards

Grafana is provisioned with:

- **Claude Code Observability** — the main dashboard: cost by model, API request tracking, token usage breakdown, tool usage & success rates, session activity, lines of code changed, event logs.
- **Claude Code — Activity & Errors** *(Railway deployment)* — activity and error-focused views.

### Screenshots

**Cost & Usage Analysis** — spending across Claude models, API requests, token usage patterns:

<img src="docs/images/cost-usage-analytics.png" alt="Cost & Usage Analysis Dashboard" width="800">

**User Activity & Productivity** — session analytics, tool usage patterns, code change metrics:

<img src="docs/images/user-activity.png" alt="User Activity & Productivity Dashboard" width="800">

## What Gets Monitored

Metrics (Prometheus):

- `claude_code.session.count` — CLI sessions started
- `claude_code.cost.usage` — session cost by model
- `claude_code.token.usage` — tokens by type (input/output/cache read/cache creation)
- `claude_code.lines_of_code.count` — lines added/removed
- `claude_code.commit.count` / `claude_code.pull_request.count` — git activity
- `claude_code.code_edit_tool.decision` — tool permission decisions

Events (Loki):

- `claude_code.user_prompt` — prompt submissions
- `claude_code.tool_result` — tool execution results and timings
- `claude_code.api_request` / `claude_code.api_error` — API calls, durations, errors

Full definitions and configuration options: [docs/CLAUDE_OBSERVABILITY.md](docs/CLAUDE_OBSERVABILITY.md).

## Connecting Claude Code

Wherever the stack runs, Claude Code is pointed at the collector with environment variables. Local example:

```bash
export CLAUDE_CODE_ENABLE_TELEMETRY=1
export OTEL_METRICS_EXPORTER=otlp
export OTEL_LOGS_EXPORTER=otlp
export OTEL_EXPORTER_OTLP_PROTOCOL=grpc
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4317

claude
```

The Railway deployment uses `http/protobuf` with a bearer token instead — see [railway/README.md](railway/README.md#point-claude-code-at-the-stack).

## Data Retention

Both deployments persist telemetry across restarts/redeploys and keep **1 year** of history:

- **Prometheus**: `--storage.tsdb.retention.time=1y`, size-capped at 4GB. Railway: volume at `/prometheus`; local: named Docker volume.
- **Loki**: `retention_period: 8760h`, enforced by the compactor. Railway: volume at `/loki`; local: named Docker volume.

No long-term-storage service (Mimir/Thanos/Cortex) is needed: Claude Code telemetry is low-cardinality, and a single volume-backed Prometheus handles years of it — even as a centralized dashboard for many apps. Revisit only if you reach millions of active series or need multi-replica HA.

## Security & Privacy

- **User privacy**: prompt content logging is disabled by default (`OTEL_LOG_USER_PROMPTS`).
- **Data isolation**: all telemetry stays in infrastructure you control.
- **Access control**: Grafana sign-up/anonymous access disabled; Railway's public ingest endpoint requires a bearer token.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). In short: follow the metric naming conventions from the telemetry reference, test dashboard changes against real telemetry data, and keep the `local/` and `railway/` Grafana assets in sync when you change dashboards.

## License

MIT — see [LICENSE](LICENSE).

## Acknowledgments

- Original stack by [Cole Murray](https://github.com/ColeMurray/claude-code-otel)
- Built on OpenTelemetry, Prometheus, Loki, and Grafana
