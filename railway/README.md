# Deploying the Claude Code Observability Stack to Railway

Railway does **not** run `docker-compose`. Each service below is deployed as its
own Railway service inside **one** Railway project, so they share the private
`*.railway.internal` network. Config is baked into each image (Railway can't
mount host files like compose volumes).

```
Claude Code (your laptop)
        │  OTLP/HTTP + Bearer token
        ▼
[otel-collector]  ← PUBLIC domain (port 4318)
    │ :8889 (scrape)        │ /otlp (push)
    ▼                       ▼
[prometheus]            [loki]          ← both INTERNAL only
    └───────────┬───────────┘
                ▼
           [grafana]  ← PUBLIC domain (port 3000)
```

## Services

| Service        | Root Directory            | Public? | Target port | Volume mount   |
|----------------|---------------------------|---------|-------------|----------------|
| otel-collector | `railway/otel-collector`  | ✅ yes  | `4318`      | –              |
| prometheus     | `railway/prometheus`      | ❌ no   | –           | `/prometheus`  |
| loki           | `railway/loki`            | ❌ no   | –           | `/loki`        |
| grafana        | `railway/grafana`         | ✅ yes  | `3000`      | –              |

> Keep the service **names** exactly `otel-collector`, `prometheus`, `loki`,
> `grafana` — the internal DNS defaults (`<name>.railway.internal`) depend on
> them. If you rename one, override the matching `*_INTERNAL_URL` variable.

## One-time setup

### 1. Create the project & services
In the Railway dashboard: **New Project → Deploy from GitHub repo** (this repo).
Then **Add Service → GitHub Repo** three more times so you have four services.
For each service open **Settings → Root Directory** and set it per the table
above. Builder is auto-detected as Dockerfile.

### 2. Generate the ingest token
```sh
openssl rand -hex 32
```
Copy the output — it's your `OTEL_INGEST_TOKEN`.

### 3. Set service variables (Railway → each service → Variables)

**otel-collector**
```
OTEL_INGEST_TOKEN = <the token from step 2>
```

**grafana**
```
PORT                       = 3000
GF_SECURITY_ADMIN_PASSWORD = <a strong password>
GF_SERVER_ROOT_URL         = https://<grafana-domain>.up.railway.app
```
(You'll get the domain in the next step — set the variable, then redeploy.)

> **Why `PORT=3000` matters:** Railway's health check probes `$PORT`, not the
> public domain's target port. Grafana listens on a fixed 3000, so without
> `PORT=3000` Railway probes a random injected port, `/api/health` never
> answers, and the deploy crash-loops despite Grafana being healthy.

**otel-collector** (in addition to the token)
```
PORT = 4318
```
(No health check configured, but this keeps Railway's proxy/domain defaults
pointed at the OTLP HTTP port.)

prometheus and loki need **no** variables.

### 4. Networking
- **grafana** → Settings → Networking → **Generate Domain**, target port `3000`.
- **otel-collector** → Settings → Networking → **Generate Domain**, target port `4318`.
- **prometheus** and **loki** → leave private (no domain).

### 5. Volumes (REQUIRED — without them all data is wiped on every deploy)
- **prometheus** → add a Volume mounted at `/prometheus`.
- **loki** → add a Volume mounted at `/loki`.

Via the Railway CLI (service flag takes the service **ID** from `railway status --json`):
```sh
railway volume -s <prometheus-service-id> add -m /prometheus
railway volume -s <loki-service-id> add -m /loki
railway volume list   # verify both mounts
```

Retention once volumes are attached: Prometheus keeps **1 year** of metrics,
size-capped at 4GB so it never outgrows the default 5GB volume (see
`prometheus/Dockerfile`); Loki keeps **1 year** of logs (`loki-config.yaml`,
`retention_period`). Do **not** add a volume to grafana — its dashboards are
baked into the image at `/var/lib/grafana/dashboards`, and a volume mounted
there would shadow them. Grafana stays stateless; dashboard edits belong in
the repo.

### 6. Deploy
Deploy prometheus + loki first, then otel-collector, then grafana (order isn't
strict — Railway retries until internal DNS resolves).

## Point Claude Code at the stack

On the machine running Claude Code, export these (use the **collector** domain):

```sh
export CLAUDE_CODE_ENABLE_TELEMETRY=1
export OTEL_METRICS_EXPORTER=otlp
export OTEL_LOGS_EXPORTER=otlp
export OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
export OTEL_EXPORTER_OTLP_ENDPOINT=https://<collector-domain>.up.railway.app
export OTEL_EXPORTER_OTLP_HEADERS="Authorization=Bearer <OTEL_INGEST_TOKEN>"
```

Then run Claude Code normally. Open `https://<grafana-domain>.up.railway.app`,
log in as `admin` with your password — the **Claude Code** dashboard is already
provisioned.

## Verify

```sh
# Collector health (should NOT 200 without auth on the OTLP path — 401/415 is fine)
curl -s https://<collector-domain>.up.railway.app/v1/metrics -o /dev/null -w "%{http_code}\n"

# Grafana health
curl -s https://<grafana-domain>.up.railway.app/api/health
```

If Grafana panels read "No data", confirm (a) Claude Code has run some commands
with the env vars set, and (b) Prometheus target `otel-collector.railway.internal:8889`
is UP under Grafana → Connections → prometheus, or in the collector logs.

## Security notes
- The collector's public OTLP endpoint is guarded by the bearer token. Rotate it
  by changing `OTEL_INGEST_TOKEN` on the collector and the client env var.
- Grafana sign-up and anonymous access are disabled; access is admin-password only.
- gRPC (4317) is intentionally left internal — Claude Code uses HTTP here.
