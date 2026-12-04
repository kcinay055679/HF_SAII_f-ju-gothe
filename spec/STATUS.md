# Project status

Last updated: 2026-12-04

This file owns the project work packages. Each Tag's own checklist lives in its `tagNN_…/README.md`; this file only links to it.

## Work packages

From the team's Grober Ablaufplan (Tag 8). Status: ✅ done · 🟡 partial · ⬜ open

| Nr. | Work package | Status | Where we stand |
| --- | --- | --- | --- |
| 01 | Anforderungen & Planung | ✅ | Ablaufplan submitted on Tag 8, [spec](zeiterfassung-spec.md) written |
| 02 | Git-Repository aufbauen | 🟡 | Project repo `HF_SAII_f-ju-gothe` + app/IaC repo `SAII_Zeiterfassung` as submodule (ADR-0007). Cloned on LM1 (`~/workspace/HF_SAII_f-ju-gothe`, read-only over HTTPS). Team members still need write access to both |
| 03 | LM1 vorbereiten | 🟡 | k3d + registry setup works locally. No PostgreSQL, not yet set up on the actual LM1 |
| 04 | Zeiterfassung entwickeln | 🟡 | App v1.5 (Persons, Actions, Status board, `/metrics`). Missing: login, Admin area, PostgreSQL, structured logs |
| 05 | Lokal testen | 🟡 | Unit tests + smoke test exist. No Kali GUI/security tests |
| 06 | Push/Pull & CI aufbauen | ⬜ | |
| 07 | Images in Registry speichern | 🟡 | Local k3d registry only, no shared registry |
| 08 | LM2 / Kubernetes bereitstellen | 🟡 | LM2 network ready (192.168.120.60, internet, SSH via Tailscale). Only 1 vCPU, see [NETWORK.md](NETWORK.md). Docker installed, app runs via Compose. Kubernetes not installed yet |
| 09 | Deployment durchführen (Argo CD) | ⬜ | |
| 10 | Kundenseitige Tests | ⬜ | |
| 11 | Monitoring einrichten | 🟡 | Docker Compose on LM2 from the app repo: app v1.5 with `/metrics`, Prometheus, Node Exporter, Grafana, 7 alert rules with runbooks ([tag10](tag10_2026-11-13/README.md)). ELK 9.5.7 as compose project `saii-elk` with system, Docker and app indices ([tag11](tag11_2026-11-20/README.md)). No Alertmanager, app logs not structured, not yet on Kubernetes |
| 12 | Alerting & Mattermost | 🟡 | Mattermost 12.1.1 on LM2, Grafana (8 rules) and Kibana (2 rules) → channel `alerts`, all five Use Cases proven ([tag12](tag12_2026-11-27/README.md)). Open: Kibana trial ends 03.01.2027 (Grafana fallback for ELK rules), `ZeiterfassungHighErrorRate` too slow, no Alertmanager/Kubernetes |
| 13 | Gesamttest & Übergabe | ⬜ | |

## Open Abgaben

| Tag | Abgabe | Details |
| --- | --- | --- |
| 08 | Datenflussplan: ready in abgaben/tag09, to hand in via Teams | [tag08](tag08_2026-10-30/README.md) |
| 09 | Recherche: A4 ready in abgaben; video still to record | [tag09](tag09_2026-11-06/README.md) |
| 09 | Datenflussplan + Netzwerkplan v3: ready in abgaben, to hand in via Teams | [tag09](tag09_2026-11-06/README.md) |
| 10 | Nachweis, Monitoring-Definition, Runbooks, Containerarchitektur, Netzwerkplan v4: ready in abgaben, to hand in via the Tag 10 Teams folder | [tag10](tag10_2026-11-13/README.md) |
| 11 | ELK evidence and Root-Cause-Zeitleiste (with saved search): ready in abgaben, to hand in via Teams. Five Use Cases ready in abgaben as input for Tag 12 | [tag11](tag11_2026-11-20/README.md) |
| 12 | Nachweis Mattermost + Grafana, Nachweis ELK → Mattermost, Incident Report, Use Cases v2: ready in abgaben, to hand in via Teams (new folder "Tag12"). VideoProof (max 1 min per person) still to record, script in tag12 work | [tag12](tag12_2026-11-27/README.md) |
| – | Projektabgabe 09.01.2027: binding checklist (source, architecture, Inbetriebnahme, observability incl. ELK + Mattermost, security/recovery with RTO/RPO, incident report, handover, video ≤ 5 min) in `docs/General/TAG11 - 20.11.2026/SAII_Projektabgabe_Checkliste.pdf` | [tag11](tag11_2026-11-20/README.md) |

## Open decisions

- Cluster on LM1/LM2: k3d (ADR-0001) vs whatever the Smartlearn project environment provides.
- Registry product, and whether Argo CD on LM2 can reach GitHub.
- ELK vs Loki for logs: ELK runs on LM2 since 27.11. and fits (≈ 3 GB RAM, idle CPU < 2 %). Switch to Loki only if the lecturer allows it.
- Monitoring on LM2: Docker Compose as in the Tag 10 demo, or Kubernetes (kube-prometheus-stack via Argo CD from `deploy/monitoring/`).

## Roadmap

The two module plans disagree, and the slides number days differently again. Dates are reliable, numbers are not. A `tagNN_…` folder is only created once that day's slides are there.

| Date | Modulplan SAII HS2026 | Modulplan A&C (topic) |
| --- | --- | --- |
| 13.11.2026 (Tag 10, slides matched A&C) | Integration Mattermost in ELK (remote) | Metrics, SLOs & Grafana: 3 PromQL queries, dashboard, SLO, test alert |
| 20.11.2026 (Tag 11, slides matched A&C: ELK on LM2, Kibana search, Use Cases) | Save your Integration (ZeroTrust), Abgabe Härtungsmassnahmen | Logs, Traces & Correlation: saved search, root-cause timeline |
| 27.11.2026 (Tag 12, slides matched A&C: Mattermost, Grafana and ELK alerting, Incident Report) | Rückblick Härtung, Härtung implementieren (remote) | Incident Response & Mattermost: down → Mattermost → resolved, incident report, runbook |
| 04.12.2026 | Test 2 / Reserve | Policy-as-Code & Resilience: policy, restore, risk list |
| 11.12.2026 | Weihnachtsapéro | Test 2 & Projekt-Gate (RAG status) |
| 18.12.2026 | Finaler Input Dokumentation (remote) | Dokumentation & Übergabe, cross-team test |
| 09.01.2027 | Abgabe Projekt | Projektabgabe, live acceptance + failure challenge |
| 16.01.2027 | Abschluss, Notenrückgabe | Abschluss & Transfer |
