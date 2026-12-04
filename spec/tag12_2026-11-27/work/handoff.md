# Handoff: SAII Tag 12, Mattermost-Alarmierung umgesetzt und bewiesen

Date: 2026-12-04, work done 10:45–11:50 (Europe/Zurich). For the agents writing the Tag 12 Abgaben (Nachweis Mattermost + Grafana, Nachweis ELK → Mattermost, Use Cases v2, Incident Report, video script). Spec: [`../spec.md`](../spec.md). All times below are Europe/Zurich (CET) unless marked UTC.

Secrets: none in this file. Where they live is in "Secrets" below. Links in quoted alert messages are replaced by `<URL>`.

## Deployed

| What | Version / value |
| --- | --- |
| App repo `SAII_Zeiterfassung` | `main` at `ec76d07` (Tag 12 commits `001c3b9`, `b6abfb8`, `d0ceb98`, `3a0c85b`, `ec76d07`), pulled on LM2 `~/SAII_Zeiterfassung` |
| Mattermost | `mattermost/mattermost-team-edition:12.1.1` (12.1.0 from the draft exists too, 12.1.1 is the latest 12.1 patch; 12.2 only as rc on 04.12.) |
| PostgreSQL | `postgres:17.12-alpine` |
| Blackbox exporter (new) | `prom/blackbox-exporter:v0.29.1`, default config, module `http_2xx` |
| Grafana | `grafana/grafana:12.0.2` (unchanged image, recreated with new env) |
| Prometheus | `prom/prometheus:v3.5.0` (restarted for the new scrape job) |
| ELK | 9.5.7 (Elasticsearch, Kibana, Logstash, Filebeat), Kibana recreated once with the encryption key, Logstash restarted once |
| App | `zeiterfassung:1.5`, unchanged |
| Elastic licence | **trial**, started 04.12.2026 10:55:54, expires **2027-01-03 09:55:54 UTC = 03.01.2027 10:55 CET** (was basic) |
| Extra on LM2 | `make` installed with apt (wasn't there) |

Compose projects on LM2: `zeiterfassung` (root `docker-compose.yml`), `saii-elk` (`logging/compose.yaml`), `saii-mattermost` (`mattermost/compose.yaml`, new). Mattermost: `http://192.168.120.60:8065`, team `saii` (display name `SAII`), channel `alerts`, admin `saii-admin`, incoming webhook `saii-alerts` (description "Grafana und Kibana").

## How each step was done

All code changes on the laptop in `modules/saii/zeiterfassung`, committed, pushed, then `git pull` on LM2. No tracked file was edited on LM2.

### 1. Mattermost

- Draft reviewed and finished (D3): image tags pinned to existing tags (checked with the Docker Hub API), webhook JSON parsing in `setup-mattermost.sh` switched from `sed` to `python3` (the draft broke on `mmctl webhook list --json` printing `null` when there is no webhook), `umask 077` and `chmod 600` for the `.env` files.
- New Make targets: `make mattermost-up` (needs `mattermost/.env`, starts the stack, runs `setup-mattermost.sh`, recreates Grafana so it gets the webhook URL), `make mattermost-down`, `make elk-alerting`. `make elk-up` now creates `logging/.env` with a random `KIBANA_ENCRYPTION_KEY` if it is missing.
- Images pulled first (10:45–10:48, load stayed < 1.5), apt was idle.
- `mattermost/.env` (from `env.example`, mode 600) was written over SSH stdin from the laptop copy, never on a command line.
- 10:51:12 `make mattermost-up`: stack up, admin/team/channel created, then failed on the webhook step (the `null` bug). Fixed (`b6abfb8`), 10:52:03 rerun: webhook created, URL written to `~/SAII_Zeiterfassung/.env` (mode 600), Grafana recreated (10:52:06). A third run printed "exists" for everything (idempotent).
- Evidence: `02_mattermost_compose_config_redacted.txt` (`docker compose config`, passwords as `<REDACTED>`), `02_docker_compose_ps_und_env_rechte.txt` (ps of all stacks, Grafana env with redacted URL, `ls -l` of the three `.env` files, all `-rw-------`).

### Restart test

10:56:35 `docker compose -f mattermost/compose.yaml down` then `up -d` (containers removed and recreated, named volumes kept). 10:57:04 after: users `saii-admin`, `system-bot`, `calls`, team `saii`, channels `alerts`, `off-topic`, `town-square`, incoming webhook `saii-alerts` still bound to the same channel id. Login in the UI works afterwards (screenshots after 10:57 are all logged in as `saii-admin`). Evidence `02_mattermost_restart_test.txt`.

### 2. Webhook test

10:53:14 one `curl -H 'Content-Type: application/json' -d '{"username":"Webhook-Test","text":"…"}' "$MATTERMOST_WEBHOOK_URL"` on LM2 with the URL sourced from `.env` (never printed). Result `HTTP 200 in 0.010302s`, body `ok`. The message appears in `alerts` as bot "Webhook-Test" at 10:53 (`03_mattermost_alerts_webhooktest_p1_firing.png`, `03_webhook_test_http_status.txt`).

Text: `:white_check_mark: Webhook-Test SAII Tag 12 von LM2 (04.12.2026 10:53:14). Kein Alarm.`

### 3. Grafana alerting as code

Files: `monitoring/grafana/provisioning/alerting/mattermost.yml` (template, contact point, policies) and `rules.yml`. Grafana 12.0.2 supports the webhook integration with a custom payload (`payload.template`, checked via `/api/alert-notifiers?version=2`), so the draft's webhook type stayed, not the Slack type from the slide demo. Grafana env: `MATTERMOST_WEBHOOK_URL` (from `.env`), `TZ=Europe/Zurich`, `GF_SERVER_ROOT_URL=http://192.168.120.60:3000`.

Contact point `Mattermost alerts` (uid `mattermost-alerts`), type webhook, `httpMethod: POST`, `url: $MATTERMOST_WEBHOOK_URL`, resolve messages on, payload `{{ coll.Dict "username" "Grafana" "text" (tmpl.Exec "saii.mattermost.text" .) | data.ToJSONPretty " " }}`.

Message template `saii.mattermost.text` (German), per alert:
- Firing: `:red_circle: **FIRING** · **<alertname>** · Priorität <severity>`, `**Was:**` summary, `**Wo:** <service> auf <host>, Umgebung <environment>`, `**Seit:**` start time, `**Messwert:** <value> (Schwelle <threshold>)`, `**Nächster Schritt:**` description, `[Runbook](…) · [Dashboard](…)`.
- Resolved: same head with `:large_green_circle: **RESOLVED**`, `**Behoben:**` end time, current value, `**Nächster Schritt:** prüfen, ob der Dienst stabil läuft, Ursache und Massnahme dokumentieren.`
- Changed at 11:05 (`3a0c85b`): the resolved message first showed `Seit: … · behoben: …` with both times equal, because Grafana resets `StartsAt` when an alert resolves. The P1 resolved messages still show the old form.

Notification policy (export in `41_grafana_contact_point_policy_export.txt`, screenshot `43_…`):
- Default policy: receiver `Mattermost alerts`, group by `alertname, service, instance`, 30 s / 5 min / 4 h (safety net, controlled default receiver).
- Child policy: matchers `environment = dmz`, `team = saii`, receiver `Mattermost alerts`, group by `alertname, service, instance`, group wait 30 s, group interval 5 min, repeat interval 4 h, resolved messages on (contact point setting `disableResolveMessage: false`).

Rules, folder `SAII`, evaluation every 10 s, all with labels `team=saii`, `environment=dmz`, `service`, `severity`, `host=LM2` (rule labels override the Prometheus label `environment="kunde"`, checked on the live alert instances):

| Rule (uid) | Group | Query A | Condition | for | noData | severity / service | UC |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `ZeiterfassungUnhealthy` (`zeiterfassung-unhealthy`, new) | zeiterfassung | `probe_success{job="zeiterfassung-health"}` | < 1 | 1m | Alerting | critical / zeiterfassung | UC-B |
| `ZeiterfassungDown` | zeiterfassung | `up{job="zeiterfassung"}` | < 1 | 1m | Alerting | critical / zeiterfassung | UC-C |
| `ZeiterfassungHighErrorRate` | zeiterfassung | `100 * sum(rate(http_requests_total{job="zeiterfassung",status=~"5.."}[5m])) / sum(rate(http_requests_total{job="zeiterfassung"}[5m]))` | > 5 | 5m | OK | warning / zeiterfassung | UC-D (Grafana) |
| `ZeiterfassungSlowStamps` | zeiterfassung | p95 of `/stamp` in ms, 5m | > 500 | 10m | OK | warning / zeiterfassung | – |
| `LM2HighCpuUsage` | lm2 | `100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{job="lm2-node",mode="idle"}[1m])))` | > 85 | 1m | OK | warning / lm2 | UC-E |
| `LM2HighMemoryUsage` | lm2 | RAM used % | > 85 | 5m | OK | warning / lm2 | – |
| `LM2NodeDown` | lm2 | `up{job="lm2-node"}` | < 1 | 1m | Alerting | critical / lm2 | – |
| `LM2RootFilesystemLow` | lm2 | `/` free % | < 15 | 10m | OK | warning / lm2 | – |

Annotations on every rule: `summary`, `description`, `value` (`{{ if .Values.A.Value }}{{ humanize .Values.A.Value }}{{ else }}0{{ end }}`), `threshold`, `runbook_url` (GitHub, `monitoring/runbooks/<name>.md`), `dashboard_url` (`http://192.168.120.60:3000/d/lm2-kundenmonitoring`).

`LM2HighCpuUsage` changed from `for: 5m` to `for: 1m` (spec), and also from `rate(…[5m])` to `rate(…[1m])`: with a 5-minute rate a 3-minute load on 1 vCPU never reaches 85 % (LEARNINGS 2026-11-13).

### 4. Blackbox exporter (UC-B)

`blackbox-exporter` service in `docker-compose.yml`, Prometheus job `zeiterfassung-health` (`metrics_path: /probe`, `module: [http_2xx]`, target `http://zeiterfassung:8080/health`, relabelled to `blackbox-exporter:9115`, labels `environment: kunde`, `host: LM2`). Started 10:50:17 with `docker compose up -d --no-deps blackbox-exporter`, then `docker compose restart prometheus` (the config is a single-file bind mount, so a `git pull` isn't visible until restart). `probe_success` = 1 at 10:50:57.

### 5. Kibana → Mattermost

- `logging/.env` with `KIBANA_ENCRYPTION_KEY` (64 hex chars, mode 600). 10:53:19 `make elk-up`: only Kibana recreated (the one expected recreate), data views already there, done 10:54:50, load peaked at 9.94 and was 3.4 a minute later.
- 10:55:54 `make elk-alerting`: trial licence started, then the connector call failed with HTTP 400. Cause: in Kibana 9.5.7 the `.webhook` connector takes the URL in `config.url`, `secrets` only holds user/password. Fixed (`d0ceb98`), rerun: connector and both rules created. Before the key was set, `/api/actions/connector_types` answered 500 (alerting needs the encryption key), afterwards 200.
- 10:56:28 connector test via `POST /api/actions/connector/saii-mattermost/_execute`: status `ok`, message in `alerts` as bot "Kibana".
- 11:20:27 after P2: rules recreated with `make elk-alerting` (fix of the group variable, see below).

Connector `saii-mattermost` (name `Mattermost alerts`, type `.webhook`): `method: post`, `hasAuth: false`, header `Content-Type: application/json`, `url: http://192.168.120.60:8065/hooks/<REDACTED>`. Full secret-free export in `32_kibana_connector_regeln_lizenz.txt`.

Rules (both `.es-query`, consumer `alerts`, every 1 min, tags `saii, mattermost`, `timeField @timestamp`, `size 10`, `excludeHitsFromPreviousRun: false`, two actions on `saii-mattermost` with `notify_when: onActionGroupChange`: group `query matched` → Firing text, group `recovered` → Recovered text):

| Rule id / name | Index | Query (Lucene `query_string`) | Threshold | Window | Group by (top 10) | Runbook |
| --- | --- | --- | --- | --- | --- | --- |
| `saii-ssh-failed-logins` / `LM2 SSH-Fehlversuche` (UC-A) | `logs-lm2-system-*` | `event.action:"ssh-login" AND event.outcome:"failure"` | count > 2 (= ≥ 3) | 5 min | `source.ip` | `lm2-ssh-failed-logins.md` |
| `saii-app-5xx` / `Zeiterfassung Serverfehler (ELK)` (UC-D, ELK half) | `logs-zeiterfassung-*` | `service.name:"zeiterfassung" AND http.response.status_code:>=500` | count > 4 (= ≥ 5) | 5 min | `url.path` | `zeiterfassung-errors.md` |

Firing body (JSON `{"username":"Kibana","text":…}`): `:red_circle: **FIRING** · **<name>** · Priorität warning`, `**Was:**`, `**Wo:** LM2, Umgebung dmz`, `**Gruppe (<field>):** {{alert.id}} · **Anzahl:** {{context.value}} in 5 Minuten (Schwelle ≥ n)`, `**Zeit:**` `{{context.date}}` in Swiss time (`{{#FormatDate}}…; Europe/Zurich; DD.MM.YYYY HH:mm:ss{{/FormatDate}}`), `**Treffer:**` one line per hit (SSH: time, `Host {{_source.host.name}}`, `Person {{_source.user.name}}`, `Quell-IP {{_source.source.ip}}`; 5xx: time, method, path → status), `**Nächster Schritt:** Runbook abarbeiten. [Runbook](…) · [Kibana]({{context.link}})`. Recovered body: `:large_green_circle: **RESOLVED** · **<name>**`, `**Gruppe (<field>):** {{alert.id}} · keine Häufung mehr in den letzten 5 Minuten`, `**Zeit:**` `{{date}}` in Swiss time, runbook link.

The draft's app-login rule is gone (D1, no login yet).

### 6. Runbooks (`monitoring/runbooks/`, German)

- new `lm2-ssh-failed-logins.md` and `zeiterfassung-unhealthy.md`, each with Prüfschritte, Sichere Massnahme, Erfolgskriterium
- `zeiterfassung-down.md` rewritten in the same structure after P1: `docker compose ps -a` (without `-a` a stopped container doesn't show up at all), what `Exited (0)` and `Handling signal: term` mean, that `ZeiterfassungUnhealthy` fires together with it, that Resolved can take up to 5 min (group interval), never `down -v`
- `lm2-high-cpu.md` rewritten in the same structure (1 minute, check apt/pulls/restarts, never restart all of ELK at once)
- `zeiterfassung-errors.md` unchanged. Incident-related improvement ideas are under "Open issues", not yet in a runbook.
- No webhook URL in any runbook.

### 7. Secrets section

In `zeiterfassung/README.md`, section "secrets" (plus a new "alerting (Mattermost)" section): which secret, where, mode, who can read it, how to rotate the webhook. See "Secrets" below.

## Proof runs

Each run was marked on LM2 with `logger -t tag12-p<n> …` (visible in Kibana as `message: "tag12-p…"`) and logged in `~/tag12-runs.log`. Only one run at a time, each waited for Resolved.

### P1: Grafana, app down (UC-C, plus UC-B)

| Time | Event | Source |
| --- | --- | --- |
| 10:57:32 | Fault: `docker stop zeiterfassung` (`logger -t tag12-p1 "P1 START …"`) | runs log, journal |
| 10:57:55 | `ZeiterfassungDown` Pending (A=0) | Grafana history |
| 10:58:50 / 10:58:55 | Alerting (StartsAt / history entry) | Mattermost "Seit", Grafana history |
| 10:59:25 | **FIRING ZeiterfassungDown** in Mattermost | Mattermost |
| 10:59:28 | **FIRING ZeiterfassungUnhealthy** in Mattermost (probe fails too, expected) | Mattermost |
| 10:59:37 | Runbook `zeiterfassung-down`: `docker compose ps -a` → `Exited (0) 2 minutes ago`, logs → `Handling signal: term`, `curl /health` → `000` | `10_p1_runbook_ausgabe.txt` |
| 10:59:37 | Fix: `docker compose up -d zeiterfassung` | same |
| 10:59:58 | `/health` 200, `Up 20 seconds (healthy)` | same |
| 10:59:50 / 10:59:55 | Grafana Normal (EndsAt / history) | Mattermost "behoben", history |
| 11:04:25 | **RESOLVED ZeiterfassungDown** in Mattermost | Mattermost |
| 11:04:28 | **RESOLVED ZeiterfassungUnhealthy** in Mattermost | Mattermost |

Detection: 1 min 53 s from stop to the Mattermost message (scrape 15 s + `for: 1m` + group wait 30 s). Resolved message 4 min 48 s after the fix: the group interval (5 min) holds the resolved notification back.

Messages as received (template before the 11:05 fix):

```text
:red_circle: **FIRING** · **ZeiterfassungDown** · Priorität critical
**Was:** Zeiterfassung ist nicht erreichbar
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 10:58:50
**Messwert:** 0 (Schwelle up = 0)
**Nächster Schritt:** Prometheus erreicht /metrics der Zeiterfassung seit mindestens einer Minute nicht. Personen können nicht stempeln. Container prüfen und neu starten.
[Runbook](<URL>) · [Dashboard](<URL>)
```

```text
:red_circle: **FIRING** · **ZeiterfassungUnhealthy** · Priorität critical
**Was:** Zeiterfassung ist unhealthy (/health schlägt fehl)
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 10:58:50
**Messwert:** 0 (Schwelle probe_success = 0)
**Nächster Schritt:** Der Health-Check /health antwortet seit mindestens einer Minute nicht mit 200, Stempeln schlägt wahrscheinlich fehl. Runbook abarbeiten: /health und /data im Container prüfen.
[Runbook](<URL>) · [Dashboard](<URL>)
```

```text
:large_green_circle: **RESOLVED** · **ZeiterfassungDown** · Priorität critical
**Was:** Zeiterfassung ist nicht erreichbar
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 10:59:50 · **behoben:** 04.12.2026 10:59:50
**Messwert:** 1 (Schwelle up = 0)
**Nächster Schritt:** Prometheus erreicht /metrics der Zeiterfassung seit mindestens einer Minute nicht. Personen können nicht stempeln. Container prüfen und neu starten.
[Runbook](<URL>) · [Dashboard](<URL>)
```

(`RESOLVED ZeiterfassungUnhealthy` at 11:04:28 is the same with the Unhealthy texts, value 1.) The "Seit" in the resolved messages is wrong (Grafana resets the start time on resolve), fixed afterwards, P3/P4 show the corrected form with only "Behoben".

### P2: SSH failed logins (UC-A)

| Time | Event | Source |
| --- | --- | --- |
| 11:11:21 | Start (`logger -t tag12-p2 …`) | journal |
| 11:11:23, :28, :35, :39 | 4 × `Failed password for invalid user saii-angreifer from 192.168.110.70` | auth.log, Kibana |
| 11:12:21 | Rule run matches (count 4) | Kibana |
| 11:12:24 | **FIRING LM2 SSH-Fehlversuche** in Mattermost | Mattermost |
| 11:12:38 | Runbook: same source IP has 5 successful `vmadmin` logins (our own key logins) and 4 failures for `saii-angreifer`; `who`; source = KL1/Tailscale = controlled test → no block, documented | `14_p2_runbook_ausgabe.txt` |
| 11:17:22 | Rule run without a group above threshold (5 min after the last failure) | Kibana |
| 11:17:24 | **RESOLVED LM2 SSH-Fehlversuche** in Mattermost | Mattermost |

Detection 63 s after the first failure (≤ 1 min rule interval + ingest). How: from the laptop with `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no -o NumberOfPasswordPrompts=1 saii-angreifer@192.168.120.60` and a wrong password fed through `SSH_ASKPASS`, 4 connections 2 s apart. Traffic from the laptop goes through the Tailscale subnet router on KL1, so LM2 sees source IP 192.168.110.70 (KL1), the same as a login from KL1 itself.

```text
:red_circle: **FIRING** · **LM2 SSH-Fehlversuche** · Priorität warning
**Was:** mindestens 3 fehlgeschlagene SSH-Logins derselben Quell-IP auf LM2 in 5 Minuten
**Wo:** LM2, Umgebung dmz
**Gruppe (source.ip):**  · **Anzahl:** 4 in 5 Minuten (Schwelle ≥ 3)
**Zeit:** 04.12.2026 11:12:21
**Treffer:**
- 04.12.2026 11:11:39 · Host li264-vmLM2 · Person saii-angreifer · Quell-IP 192.168.110.70
- 04.12.2026 11:11:35 · Host li264-vmLM2 · Person saii-angreifer · Quell-IP 192.168.110.70
- 04.12.2026 11:11:28 · Host li264-vmLM2 · Person saii-angreifer · Quell-IP 192.168.110.70
- 04.12.2026 11:11:23 · Host li264-vmLM2 · Person saii-angreifer · Quell-IP 192.168.110.70

**Nächster Schritt:** Runbook abarbeiten. [Runbook](<URL>) · [Kibana](<URL>)
```

```text
:large_green_circle: **RESOLVED** · **LM2 SSH-Fehlversuche**
**Gruppe (source.ip):** 192.168.110.70 · keine Häufung mehr in den letzten 5 Minuten
**Zeit:** 04.12.2026 11:17:22
[Runbook](<URL>)
```

The empty "Gruppe" in the Firing message: `{{context.group}}` is empty for `.es-query` in Kibana 9.5.7. Changed to `{{alert.id}}` (`ec76d07`), which the P3 messages show working (`/board`, `/stamp`, `/health`).

Side finding: the `sudo grep "Failed password" /var/log/auth.log` I ran during P2 wrote a sudo log line containing "Failed password", and Logstash tagged it as `ssh-login`/`failure` too (2 documents, 11:11:42 and 11:12:28, without `source.ip`). They didn't count for the alert (no `source.ip` group) but showed up in Discover. Fixed in `20-ssh-auth.conf` (failure only if the grok found a source IP, `ec76d07`), Logstash restarted 11:20:27. The 2 old documents stay mis-tagged, so the Discover screenshot uses `… and source.ip: *`.

### P3: Incident, `/data` read-only (UC-B, UC-D Kibana + Grafana)

Repeat of the Tag 11 controlled fault with `~/tag12-p3-fault.sh` on LM2 (copy of `~/tag11-fault.sh`: stamp traffic every second as Person "Test Monitoring" EIN/AUS plus `GET /board`, `chmod 555 /data` in the container 2 min later; difference: the fix is done by hand along the runbook, the script only restores after 10 min as a safety net, then traffic continues 9 min). Original mode recorded: `755 appuser`, restored exactly.

| Time | Event | Source |
| --- | --- | --- |
| 11:22:57 | Traffic start (stamps answer 201) | `~/tag12-p3.log` |
| 11:24:57 | **Fault**: `docker exec -u 0 zeiterfassung chmod 555 /data` (`logger -t tag12-p3 "P3 FAULT START …"`) | journal, Kibana |
| 11:24:58.13 | First 500 (`POST /stamp`, `GET /board`), first 503 on `/health`; app log `sqlite3.OperationalError: attempt to write a readonly database`, `health check failed: [Errno 13] Permission denied: '/data/.health-…'` | Kibana (`22_…`, `23_…`) |
| 11:25:08 | `ZeiterfassungUnhealthy` Pending | Grafana history |
| 11:25:36 | `ZeiterfassungHighErrorRate` Pending (A=18.4 %) | Grafana history |
| ≈ 11:25:45 | Docker marks the container `unhealthy` (3 failed checks at 15 s; exact transition not captured, `docker compose ps` at 11:26:49 shows `unhealthy`) | estimate |
| 11:25:47 | Kibana rule `Zeiterfassung Serverfehler (ELK)` matches for 3 groups | Kibana |
| 11:25:50 | **FIRING Zeiterfassung Serverfehler (ELK)** × 3 in Mattermost: `/board` 40, `/stamp` 40, `/health` 6 in 5 min | Mattermost |
| 11:26:00 / 11:26:08 | `ZeiterfassungUnhealthy` Alerting (StartsAt / history) | |
| 11:26:38 | **FIRING ZeiterfassungUnhealthy** in Mattermost | Mattermost |
| 11:26:49 | Reaction, runbook `zeiterfassung-unhealthy`: `docker compose ps` → `unhealthy`; `curl /health` → 503 `Permission denied: '/data/.health-…'`; logs → `readonly database`; `stat /data` → `555 appuser`, disk 22 % used | `24_p3_runbook_ausgabe.txt` |
| 11:26:49 | **Fix**: `docker exec -u 0 zeiterfassung chmod 755 /data` (`logger -t tag12-p3 "P3 FIX …"`) | journal |
| 11:26:49.38 | Last 5xx (`/health` 503) | Kibana |
| 11:26:49 | Stamps answer 201 again | traffic log |
| 11:27:00 / 11:27:08 | `ZeiterfassungUnhealthy` Normal (EndsAt / history) | |
| 11:27:01 | Docker `health_status: healthy` | docker events |
| 11:27:09 | Check: `755 appuser`, `/health` 200, `healthy` | runbook output |
| 11:30:30 / 11:30:36 | `ZeiterfassungHighErrorRate` Alerting, **after the fix** (5-min rate still 24.7 %, `for: 5m` started 11:25:36) | Grafana history |
| 11:31:06 | **FIRING ZeiterfassungHighErrorRate** in Mattermost (value 14.12 %) | Mattermost |
| 11:31:30 / 11:31:36 | HighErrorRate Normal | |
| 11:31:38 | **RESOLVED ZeiterfassungUnhealthy** in Mattermost (behoben 11:27:00) | Mattermost |
| 11:31:47 / 11:31:50 | **RESOLVED Zeiterfassung Serverfehler (ELK)** × 3 (`/board`, `/health`, `/stamp`) | Mattermost |
| 11:35:50 | Traffic stop | `~/tag12-p3.log` |
| 11:36:06 | **RESOLVED ZeiterfassungHighErrorRate** in Mattermost (behoben 11:31:30) | Mattermost |

Symptom: Persons can't stamp (every `POST /stamp` 500), the Status board (`GET /board`) fails too, `/health` 503. 108 × 500 on `/stamp`, 108 × 500 on `/board`, 17 × 503 on `/health` between 11:24:58 and 11:26:49 (Elasticsearch aggregation). Fault duration 1 min 52 s.

Root cause: `/data` (SQLite DB and health probe file) not writable for the app user (UID 10001, `appuser`), mode 555 instead of 755. SQLite can't write (`attempt to write a readonly database`). The read path `/board` fails too, because every connection runs `PRAGMA journal_mode = WAL` and the schema script (`app/store.py`, `connect()`), which need write access to `/data`. The health probe can't create its file.

Order of the alerts: 1. Kibana 5xx (53 s after the fault), 2. Grafana `ZeiterfassungUnhealthy` (1 min 41 s), 3. Grafana `ZeiterfassungHighErrorRate` (6 min 9 s, 4 min 17 s *after* the fix). Did not fire: `ZeiterfassungDown` (`/metrics` kept answering, `up` stayed 1, as on Tag 11), `ZeiterfassungSlowStamps`, all LM2 rules. The spec expected UC-B first; Kibana was faster because its rule runs every minute on a 5-minute count without a pending period, while UC-B waits `for: 1m` plus 30 s group wait.

Detection vs Tag 11: on Tag 11 the first alarm (`ZeiterfassungHighErrorRate`) came 5 min 25 s after the fault and nothing went to a chat. Today the first alarm was in Mattermost after 53 s, the health alarm after 1 min 41 s, and the fix was done 1 min 52 s after the fault.

Evidence: `20_…`/`21_…` (Mattermost), `22_p3_kibana_discover_5xx.png`, `23_p3_kibana_discover_ursache.png` (readonly/Permission denied lines plus the `tag12-p3` markers), `25_p3_grafana_fehlerquote_5xx.png` (5xx rate peak 47.8 % at ≈ 11:27, back to 0 at ≈ 11:31:45), `26_…`/`27_…` (Grafana state history), `24_p3_runbook_ausgabe.txt`.

Messages as received:

```text
:red_circle: **FIRING** · **Zeiterfassung Serverfehler (ELK)** · Priorität warning
**Was:** mindestens 5 Antworten mit Status 5xx auf demselben Pfad in 5 Minuten, Personen können evtl. nicht stempeln
**Wo:** LM2, Umgebung dmz
**Gruppe (url.path):** /stamp · **Anzahl:** 40 in 5 Minuten (Schwelle ≥ 5)
**Zeit:** 04.12.2026 11:25:47
**Treffer:**
- 04.12.2026 11:25:38 · POST /stamp → 500
- 04.12.2026 11:25:37 · POST /stamp → 500
- 04.12.2026 11:25:36 · POST /stamp → 500
- 04.12.2026 11:25:35 · POST /stamp → 500
- 04.12.2026 11:25:34 · POST /stamp → 500
- 04.12.2026 11:25:33 · POST /stamp → 500
- 04.12.2026 11:25:32 · POST /stamp → 500
- 04.12.2026 11:25:31 · POST /stamp → 500
- 04.12.2026 11:25:30 · POST /stamp → 500
- 04.12.2026 11:25:29 · POST /stamp → 500
**Nächster Schritt:** Runbook abarbeiten. [Runbook](<URL>) · [Kibana](<URL>)
```

(Same at 11:25:50 for `/board` with `GET /board → 500`, count 40, and for `/health` with `GET /health → 503`, count 6, hits 11:24:58–11:25:29.)

```text
:red_circle: **FIRING** · **ZeiterfassungUnhealthy** · Priorität critical
**Was:** Zeiterfassung ist unhealthy (/health schlägt fehl)
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 11:26:00
**Messwert:** 0 (Schwelle probe_success = 0)
**Nächster Schritt:** Der Health-Check /health antwortet seit mindestens einer Minute nicht mit 200, Stempeln schlägt wahrscheinlich fehl. Runbook abarbeiten: /health und /data im Container prüfen.
[Runbook](<URL>) · [Dashboard](<URL>)
```

```text
:red_circle: **FIRING** · **ZeiterfassungHighErrorRate** · Priorität warning
**Was:** Zeiterfassung liefert viele Serverfehler
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 11:30:30
**Messwert:** 14.12 (Schwelle 5 %)
**Nächster Schritt:** Mehr als 5 Prozent der Anfragen enden seit mindestens fünf Minuten mit 5xx. Logs und /health prüfen.
[Runbook](<URL>) · [Dashboard](<URL>)
```

```text
:large_green_circle: **RESOLVED** · **ZeiterfassungUnhealthy** · Priorität critical
**Was:** Zeiterfassung ist unhealthy (/health schlägt fehl)
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Behoben:** 04.12.2026 11:27:00
**Messwert:** 1 (Schwelle probe_success = 0)
**Nächster Schritt:** prüfen, ob der Dienst stabil läuft, Ursache und Massnahme dokumentieren.
[Runbook](<URL>) · [Dashboard](<URL>)
```

```text
:large_green_circle: **RESOLVED** · **Zeiterfassung Serverfehler (ELK)**
**Gruppe (url.path):** /stamp · keine Häufung mehr in den letzten 5 Minuten
**Zeit:** 04.12.2026 11:31:47
[Runbook](<URL>)
```

(Same for `/board` and `/health`.)

```text
:large_green_circle: **RESOLVED** · **ZeiterfassungHighErrorRate** · Priorität warning
**Was:** Zeiterfassung liefert viele Serverfehler
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Behoben:** 04.12.2026 11:31:30
**Messwert:** 0 (Schwelle 5 %)
**Nächster Schritt:** prüfen, ob der Dienst stabil läuft, Ursache und Massnahme dokumentieren.
[Runbook](<URL>) · [Dashboard](<URL>)
```

Improvement ideas for the Incident Report's "Verbesserung" (not implemented): `ZeiterfassungHighErrorRate` fires after the fix with the 5-minute window plus `for: 5m`, so either a short-window rule (`[1m]`, `for: 1m`) or drop it in favour of UC-B and the Kibana rule; the Kibana 5xx rule sends one message per path (3 at once), group on `service.name` instead or use a summary action; `/data` permissions could be checked at container start; on Kubernetes a liveness/readiness probe on `/health` would take the pod out of rotation.

### P4: CPU (UC-E)

| Time | Event | Source |
| --- | --- | --- |
| 11:38:12 | Fault: `timeout 360 yes >/dev/null` on LM2 (`logger -t tag12-p4 …`) | journal |
| 11:38:52 | `LM2HighCpuUsage` Pending (A=85.4 %) | Grafana history |
| 11:39:50 / 11:40:03 | Alerting (A=100 %) | |
| 11:40:23 | **FIRING LM2HighCpuUsage** in Mattermost | Mattermost |
| 11:40:40 | Runbook `lm2-high-cpu`: load 24.83 / 10.17 / 4.10, `ps` → `yes` at the top, `docker stats` → Elasticsearch 51 %, no apt/dpkg, `/health` 200 in 0.011 s | `53_p4_runbook_ausgabe.txt` |
| 11:40:45 | Fix: `pkill -x yes` | journal |
| 11:41:10 | Normal (A=64.3 %) | Grafana history |
| 11:45:23 | **RESOLVED LM2HighCpuUsage** in Mattermost (behoben 11:41:10) | Mattermost |
| 11:45:32 | Load 0.27 (1 min) | `uptime` |

```text
:red_circle: **FIRING** · **LM2HighCpuUsage** · Priorität warning
**Was:** CPU-Auslastung auf LM2 ist hoch
**Wo:** lm2 auf LM2, Umgebung dmz
**Seit:** 04.12.2026 11:39:50
**Messwert:** 100 (Schwelle 85 %)
**Nächster Schritt:** Die CPU-Auslastung der LM2 liegt seit mindestens einer Minute über 85 Prozent. Verursacher mit top und docker stats finden.
[Runbook](<URL>) · [Dashboard](<URL>)
```

```text
:large_green_circle: **RESOLVED** · **LM2HighCpuUsage** · Priorität warning
**Was:** CPU-Auslastung auf LM2 ist hoch
**Wo:** lm2 auf LM2, Umgebung dmz
**Behoben:** 04.12.2026 11:41:10
**Messwert:** 12.09 (Schwelle 85 %)
**Nächster Schritt:** prüfen, ob der Dienst stabil läuft, Ursache und Massnahme dokumentieren.
[Runbook](<URL>) · [Dashboard](<URL>)
```

The dashboard panel "CPU-Verlauf" uses a 5-minute rate and only peaks at 59.7 % (`51_…`), the rule uses the 1-minute rate and saw 100 %. The rule history also shows two short Pendings without Firing: 10:54:10 (Kibana recreate) and 11:21:20 (Logstash restart), so the 1-minute window is close to firing on our own restarts.

## Use Cases proven

| UC | Rule | Proven in | Firing → Resolved in Mattermost |
| --- | --- | --- | --- |
| UC-A SSH-Fehlversuche | Kibana `LM2 SSH-Fehlversuche` | P2 | 11:12:24 → 11:17:24 |
| UC-B Zeiterfassung unhealthy | Grafana `ZeiterfassungUnhealthy` | P3 (and P1) | 11:26:38 → 11:31:38 (P1: 10:59:28 → 11:04:28) |
| UC-C Zeiterfassung down | Grafana `ZeiterfassungDown` | P1 | 10:59:25 → 11:04:25 |
| UC-D Serverfehler | Kibana `Zeiterfassung Serverfehler (ELK)` + Grafana `ZeiterfassungHighErrorRate` | P3 | Kibana 11:25:50 → 11:31:50, Grafana 11:31:06 → 11:36:06 |
| UC-E CPU hoch | Grafana `LM2HighCpuUsage` | P4 | 11:40:23 → 11:45:23 |

All 21 posts of the channel, URL-free, in `nachweise/60_mattermost_alerts_alle_posts.txt`.

## Secrets (D6)

| Secret | Where on LM2 | Mode | Who can read it |
| --- | --- | --- | --- |
| `POSTGRES_PASSWORD` (32 chars, random) | `~/SAII_Zeiterfassung/mattermost/.env`, Mattermost/Postgres container env | 600 | `vmadmin`, root, members of the `docker` group (`docker inspect`) |
| `MM_ADMIN_PASSWORD` (28 chars, random) | `mattermost/.env` | 600 | same |
| `MATTERMOST_WEBHOOK_URL` | `~/SAII_Zeiterfassung/.env`, Grafana container env + contact point, Kibana connector `saii-mattermost` (config, not encrypted) | 600 | same, plus Grafana admins and anyone who reaches Kibana (no login) |
| `KIBANA_ENCRYPTION_KEY` (64 hex) | `logging/.env`, Kibana container env | 600 | same |

One copy of all four on Yanick's laptop: `~/.config/saii/mattermost.env` (dir 700, file 600). The Grafana admin password `saii-demo` is the course demo value in `docker-compose.yml` (not new). Checks done: `git grep` for `hooks/` + 26-char id and the real passwords and key finds nothing in the app repo (also through `git log -p --all`) or the Module repo; every PNG in `nachweise/` was looked at, the webhook URL is replaced by «Webhook-URL verborgen (Secret)» in the Grafana contact point list, the Kibana connector flyout and the Mattermost webhook list (the screenshot script refuses to save a page that still contains `/hooks/`). Text evidence has `<REDACTED>`.

Rotation of the webhook is in `zeiterfassung/README.md` (delete `saii-alerts`, rerun `setup-mattermost.sh`, `docker compose up -d --no-deps grafana`, `make elk-alerting`).

## Evidence files (`modules/saii/abgaben/tag12_2026-11-27/nachweise/`)

| File | Shows |
| --- | --- |
| `01_mattermost_login.png` | Mattermost login page with user `saii-admin` filled in (password empty) |
| `02_docker_compose_ps_und_env_rechte.txt` | ps of the app/monitoring and ELK stacks, Grafana env (webhook redacted), `ls -l` of the three `.env` files (600) |
| `02_mattermost_compose_config_redacted.txt` | `docker compose -f mattermost/compose.yaml config`, passwords `<REDACTED>` |
| `02_mattermost_restart_test.txt` | users/team/channels before, `down` + `up -d`, `ps`, same users/team/channels/webhook after |
| `03_mattermost_alerts_webhooktest_p1_firing.png` | channel `alerts`: webhook test (10:53), Kibana connector test (10:56), P1 Firing (10:59) |
| `03_webhook_test_http_status.txt` | the curl command (URL as variable), `HTTP 200`, body `ok` |
| `04_mattermost_systemkonsole_integrationen.png` | System Console → Integration Management: incoming webhooks on (set by env var) |
| `05_mattermost_incoming_webhook_maskiert.png` | Integrations → Incoming Webhooks: `saii-alerts`, "Grafana und Kibana", URL masked |
| `10_p1_mattermost_firing_resolved.png` | P1: Firing + Resolved of Down and Unhealthy |
| `10_p1_runbook_ausgabe.txt` | P1 runbook commands and output, fix, check |
| `11_p1_grafana_zeiterfassungdown_history.png` | ZeiterfassungDown state history: Pending 10:57:55, Alerting 10:58:55, Normal 10:59:55 |
| `12_p2_kibana_discover_ssh_fehlversuche.png` | Discover `event.action: "ssh-login" and event.outcome: "failure" and source.ip: *`, 11:05–11:20, 4 hits |
| `13_p2_kibana_rule_ssh_active.png` | rule `LM2 SSH-Fehlversuche` with 1 active alert (started 11:12:21) |
| `14_p2_mattermost_ssh_firing_recovered.png` | P2 Firing (hits with host, Person, source IP, time) and Recovered |
| `14_p2_runbook_ausgabe.txt` | P2 runbook checks (success vs failure per source IP, auth.log, who, decision) |
| `15_p2_kibana_rule_ssh_verlauf.png` | rule history/execution tab |
| `20_p3_mattermost_kibana_5xx_firing.png` | P3: the three Kibana 5xx Firing messages |
| `21_p3_mattermost_grafana_firing_resolved.png` | P3: Unhealthy Firing, HighErrorRate Firing, all Resolved |
| `22_p3_kibana_discover_5xx.png` | Discover `service.name: "zeiterfassung" and http.response.status_code >= 500`, 233 hits, method/path/status columns |
| `23_p3_kibana_discover_ursache.png` | Discover for `readonly database` / `Permission denied` plus the `tag12-p3` markers (REACTION, FIX) |
| `24_p3_runbook_ausgabe.txt` | P3 runbook output (unhealthy, 503 with cause, log lines, 555, fix, check) |
| `25_p3_grafana_fehlerquote_5xx.png` | dashboard panel "Zeiterfassung Fehlerquote 5xx" 11:20–11:40 |
| `26_p3_grafana_zeiterfassungunhealthy_history.png` | Unhealthy state history (P1 and P3) |
| `27_p3_grafana_higherrorrate_history.png` | HighErrorRate history: Pending 11:25:36, Alerting 11:30:36, Normal 11:31:36 |
| `30_kibana_regeln.png` | Stack Management → Rules: both rules, enabled, last run successful |
| `31_kibana_connector_saii_mattermost_maskiert.png` | connector flyout: Webhook, POST, URL masked, no auth, header |
| `31_kibana_connector_test_und_regeln.txt` | connector `_execute` test status `ok`, rule list with threshold and group field |
| `32_kibana_connector_regeln_lizenz.txt` | full connector and rule definitions (secret-free, URL redacted), licence trial with expiry |
| `33_kibana_regel_serverfehler.png` | rule `Zeiterfassung Serverfehler (ELK)` definition (3 alerts total) |
| `34_kibana_trial_lizenz.png` | Licence management: trial active until 3 Jan 2027 10:55 CET |
| `40_grafana_alert_rules_saii.png` | alert rule list, folder SAII, 8 provisioned rules |
| `41_grafana_contact_point_policy_export.txt` | Grafana export of contact points and the policy tree (URL redacted) |
| `42_grafana_contact_points_maskiert.png` | contact point list, `Mattermost alerts` webhook (URL masked), used by 2 policies, provisioned |
| `43_grafana_notification_policies.png` | policy tree: default + child `environment=dmz`, `team=saii` |
| `44_grafana_regel_zeiterfassungunhealthy.png` | ZeiterfassungUnhealthy query and condition, labels |
| `50_p4_mattermost_cpu_firing_resolved.png` | P4 Firing + Resolved (top part shows the end of P3) |
| `51_p4_grafana_cpu_verlauf.png` | dashboard panel "CPU-Verlauf" 11:35–11:46 |
| `52_p4_grafana_lm2highcpuusage_history.png` | LM2HighCpuUsage history: P4 plus the two Pendings from the restarts |
| `53_p4_runbook_ausgabe.txt` | P4 runbook output (load, ps, docker stats, fix, check) |
| `60_mattermost_alerts_alle_posts.txt` | all 21 posts of `alerts` on 04.12. with times, URL-free |

Screenshot script: [`screenshots.py`](screenshots.py) (Playwright container, `timezone_id="Europe/Zurich"`, Mattermost login from env vars, webhook masking). Run like Tag 11 with `--network host` and `-e MM_USER -e MM_PASS`.

## Deviations from the spec

1. **P2 from the laptop, not from a KL1 shell.** `ssh vmadmin@li261-vmkl1` asked for a Tailscale SSH browser check that only Yanick can do. The laptop's traffic reaches LM2 through the subnet router on KL1, so the source IP is the same 192.168.110.70.
2. **Kibana connector URL is config, not a secret.** Kibana 9.5.7's `.webhook` connector only encrypts user/password; the URL is in `config.url` and readable via the Kibana API/UI (no login on our Kibana). Masked in the screenshot, documented in the README secrets table. Grafana's webhook `url` isn't a secure field either.
3. **UC-B was not first in P3**, the Kibana 5xx rule was (53 s vs 1 min 41 s). Grafana's UC-D fired only after the fix.
4. **P3 fault lasted 1 min 52 s, not ≈ 7 min**: fixed along the runbook as soon as UC-B fired, which is the realistic reaction. All expected alerts still fired.
5. **CPU rule window 1 min** instead of 5 min in the `rate()` too, otherwise P4 (≈ 3 min) could never fire.
6. Mattermost `12.1.1` and Postgres `17.12-alpine` instead of the draft's `12.1.0` / `17-alpine` (pinned patch tags).
7. P1 resolved messages show the misleading "Seit = behoben" (template fixed during the session), P2 Firing shows an empty "Gruppe" (fixed after P2, proven in P3).
8. `make` installed on LM2 with apt.
9. The Prometheus-side copy of the Tag 10 rules (`monitoring/prometheus/alerts.yml`, `team: platform`, CPU still 5 min) was left as is, it notifies nobody (no Alertmanager).

## Open issues

- Trial licence ends 03.01.2027 10:55 CET, before the acceptance on 09.01.2027: the Grafana fallback on an Elasticsearch data source for UC-A and the ELK half of UC-D is still to do (D2).
- `ZeiterfassungHighErrorRate` fires late and after the fix (5-min window + `for: 5m`). Decide: shorter window or rely on UC-B and Kibana.
- `LM2HighCpuUsage` at 1 min went Pending on our own Kibana recreate and Logstash restart. A real restart during the demo could fire it. Consider `for: 2m` or accept as true positive.
- The Kibana 5xx rule sends one message per path (3 at once in P3). Maybe group by `service.name`.
- Dashboard CPU panel (5-min rate) and the rule (1-min rate) disagree.
- Old Elasticsearch documents from 11:11:42 and 11:12:28 (sudo lines) stay tagged as ssh failures.
- Runbook and dashboard links in the messages point to GitHub and `192.168.120.60:3000`, reachable only from the tailnet / lan0.
- KL1's Tailscale SSH needs a browser re-auth before the next session that uses KL1.
- Webhook URL readable by Grafana admins and anyone reaching Kibana; fine for the course, list it in the hardening notes.

## For Yanick

- Mattermost login for the video: `http://192.168.120.60:8065`, user `saii-admin`, password in `~/.config/saii/mattermost.env`. The admin's UI language is German with 24 h time.
- Mattermost doesn't send emails (no SMTP), the banner about it can be dismissed.
- Hand in the Abgaben via Teams, record the video.
