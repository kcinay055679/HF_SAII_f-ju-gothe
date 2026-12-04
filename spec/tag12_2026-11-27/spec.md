# Spec Tag 12 · Mattermost-Alarmierung für fünf Use Cases

Day README: [README.md](README.md). Decided with Yanick on 04.12.2026 (grilling Q1–Q7).

## Goal

Every alarm of the Zeiterfassung's operation lands in the Mattermost channel `alerts` on LM2, with Firing and Resolved, from two sources: Grafana (metrics) and Kibana (logs). Five alerting Use Cases are each proven end to end, one real incident is written up as an Incident Report, and no secret ends up in Git, a screenshot, a runbook or an Abgabe.

## Decisions

| # | Decision |
| --- | --- |
| D1 | The five alerting Use Cases are UC-A to UC-E below. The Tag 11 Use Cases 1–3 (stamp, Admin check, app login) wait for the login and are not alerted now. |
| D2 | ELK → Mattermost uses a Kibana rule with the webhook connector on a 30-day trial licence started on 04.12. Logged as a risk (ends ≈ 03.01.2027, before the acceptance). A Grafana fallback on an Elasticsearch data source follows before the acceptance, not in this Tag. |
| D3 | The uncommitted drafts from 27.11. in `zeiterfassung/` (`mattermost/`, `monitoring/grafana/provisioning/alerting/`, `logging/setup-kibana-alerting.sh`, compose diffs) are reviewed and finished, not rewritten. |
| D4 | Incident for the report: repeat the Tag 11 controlled error (`/data` read-only in the app container), detected by the new health alert UC-B. |
| D5 | Abgaben: Nachweis Mattermost + Grafana, Nachweis ELK → Mattermost, Use Cases v2, Incident Report, plus a video script for Yanick. Each written by its own sub-agent. |
| D6 | Secrets live only in gitignored `.env` files (mode 600) on LM2 and one copy at `~/.config/saii/mattermost.env` on the laptop. A "Secrets" section documents where each one is and who can read it, never the value. |

## The five alerting Use Cases

| UC | Name | Source | Condition | Window / for | Group by | Runbook |
| --- | --- | --- | --- | --- | --- | --- |
| UC-A | SSH-Fehlversuche auf LM2 | Kibana rule `.es-query` on `logs-lm2-system-*` | `event.action:ssh-login AND event.outcome:failure`, count ≥ 3 | 5 min, check every 1 min | `source.ip` | `lm2-ssh-failed-logins.md` (new) |
| UC-B | Zeiterfassung unhealthy | Grafana rule on Prometheus, blackbox probe of `/health` | `probe_success{job="zeiterfassung-health"} == 0` | for 1 min | instance | `zeiterfassung-unhealthy.md` (new) |
| UC-C | Zeiterfassung down | Grafana rule `ZeiterfassungDown` | `up{job="zeiterfassung"} == 0` | for 1 min | instance | `zeiterfassung-down.md` (improved) |
| UC-D | Serverfehler beim Stempeln | Grafana `ZeiterfassungHighErrorRate` (> 5 % 5xx) and Kibana rule on `logs-zeiterfassung-*` (≥ 5 responses ≥ 500) | as stated | 5 min | `url.path` (Kibana) | `zeiterfassung-errors.md` |
| UC-E | LM2 CPU hoch | Grafana `LM2HighCpuUsage` | CPU > 85 % | for 1 min (slides' demo value, was 5 min) | instance | `lm2-high-cpu.md` |

The other Grafana rules from Tag 10 (`LM2NodeDown`, memory, filesystem, slow stamps) stay and route the same way. The Kibana app-login rule in the draft is dropped (no login yet).

## Implementation

All on LM2 (`vmadmin@192.168.120.60` over Tailscale, clone `~/SAII_Zeiterfassung`), code first committed in `zeiterfassung/` on the laptop, pushed, then `git pull` on LM2. Never edit files on LM2 directly.

1. **Mattermost** (`zeiterfassung/mattermost/`): compose project `saii-mattermost`, PostgreSQL + Team Edition, pinned image tags that exist (check Docker Hub), port 8065, named volumes. `make mattermost-up` copies nothing secret into Git: it requires `mattermost/.env` (from `env.example`), starts the stack and runs `setup-mattermost.sh` (Admin, team `saii` display name `SAII`, channel `alerts`, Incoming Webhook `saii-alerts`, URL to `~/SAII_Zeiterfassung/.env`). Check: `docker compose config`, `docker compose ps`, login, restart keeps Admin/team/channel. Watch the 1 vCPU: pull images first, no other restarts at the same time.
2. **Webhook test**: one `curl` POST with a test message, HTTP 200, message in `alerts`. The URL never in the output that goes into evidence.
3. **Grafana alerting as code** (`monitoring/grafana/provisioning/alerting/`): contact point `Mattermost alerts` (webhook with the German message template: status, alertname, priority, what, where, since, value + threshold, next step, runbook + dashboard link), default policy kept as safety net, child policy `environment=dmz` + `team=saii`, group by `alertname, service, instance`, 30 s / 5 min / 4 h, resolved on. Rules for UC-B, UC-C, UC-D, UC-E plus the other Tag 10 rules, all with labels `team=saii`, `environment=dmz`, `service`, `severity`, `host`. Grafana gets `MATTERMOST_WEBHOOK_URL` from `.env`, `TZ=Europe/Zurich`, `GF_SERVER_ROOT_URL`.
4. **Blackbox exporter** for UC-B: `prom/blackbox-exporter` in `docker-compose.yml`, module `http_2xx`, Prometheus job `zeiterfassung-health` probing `http://zeiterfassung:8080/health`.
5. **Kibana → Mattermost** (`logging/setup-kibana-alerting.sh`, run by a `make elk-alerting` target): `KIBANA_ENCRYPTION_KEY` in `logging/.env` (created by `make elk-up` if missing), trial licence, connector `saii-mattermost` (`.webhook`, URL as connector secret), rules UC-A and the ELK half of UC-D, message with host, user, source IP, time, count, runbook link, Kibana link, and a Recovered action.
6. **Runbooks** (`monitoring/runbooks/`, German): new `lm2-ssh-failed-logins.md` and `zeiterfassung-unhealthy.md`. `zeiterfassung-down.md` improved by what the incident teaches. Each with Prüfschritte, sichere Massnahme, Erfolgskriterium. No webhook URL in any runbook.
7. **Secrets section** in `zeiterfassung/README.md` (or `mattermost/README.md`): which secrets exist (Postgres password, Mattermost Admin password, webhook URL, Kibana encryption key), where they live, file mode, who can read them, how to rotate the webhook.

## Proof runs (on LM2, timestamps in Europe/Zurich)

| Run | How | Expected |
| --- | --- | --- |
| P1 Grafana | `docker stop zeiterfassung`, wait, runbook, `docker start zeiterfassung` | UC-C Firing ≈ 1–2 min after stop, Resolved after start |
| P2 SSH | from KL1 (`ssh vmadmin@li261-vmkl1`), 3–4 SSH logins to LM2 with a wrong password as a non-existent or real user | UC-A Firing within ≈ 1–2 min with host, user, source IP 192.168.110.70, time; Recovered ≥ 5 min later |
| P3 Incident (D4) | `/data` read-only for ≈ 7 min with steady stamp traffic, as on Tag 11 | UC-B Firing first, UC-D (Grafana and Kibana) later, all Resolved after the fix |
| P4 CPU | CPU load on LM2 (e.g. `stress-ng` or `yes`) for ≈ 3 min | UC-E Firing, Resolved after stop |

Every run records start/stop times, alert times from Mattermost, and screenshots: Mattermost channel, Grafana alert rules / contact point / policy, Kibana rule + connector (secret masked), Kibana Discover search. Screenshots are taken with the Playwright container from the laptop (`timezone_id="Europe/Zurich"`, see LEARNINGS 2026-11-13), webhook URLs masked or never shown.

All facts the Abgabe agents need go into [`work/handoff.md`](work/handoff.md): what was deployed (versions, commit), times of every run, alert texts as received, screenshot paths, what failed and how it was fixed.

## Abgaben

German, team name and `Team f_you_goethe · 26a · SAII · Tag 12` in the header, built with Typst like Tag 11 (`work/*.typ`), PDFs to `abgaben/tag12_2026-11-27/`, screenshots to `abgaben/tag12_2026-11-27/nachweise/`.

| File | Content |
| --- | --- |
| `f_you_goethe_26a_SAII_Nachweis_Mattermost_Grafana.pdf` | Install steps and checks (compose config, ps, restart), Compose config without secrets, webhook created + test (URL masked), contact point, policy, rules, P1 down → Firing → Recovery → Resolved with times and screenshots |
| `f_you_goethe_26a_SAII_Nachweis_ELK_Mattermost.pdf` | Docs researched (Kibana rules, webhook connector, licence finding), rule definition, connector proof without secret, P2 alarm and recovery, Kibana search proof |
| `f_you_goethe_26a_SAII_UseCases_v2.pdf` | The five alerting Use Cases in the Tag 11 table format, each with its proof run, plus why UC1–UC3 from Tag 11 wait for the login |
| `f_you_goethe_26a_SAII_Incident_Report.pdf` | P3 in the slides' structure: Symptom, Zeitlinie (Detection, Firing, Reaktion, Recovery, Resolved), Belege, Root Cause, Runbook, Verbesserung |
| `spec/tag12_2026-11-27/work/video-drehbuch.md` | Script for Yanick's ≤ 1 min VideoProof showing the five Use Cases alert (not an Abgabe itself) |

## Verification

- `docker compose config` passes for all three compose projects, `make test` passes.
- `git grep` for `hooks/` with a 26-char id and for the real passwords finds nothing in either repo; no PDF or PNG in `abgaben/tag12_…` shows a webhook id (check with `pdftotext` and by looking at the screenshots).
- Each of P1–P4 has Firing and Resolved/Recovered messages in Mattermost with times.
- Mattermost restart keeps Admin, team and channel.
- LM2 stays usable: load back below 1.5 after the runs, the app answers `/health` 200.

## Out of scope

Login and Admin area, Alertmanager, Kubernetes, the Grafana fallback for ELK rules (before acceptance), handing in via Teams (Yanick), recording the video (Yanick).
