# Tag 12 · 27.11.2026 · Mattermost, Grafana- und ELK-Alarmierung, Incident Report

Source: `docs/General/TAG12 - 27.11.2026/SAII_Tag12_final.pdf` (29 slides; the same file arrived again on 04.12. as `~/Downloads/OneDrive_2026-12-04.zip`, checksum identical).

## Ziel

Close the alerting path: Prometheus detects, Grafana evaluates the rule, a Contact Point sends a webhook, Mattermost shows the alarm in the channel `alerts`. Run Mattermost with persistent data on LM2, create a protected Incoming Webhook, send Grafana Firing and Resolved to Mattermost, connect ELK alerting via a Kibana rule and webhook connector, and work an incident along a runbook into an Incident Report. Theory blocks: Mattermost's role (team channel for operations alarms, webhook target, chronology for the Incident Report; not a monitoring system, no place for secrets), alert routing (Pending → Firing, labels, Notification Policy, Contact Point), a good alarm message, Incident Report structure.

## Aufträge

1. **Your turn: Mattermost installieren und Grafana anbinden** (45 min): "PROJEKTAUFTRAG -> Abgabe in neuem Ordner Tag12".
   - install Mattermost on LM2 (Docker, PostgreSQL, volume, port 8065, compose files from the official `mattermost/docker` repo, `.env` copied from `env.example`)
   - create Admin, team `SAII` and channel `alerts`, restart the containers and check that they survive
   - create an Incoming Webhook and document it protected (URL is a secret: never in a screenshot, repo or runbook)
   - set up a Grafana Contact Point and Notification Policy
   - prove Service down → Firing → Recovery → Resolved
2. **Your turn: ELK an Mattermost anbinden** (30 min): "PROJEKTAUFTRAG -> Abgabe in neuem Ordner Tag12".
   - research the docs on Kibana rules and the webhook connector
   - alert rule for at least three failed SSH logins in five minutes
   - Mattermost message with host, user, source IP, time and runbook link
   - trigger the failed attempts in a controlled way
   - document alarm and recovery or completion
3. **Your turn: auf das nächste Mal, eure 5 Use Cases in Mattermost alarmieren**: "PROJEKTAUFTRAG -> Abgabe in neuem Ordner Tag12".
   - map last time's five Use Cases so that all five alert
   - Incident Report with timeline and evidence
   - improved runbook and securely documented webhooks

Reference from the slides:

```text
Prometheus → Grafana rule (threshold, range, pending) → Contact Point (webhook URL) → Mattermost channel "alerts"
"Die Policy entscheidet, welcher Weg verwendet wird. Der Contact Point enthält, wie und wohin zugestellt wird."

Notification Policy (Kurswert)
  label matcher     environment = dmz      optional: team = saii
  contact point     Mattermost alerts
  group by          alertname, service, instance
  group wait 30 s · group interval 5 min · repeat interval 4 h · send resolved: yes
  default policy stays as safety net with a controlled default receiver

Mattermost install check: docker compose config · docker compose ps · login · channel visible · restart keeps data
Webhook check: HTTP 200, message in the right channel, timestamp right

Good alarm message: status + alertname (what), system + environment (where), start + duration (since when),
value + threshold (how bad), priority, next step, dashboard + runbook link. No tokens, passwords, personal data.

Incident Report: Symptom · Zeitlinie (Detection, Firing, Reaktion, Recovery, Resolved) ·
Belege (Dashboard, Logsuche, Containerstatus, Mattermost) · Root Cause · Runbook (Prüfschritte,
sichere Massnahme, Erfolgskriterium) · Verbesserung
```

The demo (slide 20) uses the Grafana integration type **Slack** with the Mattermost webhook URL, the text says "Integration Webhook". The demo alert "LM2 CPU hoch SAII" carries the labels `environment=dmz`, `service=lm2`, `severity=warning`, summary "Die CPU-Auslastung der LM2 liegt seit mindestens einer Minute über 85 Prozent". The demo for Grafana is: stop the Zeiterfassung container, Firing in Mattermost, run the runbook, start the container, Resolved.

The lecturer's network plan (slide 8) puts Mattermost on LM2 next to Prometheus, Grafana, Logstash, Elasticsearch and Kibana, and KL2 receives the Mattermost alarms.

## Abgaben

All go into a new folder "Tag12" in the team's Teams project folder.

| Abgabe | Format | File name | Who | Channel | Deadline |
| --- | --- | --- | --- | --- | --- |
| Mattermost + Grafana: screenshots, Compose config without secrets, short function test | not specified; PDF assumed | `f_you_goethe_26a_SAII_Nachweis_Mattermost_Grafana.pdf` (assumed) | group | Teams, folder Tag12 | not stated, assumed end of lesson |
| ELK → Mattermost: rule, connector proof without secret, Mattermost alarm, search proof | not specified; PDF assumed | `f_you_goethe_26a_SAII_Nachweis_ELK_Mattermost.pdf` (assumed) | group | Teams, folder Tag12 | not stated, assumed end of lesson |
| VideoProof that the 5 Use Cases alert | video, max 1 min | not stated | **each person** | Teams, folder Tag12 | "auf das nächste Mal", assumed 04.12.2026 |
| Incident Report with timeline and evidence | not specified; PDF assumed | `f_you_goethe_26a_SAII_Incident_Report.pdf` (assumed) | group | Teams, folder Tag12 | "auf das nächste Mal", assumed 04.12.2026 |
| Use Cases v2 (the five, now alerting) | not stated as an Abgabe; PDF assumed | `f_you_goethe_26a_SAII_UseCases_v2.pdf` (assumed) | group | Teams, folder Tag12 | with the Incident Report (assumed) |

## Status

- [x] Mattermost on LM2 (Compose, PostgreSQL, volumes, port 8065), Admin, team `SAII`, channel `alerts`, restart survives (audit 04.12.: Mattermost Grafana Nachweis PDF, `nachweise/01_*`, `02_*restart_test.txt`)
- [x] Incoming Webhook created, URL kept as a secret, test message with HTTP 200 (audit 04.12.: `nachweise/03_webhook_test_http_status.txt`, `05_*_maskiert.png`, no `/hooks/<token>` in any Abgabe)
- [x] Grafana Contact Point + Notification Policy (`environment=dmz`, `team=saii`), default policy kept (audit 04.12.: `nachweise/41_*_export.txt`, `42_*`, `43_*`)
- [x] Service down → Firing → Recovery → Resolved in Mattermost (audit 04.12.: P1, `nachweise/10_*`, `11_*`)
- [x] Kibana rule ≥ 3 failed SSH logins in 5 min with webhook connector, message with host, user, source IP, time, runbook link (audit 04.12.: ELK Nachweis PDF, "Anzahl > 2 in 5 Minuten", `nachweise/13_*`, `31_*`)
- [x] Failed SSH logins triggered, alarm and recovery documented (audit 04.12.: P2, four logins as `saii-angreifer`, `nachweise/12_*`, `14_*`, `15_*`)
- [x] All five Use Cases alert in Mattermost (audit 04.12.: UC-A to UC-E with Firing/Resolved times in the Use Cases v2 PDF, `nachweise/60_mattermost_alerts_alle_posts.txt`)
- [x] Incident Report with timeline and evidence, improved runbook (`zeiterfassung-errors.md`, app `172b231`), webhooks documented without secrets (audit 04.12.: Incident Report PDF has Symptom, Zeitlinie, Belege, Root Cause, Runbook, Verbesserung; commit `172b231` changes `monitoring/runbooks/zeiterfassung-errors.md`)
- [x] Use Cases v2 (five alerting Use Cases with their proof runs)
- [x] Video script for the VideoProof: [`work/video-drehbuch.md`](work/video-drehbuch.md)
- [x] Use Cases v2 handed in via Teams (checked 04.12. against the Teams download, files identical)
- [x] Nachweis Mattermost + Grafana handed in via Teams (checked 04.12. against the Teams download, files identical)
- [x] Nachweis ELK → Mattermost handed in via Teams (checked 04.12. against the Teams download, files identical)
- [x] Incident Report handed in via Teams (checked 04.12. against the Teams download, files identical)
- [ ] VideoProof (max 1 min per person) recorded and handed in via Teams: open, the 04.12. Teams download has no video file. Due "auf das nächste Mal" (04.12.). Script ready in [`work/video-drehbuch.md`](work/video-drehbuch.md)

## Ergebnisse

[`abgaben/tag12_2026-11-27/`](../../abgaben/tag12_2026-11-27/)

- `f_you_goethe_26a_SAII_Nachweis_Mattermost_Grafana.pdf`: Auftrag 1, install, webhook, contact point, policy, P1 down → Firing → Resolved
- `f_you_goethe_26a_SAII_Nachweis_ELK_Mattermost.pdf`: Auftrag 2, research incl. licence, SSH rule, connector without secret, P2 alarm and recovery, search proof
- `f_you_goethe_26a_SAII_UseCases_v2.pdf`: the five alerting Use Cases with proof runs
- `f_you_goethe_26a_SAII_Incident_Report.pdf`: P3 (`/data` read-only) in the slides' structure, webhook handling
- `nachweise/`: 40 screenshots and redacted text evidence (Mattermost install and restart, webhook test, Grafana contact point and policy export, Kibana rules and connector, P1–P4 runs, all 21 `alerts` posts), listed in [`work/handoff.md`](work/handoff.md)

Handed in: all 4 PDFs and all 40 `nachweise/` files are in the Teams folder Tag12 (byte-identical with the Teams download, checked 04.12.). Not handed in: VideoProof (no video in Teams).

## Working files

Drafts go to [`work/`](work/). Spec for this Tag: [`spec.md`](spec.md).

## Erkenntnisse

- 27.11. followed the A&C plan again ("Incident Response & Mattermost"), not the SAII plan ("Rückblick Härtung, Härtung implementieren"): see [LEARNINGS](../LEARNINGS.md).
- The Kibana webhook connector needs a Gold licence or a trial; our ELK runs the basic licence. A trial started now ends before the acceptance on 09.01.2027: see [LEARNINGS](../LEARNINGS.md).
- Use Cases 1–3 from Tag 11 need a login the app doesn't have, and UC1/UC2 are app functions, not alarms. Decided 04.12.: replace them by alerting Use Cases (see [`spec.md`](spec.md)).
- The slide text says Grafana integration "Webhook", the demo screenshot uses "Slack" with the Mattermost URL. Both work, Mattermost accepts Slack-compatible payloads.
- 04.12.: Mattermost, Grafana and Kibana alerting run on LM2, all five alerting Use Cases fired and resolved in `alerts` (P1–P4). Details, times and alert texts: [`work/handoff.md`](work/handoff.md).
- In the incident run the Kibana 5xx rule alerted after 53 s, the new `/health` alert after 1 min 41 s, and `ZeiterfassungHighErrorRate` only 4 min after the fix: see [LEARNINGS](../LEARNINGS.md).
- Kibana 9.5's webhook connector keeps the URL in plain config, not as a secret, and Grafana's webhook URL isn't a secure field either: see [LEARNINGS](../LEARNINGS.md).
