# Handoff: SAII Tag 11, root-cause timeline + Use Cases

Date: 2026-11-27. Repo root: `~/projects/HF_claude_steering` (start Claude there, not in the Module). Module: `modules/saii`, app repo nested as `modules/saii/zeiterfassung`.

## Read first

- `modules/saii/spec/tag11_2026-11-20/README.md`: Aufträge, Abgaben table, Status checklist (what's done vs open), Erkenntnisse, reference queries
- `modules/saii/spec/STATUS.md` (Open Abgaben, open decisions), `modules/saii/spec/LEARNINGS.md` (top 4 entries are from today)
- `modules/saii/zeiterfassung/README.md` section "logging (ELK)" and `zeiterfassung/logging/` (compose, filebeat, logstash pipeline, `setup-kibana.sh`)
- Slides: `modules/saii/docs/General/TAG11 - 20.11.2026/Tag11_SAII_final.pdf` (gitignored). Use Case theory and the "5x Failed login alarmieren" example are slides 24–29
- Abgaben format: `modules/saii/spec/WORKING-AGREEMENT.md` (file names `f_you_goethe_26a_SAII_<Thema>.<ext>`)
- Prior art for evidence PDFs: `spec/tag11_2026-11-20/work/nachweis-elk.typ` + `work/screenshots.py`, built into `abgaben/tag11_2026-11-20/`

## State (all committed and pushed: app `c544e17`, Module `16d1738`, parent `6f4f361`)

- ELK 9.5.7 runs on LM2 (192.168.120.60) as compose project `saii-elk`, next to the Tag 10 monitoring compose (`~/SAII_Zeiterfassung` on LM2, read-only HTTPS clone: push from the laptop, `git pull` on LM2).
- Kibana `:5601` (no login, security off), ES `:9200`, Logstash API `:9600`. Data Views `logs-*` (default), `logs-zeiterfassung-*`, `logs-lm2-system-*`, `logs-lm2-docker-*`. Saved search `lm2-ssh-failed-logins`.
- Access from the laptop over Tailscale: `ssh vmadmin@192.168.120.60` (key auth; subnet route via KL1, so LM2 sees the laptop as 192.168.110.70). Prometheus `:9090`, Grafana `:3000`, app `:8080`.
- Tag 11 ELK evidence PDF exists: `abgaben/tag11_2026-11-20/f_you_goethe_26a_SAII_Nachweis_ELK_LM2.pdf`. Not yet handed in via Teams (Yanick does that).

## Next todos

### 1. root-cause timeline (Auftrag 4, Abgabe "Gespeicherte Suche + Root-Cause-Zeitleiste")

The slides only name it on the agenda ("Kontrollierter Fehler auslösen und zeitlich erklären", "Gespeicherte Suche und Root-Cause-Zeitleiste abgeben"), no format given.

My proposed plan, **not approved**: Yanick interrupted the tool call that was about to inspect the app container (`docker exec` on LM2), before any fault was injected. Confirm the fault with Yanick before touching LM2.
- proposed fault: make `/data` in the `zeiterfassung` container read-only for ~7 min (`docker exec -u 0 … chmod`), so stamps and `/health` return 5xx, the healthcheck goes unhealthy and `ZeiterfassungHighErrorRate` (> 5 % 5xx for 5 min) goes pending → firing → resolved. Record the original perms first and restore them exactly. Alternatives: `docker stop zeiterfassung` (→ `ZeiterfassungDown`), or a gentler fault Yanick picks.
- generate traffic during the fault (stamp requests in a loop), otherwise there's no 5xx to see.
- mark start/fix with `logger -t tag11-fault …` so the system index has the change events.
- app logs today are plain gunicorn access log lines (no JSON, `app.*` empty). Consider a grok in `logstash.conf` (zeiterfassung branch) for the access log → `http.request.method`, `url.path`, `http.response.status_code`, so the saved search can be `http.response.status_code >= 500`. Check `app/app.py` for what it logs on errors first.
- deliverables: saved search in Kibana (create via `POST /api/saved_objects/search/<id>`, see how `lm2-ssh-failed-logins` was done in the conversation: data view id reference + `searchSourceJSON`), a timeline (detection → cause → fix → resolved, with times from Kibana + Prometheus alerts), screenshots, PDF `abgaben/tag11_2026-11-20/f_you_goethe_26a_SAII_RootCause_Zeitleiste.pdf` (name assumed in the Tag README).

### 2. five Use Cases

- Each with Akteur, Ziel, (Vorbedingung, Ablauf), Ergebnis, as on the slides. Mix of "Tool-Gedanken" (app: stamping, admin view, login) and "Monitoring-Gedanken" (like the slide's 5x failed SSH login → Mattermost). The monitoring ones feed Tag 12 (Mattermost), so give them the slide's extra rows: Bedingung, Zeitfenster, Log-Abfrage, Gruppierung, Reaktion, Benachrichtigung, Status, Runbook, Nachweis.
- Use product terms from `modules/saii/spec/GLOSSARY.md` (Person, Admin, Stamp, Action, Status) and the user stories in `modules/saii/spec/zeiterfassung-spec.md`. Login and Admin area don't exist in app v1.5 yet (ADR-0004), so app Use Cases describe the target.
- Output assumed: `abgaben/tag11_2026-11-20/f_you_goethe_26a_SAII_UseCases.pdf`, German (Abgaben are German, tracking files English).

### 3. after both

- Tick the items in the Tag 11 README Status, add the files to Ergebnisse, update the Tag 11 row in STATUS "Open Abgaben".
- Commit chain: app repo → Module → parent (parent pointer lazily). No Claude/AI attribution in commits.

## Findings worth keeping in mind

- LM2 has 1 vCPU. Image pulls and stack starts pushed load to 7+, containerd timed out once. Don't restart ELK casually. `unattended-upgrades` was running this morning.
- Typst build: `docker run --rm -v "$PWD:/repo" -w /repo ghcr.io/typst/typst:0.15.1 compile --root . <typ> <pdf>` from `modules/saii` (the Makefile pins the digest). Screenshots: `mcr.microsoft.com/playwright/python:v1.52.0-noble` with `--network host`, rootless Docker on the laptop so no `-u`, `timezone_id="Europe/Zurich"`.
- Kibana shows local time, ES stores UTC. System log `@timestamp` comes from the log line (fixed today), Docker logs from Docker's own time.
- Open questions for the lecturer (Yanick asks): is Loki allowed instead of ELK; is the Härtungsmassnahmen Abgabe from the SAII Modulplan still coming.

## Suggested skills

- `writing-voice`: before writing any code comment (global CLAUDE.md rule).
- `close-tag`: once Tag 11 is complete, to make its tracking consistent.
- `ingest-course-material`: if Tag 12 (27.11.2026) material lands in `modules/saii/docs/`.
- `mattpocock-skills:grilling`: optional, to agree on the fault scenario with Yanick before injecting it.
