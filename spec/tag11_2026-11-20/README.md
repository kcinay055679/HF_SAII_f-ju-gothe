# Tag 11 · 20.11.2026 · ELK, Log-Suche, Use Cases

Source: `docs/General/TAG11 - 20.11.2026/Tag11_SAII_final.pdf`. Handed out the same day: `docs/General/TAG11 - 20.11.2026/SAII_Projektabgabe_Checkliste.pdf`, the binding checklist for the final Projektabgabe (see "Course material" in the Module README and `spec/STATUS.md`).

## Ziel

Place the Elastic Stack (Filebeat → Logstash → Elasticsearch → Kibana) next to Prometheus: Prometheus shows when a value goes off, ELK shows what the logs say. Install a central logging stack on LM2 with Docker Compose, keep system, Docker and app logs in separate indices, search them in Kibana through a Data View, and describe requirements as Use Cases (actor, goal, flow, result), both for the app and for monitoring. Theory blocks: ELK components, index vs Data View vs Data Stream, Use Cases, root causes and timelines.

## Aufträge

1. **Your turn, ELK on LM2**: "Installation und konfig auf LM2 zentralen Logging-Stack. Sammeln Sie Systemlogs und Docker-Logs und suchen diese anschliessend in Kibana."
   - generate the ELK stack with AI ("KI lassen machen"), then review every generated config: `compose.yaml`, `filebeat.yml`, `logstash.conf`
   - explain the data flow in your own words
   - validate the Compose file, start the stack, check all four containers
   - check the Elasticsearch indices that were created
   - log in to LM 4× with a wrong admin password and find the failed logins in Kibana
   - answer the Leitfragen: why the app gets its own index; what Filebeat does; what Logstash does; where the log documents are stored; index vs Data View; why the time range matters when searching
   - control checklist: Elasticsearch on 9200, Kibana on 5601, Logstash API on 9600, Filebeat connected to Logstash, indices `logs-lm2-system-*`, `logs-lm2-docker-*`, `logs-zeiterfassung-*`, Data View `logs-*`
2. **Logs in Kibana suchen**: Discover, pick the Data View, limit the time range to the error, filter by `service`, `level` or `message`, save the search with a meaningful name.
3. **Your turn, Use Cases definieren**: five Use Cases for the Zeiterfassung, each with actor, goal and result. "Wichtig für nächstes mal Mattermost": the monitoring Use Cases feed the Mattermost alerting on the next Tag.
4. **Kontrollierter Fehler auslösen und zeitlich erklären** (agenda items 9–10): trigger a controlled error, explain it along a timeline, hand in the saved search and the root-cause timeline. No slide details this beyond the agenda.

Reference from the slides:

```text
Filebeat → Logstash:5044 → Elasticsearch:9200 → Kibana:5601   (Logstash API 9600)

logs-zeiterfassung-*   app containers (Logstash: container name =~ /zeiterfassung/)
logs-lm2-system-*      syslog, auth, kernel
logs-lm2-docker-*      all other containers
logs-*                 Data View over all sources

logs-lm2-other-*       fallback in the demo logstash.conf (slide 15)

service: "zeiterfassung" and level: "ERROR"
event.action: "ssh-login" and event.outcome: "failure"
container.name: "saii-zeiterfassung"
container.name: "saii-zeiterfassung" and app.event.action: "login" and app.event.outcome: "failure"
```

Demo `logstash.conf` (slide 15 screenshot): input `beats` on 5044 plus `tcp` on 5000 with `codec => json_lines` and `log_source => "direct-test"` for test events; the filter routes by `[container][name] =~ /(?i)zeiterfassung/` → `logs-zeiterfassung-%{+yyyy.MM.dd}` (with `service.name => zeiterfassung`), `log_source == "lm2-system"` → `logs-lm2-system-…`, any other container → `logs-lm2-docker-…`, the rest → `logs-lm2-other-…`; output to `http://elasticsearch:9200` with `index => "%{[@metadata][target_index]}"` and `ilm_enabled => false`. Compose project `saii-elk`: containers `saii-elasticsearch`, `saii-kibana`, `saii-logstash`, `saii-filebeat`, volumes `saii-elk_filebeat-data`, `saii-elk_elasticsearch-data`, network `saii-elk_elk`.

The demo app logs failed logins as JSON (slide 14): `app.event.action: login`, `app.event.outcome: failure`, `app.level: WARNING`, `app.message: Login fehlgeschlagen`, `app.service: zeiterfassung`, `app.source.ip`, `app.user.name`. Kibana in the demo runs at `http://192.168.110.60:5601`.

Monitoring Use Case example "5x Failed login alarmieren": ≥ 5 failed SSH logins from the same `source.ip` within 10 minutes between 20:00 and 06:00, grouped by `source.ip`, alert with host, IP, count, time and runbook to Mattermost via a protected webhook, Pending → Firing → Resolved. Nachweis: 4 attempts no alert, 5th attempt Mattermost alert, then Resolved.

## Abgaben

| Abgabe | Format | File name | Who | Channel | Deadline |
| --- | --- | --- | --- | --- | --- |
| Gespeicherte Suche + Root-Cause-Zeitleiste of the controlled error | not specified; Kibana screenshot/export + timeline PDF assumed | `f_you_goethe_26a_SAII_RootCause_Zeitleiste.pdf` (assumed) | group | not stated, Teams assumed | not stated, assumed end of lesson |
| ELK installation evidence ("Kontroll- und Abgabecheckliste") | not specified; screenshots assumed | `f_you_goethe_26a_SAII_Nachweis_ELK_LM2.pdf` (assumed) | group | not stated, Teams assumed | not stated, assumed end of lesson |
| Five Use Cases | not stated as an Abgabe; assumed input for Tag 12 | `f_you_goethe_26a_SAII_UseCases.pdf` (assumed) | group | – | before Tag 12 (assumed) |

## Status

Done on 27.11. (after the course day), by Claude over SSH and Tailscale.

- [x] ELK stack generated (Claude Code), every config reviewed, Compose file validated: `zeiterfassung/logging/` (`compose.yaml`, `filebeat/filebeat.yml`, `logstash/pipeline/{logstash,20-ssh-auth}.conf`, `setup-kibana.sh`), `make elk-up`
- [x] Stack running on LM2 as compose project `saii-elk`, all four containers up, ports 9200/5601/9600 answer, cluster green (verified 04.12.: `nachweise/elk_kontrolle.txt`, Nachweis PDF table and Bild 1–2)
- [x] Indices `logs-lm2-system-*`, `logs-lm2-docker-*`, `logs-zeiterfassung-*` exist, Data View `logs-*` (default) plus one per index (Nachweis PDF Bild 3)
- [x] 4× wrong password over SSH from KL1 (192.168.110.70), found in Kibana with `user.name` and `source.ip` (auth.log lines 09:26–09:27 in `elk_kontrolle.txt`, Bild 4)
- [x] Leitfragen answered (in the Nachweis PDF, all six checked 04.12.)
- [x] Saved search "LM2 SSH Failed Logins" (Bild 4, `nachweise/04_kibana_saved_search_ssh_failed.png`)
- [x] Controlled error triggered and explained on a root-cause timeline, with its own saved search: `/data` read-only in the app container 09:55:23–10:02:23, saved search "Zeiterfassung Fehler (5xx, ERROR, WARNING)" (id `zeiterfassung-fehler`), Logstash now parses the app's access and error lines (`30-zeiterfassung-http.conf`); timeline and saved search in the RootCause PDF
- [x] Five Use Cases (actor, goal, result), incl. monitoring Use Cases for Mattermost: 2 tool, 3 monitoring with the slide's extra rows (UseCases PDF, also uploaded to Teams, identical). Superseded for alerting by Use Cases v2 on Tag 12, see LEARNINGS
- [x] Saved search + root-cause timeline handed in via Teams (checked 04.12. against the Teams download, files identical)
- [x] ELK evidence handed in via Teams (checked 04.12. against the Teams download, files identical)

Closed 04.12.2026: all Aufträge done, all Abgaben handed in (Teams download verified)

## Ergebnisse

[`abgaben/tag11_2026-11-20/`](../../abgaben/tag11_2026-11-20/)

All files below are handed in via Teams (folder `tag11_2026-11-20`, byte-identical to the Teams download, checked 04.12.2026). Nothing open.

- `f_you_goethe_26a_SAII_Nachweis_ELK_LM2.pdf` + `nachweise/*.png` + `nachweise/elk_kontrolle.txt`: ELK installation evidence and Leitfragen
- `f_you_goethe_26a_SAII_RootCause_Zeitleiste.pdf` + `nachweise/rootcause/` (screenshots, `ereignisse_lm2.txt`): controlled error, saved search, root-cause timeline
- `f_you_goethe_26a_SAII_UseCases.pdf`: five Use Cases (v1), input for Tag 12 (Mattermost); not a required Abgabe, uploaded anyway

## Working files

Drafts go to [`work/`](work/).

## Erkenntnisse

- Slides require ELK, and so does the Projektabgabe checklist ("ELK Data Views, gespeicherte Suchen und Dashboards"); our open decision was ELK vs Loki on 1 vCPU: see [LEARNINGS](../LEARNINGS.md).
- The `logs-zeiterfassung-*` routing and the `service`/`level` search assume JSON logs from the app. App v1.5 has no structured logs yet (work package 04). The lecturer's demo app already logs login failures as JSON under `app.*`, which also needs the login we don't have yet.
- The lecturer's reference network plan (slide 20) uses other IPs than our VMs: LM1 .110.70, KL1 .110.60, LM2 .120.70, KL2 .120.110. Ours are verified in [NETWORK.md](../NETWORK.md) (LM1 .110.60, KL1 .110.70, LM2 .120.60, KL2 .120.70). It also puts PostgreSQL (5432), Logstash, Elasticsearch, Kibana and Mattermost all on LM2, and Kali→LM2 over HTTPS 3000/5601/8080.
- The Projektabgabe checklist's Teams folder structure jumps from 04 to 06 (no 05).
- URLs (over Tailscale): Kibana `http://192.168.120.60:5601` (no login), Elasticsearch `http://192.168.120.60:9200`, Logstash API `:9600`.
- Elasticsearch security is off, like the lecturer's demo: 9200 and 5601 are open in dmz0 without login. Fine for the lab, a risk-list item before the acceptance.
- The controlled error showed that `ZeiterfassungDown` misses a half-broken app and that `ZeiterfassungHighErrorRate` needs 5½ minutes to fire: see [LEARNINGS](../LEARNINGS.md).
- The Abgaben table assumed the Use Cases aren't an Abgabe; they were uploaded to Teams anyway. Use Cases v1 can't all alert (no app login), so Tag 12 replaced them with v2.
- Loki would be lighter on LM2, but neither the slides nor the Projektabgabe checklist mention it. Only the lecturer can allow it.
