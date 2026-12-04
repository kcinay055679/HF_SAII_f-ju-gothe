# Learnings

Things we noticed along the way. Newest first. Each entry names the Tag it came up on and what it affects.

## 2026-12-04 · Tag 13 · Test 2 date unclear

The SAII Modulplan puts Test 2 on 04.12., the A&C plan on 11.12. The Tag 13 slides only describe Test 2 (format, scope, Spicker) and give a "Testvorbereitung" Auftrag, but the Gruppenarbeit sheet says the exam is running in the classroom while the group works outside. So part of the class writes it on 04.12. Affects the Spicker and Lernliste timing. Recommendation: Yanick confirms with the lecturer whether he has written Test 2 already or writes it on 11.12.

## 2026-12-04 · Tag 12 · The error-rate alert fires after the fix

In the Tag 12 incident run (`/data` read-only for 1 min 52 s, fixed along the runbook) the Kibana 5xx rule alerted in Mattermost after 53 s and the new blackbox alert on `/health` after 1 min 41 s, but `ZeiterfassungHighErrorRate` (5-minute rate plus `for: 5m`) only fired 4 min after the fix and resolved 9 min after it. An on-call person would get a fresh Firing for a problem that's already gone. It affects the Incident Report and the acceptance demo. Recommendation: shorten that rule's window or drop it in favour of the `/health` alert and the Kibana rule.

## 2026-12-04 · Tag 12 · Alerting traps in Grafana 12.0 and Kibana 9.5

Kibana 9.5's `.webhook` connector takes the URL in `config.url`, the encrypted `secrets` only hold user/password, so the Mattermost webhook URL is readable through Kibana (no login on ours). Grafana's webhook `url` isn't a secure field either. In `.es-query` rule messages `{{context.group}}` is empty, `{{alert.id}}` carries the group value. Grafana resets an alert's `StartsAt` when it resolves, so a resolved message can't show since-when. And our ssh grok tagged a `sudo grep "Failed password"` log line as a failed ssh login, fixed by requiring a source IP. All fixed or documented in `zeiterfassung/`. Affects the ELK Nachweis and the secrets section.

## 2026-12-04 · Tag 12 · The Kibana webhook connector needs a paid licence

ELK on LM2 runs the basic licence. Kibana's webhook connector, which the Tag 12 slides use to send ELK alerts to Mattermost, needs Gold or the 30-day trial. A trial started on 04.12. ends around 03.01.2027, before the live acceptance on 09.01.2027, and can't be restarted on the same cluster. It affects the ELK Use Case alerts and the acceptance demo. Decided 04.12.: use the trial for Tag 12 as the slides show, and before the acceptance add the same checks as Grafana rules on an Elasticsearch data source (works on basic). Tell the lecturer, the demo setup will hit the same limit.

## 2026-12-04 · Tag 12 · Three of our five Use Cases can't alert

Tag 12 wants all five Tag 11 Use Cases to alert in Mattermost. UC1 (Arbeitsbeginn stempeln) and UC2 (Arbeitszeiten prüfen) are app functions, and UC3 (5× failed app login) needs a login, which app v1.5 doesn't have (ADR-0004). Decided 04.12.: Use Cases v2 with five alerting Use Cases: SSH failed logins on LM2 (ELK), app unhealthy (`/health`), app down, 5xx errors, LM2 CPU high. UC1–UC3 come back once the login exists.

## 2026-12-04 · Tag 12 · 27.11. followed the A&C plan again

The SAII module plan has "Rückblick Härtung, Härtung implementieren (remote)" for 27.11.2026, the Tag 12 slides cover Mattermost, Grafana and ELK alerting and an Incident Report, which is the A&C topic "Incident Response & Mattermost". Still no Härtung Abgabe. Recommendation: keep planning by the A&C plan, so 04.12. is likely "Policy-as-Code & Resilience".

## 2026-11-27 · Tag 11 · Our alerts miss a half-broken app and fire late

Controlled error: `/data` read-only in the app container for 7 minutes, every Stamp got a 500. The app logs showed the cause after 1 s and Docker marked the container unhealthy after 34 s, but `ZeiterfassungHighErrorRate` only fired after 5 min 25 s (5-minute rate plus `for: 5m`) and resolved about 5 minutes after the fix. `ZeiterfassungDown` never fired, because `/metrics` kept answering and `up` stayed 1. Docker Compose only marks the container unhealthy, nothing restarts or reroutes. Affects the Mattermost alerting (Tag 12) and the failure challenge at the acceptance. Recommendation: add an alert on the health check (e.g. a blackbox probe of `/health`, or a short-window 5xx rule), and rely on liveness/readiness probes once on Kubernetes.

## 2026-11-27 · Tag 11 · ELK fits on LM2, but starting it hurts

ELK 9.5.7 on LM2 idles at < 2 % CPU and ≈ 3 GB RAM (Elasticsearch 1.5 GB with 1 GB heap, Kibana 1.1 GB, Logstash 0.5 GB). Kibana needs more than 1 GB, at a 1 GB limit it sat at 911 MiB. Pulling the images (≈ 2 GB compressed) and the first start pushed the load to 7.6 on the single vCPU; together with `unattended-upgrades` containerd timed out once and the pull had to be retried. Affects any restart before or during the live acceptance. Recommendation: pull images ahead of time, never restart the stack during a demo, and ask again for a second vCPU.

## 2026-11-27 · Tag 11 · ELK traps from the slide setup

Index names like `logs-lm2-system-2026.11.27` match Elasticsearch's built-in `logs-*-*` template and become data streams, which only accept `create`: Logstash needs `action => "create"`. On a single node every index stays yellow until replicas are 0 (`_component_template/logs@custom`). And without a `date` filter `@timestamp` is the time Filebeat read the line, which for backfilled logs is days off and breaks any root-cause timeline. All three are fixed in `zeiterfassung/logging/`.

## 2026-11-27 · Tag 11 · ELK is required, not optional

The Tag 11 slides install a full ELK stack (Filebeat, Logstash, Elasticsearch, Kibana) on LM2 with separate indices per source, and the Projektabgabe checklist asks for "ELK Data Views, gespeicherte Suchen und Dashboards". STATUS still had "ELK vs Loki" open, and the 1-vCPU learning leaned towards Loki. It affects work package 11, LM2 sizing and the latency SLO (Elasticsearch is a CPU-heavy neighbour). Recommendation: decide ELK in an ADR, cap the Elasticsearch heap (e.g. 1 GB), run a single node without security extras where the lab allows, and ask the lecturer for a second vCPU on LM2.

## 2026-11-27 · Tag 11 · 20.11 followed the A&C plan again

The SAII module plan has "Save your Integration (ZeroTrust), Abgabe Härtungsmassnahmen" for 20.11.2026. The Tag 11 slides cover ELK, Kibana search, Use Cases and root-cause timelines, which is the A&C topic "Logs, Traces & Correlation". No Härtungsmassnahmen Abgabe was asked for. Recommendation: keep planning by the A&C plan, and ask the lecturer whether the Härtungsmassnahmen Abgabe still comes.

## 2026-11-27 · Tag 10 · The slides' availability SLO is stricter than the spec

The Tag 10 slides give the Zeiterfassung SLO as "mindestens 99,5 Prozent pro Kalendermonat", measured as successful health checks, plus 95 % of stamp requests within 500 ms. The product spec says "99 % of requests successful and p95 < 500 ms over 30 days" and wants the exact numbers in an ADR, which doesn't exist yet. The Tag 10 Monitoring-Definition in abgaben already uses 99.5 % per calendar month. It affects the `ZeiterfassungDown`/error-rate alert thresholds and the error budget. Recommendation: write the SLO ADR with 99.5 % per calendar month and 500 ms p95 for `POST /stamp`, then align the spec's monitoring section.

## 2026-11-13 · Tag 10 · CPU load on LM2 breaks the latency SLO

During the Tag 10 load test (4 GB RAM plus one `yes` process on the single vCPU), the p95 of `POST /stamp` rose from a few ms to 1.4–1.6 s, three times the 500 ms SLO, and `ZeiterfassungSlowStamps` went to pending. RAM load alone did nothing. Any CPU-heavy neighbour on LM2 (Elasticsearch, Argo CD, a build) will hit Persons directly. Arguments for: more vCPUs from the lecturer, Loki instead of ELK, CPU requests/limits once on Kubernetes.

## 2026-11-13 · Tag 10 · Screenshots without a person at the browser

Grafana and Prometheus screenshots can be taken from the laptop with the Playwright container (`mcr.microsoft.com/playwright/python`, `pip install playwright` inside, `--network host`, Tailscale route to dmz0). Set `timezone_id="Europe/Zurich"`, otherwise the time axes are in UTC. On 1 vCPU, a full CPU load shows only ~50 % at first because the query averages `rate()` over 5 minutes. A ratio panel like the 5xx rate shows "No data" instead of 0 % while there are no errors; `or vector(0)` fixes it.

## 2026-11-13 · Tag 10 · Slides run monitoring as Docker Compose on LM2

The Tag 10 demo installs Prometheus, Node Exporter and Grafana with `docker compose` directly on LM2 (ports 9090, 9100, 3000, `:latest` images, admin password `saii-demo`). Our plan has monitoring as IaC under `deploy/monitoring/` on Kubernetes, deployed by Argo CD. Recommendation: use the Compose stack for the Tag 10 evidence, keep the Kubernetes variant as the target and decide it with the cluster choice. Also: only port 22 from lan0 to dmz0 is verified so far, so reaching 3000/9090 from KL1 is untested. The SAII module plan said "Mattermost in ELK" for 13.11; the slides matched the A&C plan (Metrics, SLOs, Grafana).

## 2026-11-12 · Tag 09 · The LMs have only 1 vCPU

LM1 and LM2 have 1 vCPU, 15 GiB RAM, 63 GB disk each. The full stack on LM2 (Kubernetes, Argo CD, Prometheus, Grafana, ELK, app) will be CPU-bound. Prefer lightweight choices (k3s, Loki over ELK, small replica counts), or ask the lecturer for more vCPUs.

## 2026-11-12 · Tag 09 · The VM gateway is LF1 on .4, not .1 or .2

No VM had internet because every one pointed at a gateway that doesn't exist (.1 from the banner, .2 from the Kali guide). LF1 answers on 192.168.110.4 and 192.168.120.4. Also, both Ubuntu VMs had 192.168.110.60, so LM2 sits in the wrong zone. Problem, fix and IP plan: [NETWORK.md](NETWORK.md).

## 2026-11-12 · Tag 09 · The Smartlearn environment has a firewall and a DMZ

The lecturer's Smartlearn plan has three zones: `lan0` (LM1, KL1), `dmz0` (LM2, KL2) and `wan0`. Firewall `if229-vmLF1` connects them. Network plan v2 drew no firewall and no KL2. Every cross-zone flow (LM1 → GitHub, LM2 → GitHub/registry, KL1 → LM2) needs an opening on LF1. The IPs are not on the plan. Details: [tag09 work](tag09_2026-11-06/work/smartlearn-umgebung.md).

## 2026-11-12 · Tag 09 · draw.io PDFs carry their own source

The network plan v2 "source" wasn't lost. draw.io embeds the diagram XML, URL-encoded, in the PDF's `Subject` metadata (`pdfinfo` shows it). It was recovered unchanged into [diagrams/netzwerkplan.drawio](diagrams/netzwerkplan.drawio). Keep exporting with "include a copy of my diagram" so this keeps working.

## 2026-11-12 · Tag 09 · Container port 5000 vs 8080, decided: 8080

The Ablaufplan and network plan v2 said 5000, but app v1.4 and the Tag 6 reference use 8080. Decided 8080 ([ADR-0006](adr/0006-container-port-8080.md)), and the plans follow.

## 2026-11-12 · Tag 09 · The app baseline contradicts the customer requirements

App v1.4 was built for the Tag 4/5 Auftrag: no login (ADR-0004), SQLite (ADR-0002), single k3d cluster (ADR-0001). The Tag 9 customer requirements need login, an Admin area and the LM1/LM2 split, and the team plans say PostgreSQL. Those ADRs get superseded, not edited.

## 2026-11-12 · Tag 09 · The Status board shows everyone

The Status board lists every Person's Status. With login, decide whether a Person still sees the others' Status (presence board) or only their own Stamps. The spec currently says Notes and Stamps of others stay private; Status of others is undecided.

## 2026-11-12 · Tag 08 / 09 · Day numbers differ between slides and module plans

The slides call 06.11 "Tag 9", both module plans call it Tag 10, and the two module plans disagree on topics. Folders follow the slides plus the date. Tag 8 = 30.10.2026 is inferred from the timestamp on the Netzwerkplan v1 photo.

## 2026-11-06 · Tag 09 · Recap test traps worth remembering

- A locally built image is not in the cluster node until it is loaded (`minikube image load`, `k3d image import`).
- `Running` with `0/1 Ready`: check readiness probe path, pod events and the real health endpoint first.
- `targetPort` must match the port the app actually listens on.
- A `Bound` PVC is not persistence. The proof is: write a Stamp, delete the pod, find the Stamp in the new pod.
- Kustomize: one base, overlays only hold the differences. Render both without deploying.
- CI builds and checks; Argo CD deploys from Git. A manual cluster fix shows up as drift and gets reverted; the lasting fix goes through Git.
