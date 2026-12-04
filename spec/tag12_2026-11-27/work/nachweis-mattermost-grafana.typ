// Compile from the repo root: typst compile --root . spec/tag12_2026-11-27/work/nachweis-mattermost-grafana.typ …
#set page(paper: "a4", margin: (x: 1.4cm, y: 1.2cm), footer: context align(right, text(size: 8pt, fill: luma(110))[Seite #counter(page).display() / #counter(page).final().first()]))
#set text(font: ("Liberation Sans", "Arial"), size: 10pt, lang: "de")
#set par(leading: 0.5em, spacing: 0.7em)
#show heading.where(level: 2): set text(size: 11.5pt)
#show heading: set block(above: 1em, below: 0.45em)
#show raw.where(block: true): it => block(fill: luma(245), inset: 6pt, radius: 2pt, width: 100%, breakable: false, text(size: 7.5pt, it))
#let dir = "/abgaben/tag12_2026-11-27/nachweise/"
// x0..y1 are pixels of the 1600 px wide screenshots. ph needs to be set, without an explicit height typst fits the image into the clip box and crops it centered
#let crop(file, x0: 0, x1: 1600, y0: 0, y1: 1000, ph: 1000, w: 100%) = layout(size => {
  let full = if type(w) == ratio { size.width * w } else { w }
  let s = full / (x1 - x0)
  block(clip: true, width: full, height: s * (y1 - y0), place(top + left, dx: -s * x0, dy: -s * y0, image(dir + file, width: s * 1600, height: s * ph)))
})
#let shot(file, caption, ..args) = figure(crop(file, ..args), caption: caption, supplement: [Bild])

#grid(columns: (1fr, auto),
  text(size: 15pt, weight: "bold")[Nachweis Mattermost + Grafana],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 12]),
)
#v(-0.3em)
Mattermost läuft auf LM2 (192.168.120.60, Port 8065) als eigenes Compose-Projekt `saii-mattermost` aus dem App-Repo `SAII_Zeiterfassung`, Ordner `mattermost/`. Grafana schickt Firing und Resolved über einen Incoming Webhook in den Kanal `alerts` des Teams SAII. Umgesetzt und aufgenommen am 04.12.2026 über Tailscale aus lan0, alle Zeiten in Schweizer Zeit.

== 1 Ziel und Alarmweg

#align(center, box(stroke: 0.4pt + luma(170), inset: 6pt, radius: 2pt)[Prometheus #sym.arrow Grafana-Regel (Schwelle, Zeitraum, `for`) #sym.arrow Notification Policy #sym.arrow Contact Point (Webhook) #sym.arrow Mattermost `alerts`])

Prometheus misst, die Grafana-Regel entscheidet über Pending und Firing, die Policy wählt anhand der Labels den Weg, der Contact Point enthält, wie und wohin zugestellt wird. Grafana-Alerting ist als Code provisioniert (`monitoring/grafana/provisioning/alerting/`), in der UI also nicht änderbar.

== 2 Installation Mattermost

#table(columns: (auto, auto, 1fr), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Komponente*], [*Image*], [*Daten*]),
  [Mattermost Team Edition], [`mattermost/mattermost-team-edition:12.1.1`], [5 Named Volumes (config, data, logs, plugins, client/plugins)],
  [PostgreSQL], [`postgres:17.12-alpine`], [Volume `postgres-data`, Healthcheck `pg_isready`],
)

Feste Patch-Tags statt `latest`, Speicherlimits (1,5 GB / 512 MB) wegen 1 vCPU und ELK auf derselben VM. Die Compose-Datei ist an `mattermost/docker` angelehnt, aber auf zwei Dienste reduziert (kein nginx, Port 8065 direkt).

#table(columns: (24%, 1fr, 22%), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Schritt*], [*Umsetzung*], [*Kontrolle*]),
  [Ordner und `.env`], [`cp mattermost/env.example mattermost/.env`, echte Passwörter gesetzt, `chmod 600`. Die `.env` kam per SSH-stdin vom Laptop, nie über eine Kommandozeile], [`.env` ist gitignored, `ls -l`: `-rw-------`. Keine Secrets im Git],
  [Compose prüfen], [`docker compose -f mattermost/compose.yaml config`], [ohne Fehler, Passwörter aus `${…}`],
  [Starten], [`make mattermost-up`: Stack starten, danach `setup-mattermost.sh` (idempotent, `mmctl --local`)], [`docker compose ps`: beide Container up, DB healthy],
  [Admin und Team], [Admin `saii-admin`, Team `saii` (Anzeigename SAII)], [Login in der UI],
  [Kanal], [öffentlicher Kanal `alerts` im Team SAII], [Kanal sichtbar (Bild 2)],
  [Neustart-Test], [10:56:35 `docker compose … down` und `up -d`: Container gelöscht und neu erstellt, Volumes bleiben], [10:57:04: Admin, Team, Kanäle und Webhook `saii-alerts` noch da, Login klappt],
)

Compose-Konfiguration (Auszug aus `mattermost/compose.yaml`, ohne Secrets: Passwörter kommen als Variable aus der `.env`):

```yaml
name: saii-mattermost
services:
  postgres:
    image: postgres:17.12-alpine
    environment:
      POSTGRES_USER: mmuser
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?set it in mattermost/.env, see env.example}
      POSTGRES_DB: mattermost
    volumes: [postgres-data:/var/lib/postgresql/data]
    healthcheck: { test: ["CMD-SHELL", "pg_isready -U mmuser -d mattermost"], interval: 10s }
    mem_limit: 512m
  mattermost:
    image: mattermost/mattermost-team-edition:12.1.1
    environment:
      TZ: Europe/Zurich
      MM_SQLSETTINGS_DRIVERNAME: postgres
      MM_SQLSETTINGS_DATASOURCE: postgres://mmuser:${POSTGRES_PASSWORD}@postgres:5432/mattermost?sslmode=disable
      MM_SERVICESETTINGS_SITEURL: ${MM_SITEURL:-http://192.168.120.60:8065}
      MM_SERVICESETTINGS_ENABLEINCOMINGWEBHOOKS: "true"
      MM_SERVICESETTINGS_ENABLEPOSTUSERNAMEOVERRIDE: "true"   # Absender "Grafana" / "Kibana"
      MM_SERVICESETTINGS_ENABLELOCALMODE: "true"              # mmctl --local für setup-mattermost.sh
      MM_TEAMSETTINGS_ENABLEOPENSERVER: "false"
      MM_LOGSETTINGS_ENABLEDIAGNOSTICS: "false"
    ports: ["8065:8065"]
    volumes: [mattermost-config:/mattermost/config, mattermost-data:/mattermost/data, …]
    mem_limit: 1536m
    security_opt: [no-new-privileges:true]
    depends_on: { postgres: { condition: service_healthy } }
```

`env.example` (im Git, nur Platzhalter): `POSTGRES_PASSWORD=change-me`, `MM_SITEURL`, `MM_ADMIN_USER=saii-admin`, `MM_ADMIN_EMAIL`, `MM_ADMIN_PASSWORD=change-me-Min8chars!`.

Neustart-Test (Auszug aus `02_mattermost_restart_test.txt`, IDs weggelassen):

```text
### 10:56:35 docker compose -f mattermost/compose.yaml down && up -d
 Container saii-mattermost  Removed · Container saii-mattermost-db  Removed
 Container saii-mattermost-db  Healthy · Container saii-mattermost  Started
### 10:57:04 after
saii-mattermost      mattermost/mattermost-team-edition:12.1.1   Up 16 seconds
saii-mattermost-db   postgres:17.12-alpine                       Up 27 seconds (healthy)
users: calls, saii-admin, system-bot · team: saii · channels: off-topic, town-square, alerts
incoming webhooks: saii-alerts -> channel alerts
```

== 3 Incoming Webhook

*Erstellt* hat ihn `setup-mattermost.sh` mit `mmctl --local webhook create-incoming` (Name `saii-alerts`, Beschreibung «Grafana und Kibana», Kanal `alerts`). Eingehende Webhooks sind per Umgebungsvariable eingeschaltet (Systemkonsole zeigt «durch eine Umgebungsvariable gesetzt»).

*Geschützt*: Die Webhook-URL ist ein Secret, wer sie kennt, kann in `alerts` posten.
- Das Skript schreibt die URL direkt in `~/SAII_Zeiterfassung/.env` auf LM2 (Modus 600, gitignored) und gibt sie nicht aus. Grafana liest sie als `MATTERMOST_WEBHOOK_URL`, im Repo steht nur die Variable.
- Eine Kopie liegt auf dem Laptop des Betreibers (`~/.config/saii/mattermost.env`, Ordner 700, Datei 600), sonst nirgends: nicht im Git, nicht im Runbook, nicht in Mattermost.
- Screenshots: die URL ist durch «Webhook-URL verborgen (Secret)» ersetzt (Bild 1, 3), das Screenshot-Skript speichert keine Seite, auf der noch ein Webhook-Pfad steht. Textbelege haben `<REDACTED>`.
- `git grep` nach Webhook-Pfaden und den echten Passwörtern findet in beiden Repos nichts, auch nicht in der History.
- Der README-Abschnitt «secrets» listet jedes Secret mit Ort, Modus und wer es lesen kann, und beschreibt die Rotation: Webhook löschen, `setup-mattermost.sh` neu laufen lassen, Grafana neu erstellen.
- Restrisiko: Grafanas Webhook-`url` ist kein geschütztes Feld, Grafana-Admins können sie in der API sehen.

*Test* am 04.12. um 10:53:14 auf LM2, URL aus der `.env` geladen, nie ausgegeben:

```text
$ curl -sS -o /dev/null -w ... -H Content-Type:application/json -d {"username":"Webhook-Test","text":"…"} "$MATTERMOST_WEBHOOK_URL"
HTTP 200 in 0.010302s
response body: ok
```

Die Nachricht «Webhook-Test SAII Tag 12 von LM2 (04.12.2026 10:53:14). Kein Alarm.» erscheint um 10:53 im richtigen Kanal mit richtiger Zeit (Bild 2).

#shot("05_mattermost_incoming_webhook_maskiert.png", [Integrationen → Eingehende Webhooks: `saii-alerts`, URL verborgen], x0: 320, x1: 1410, y0: 80, y1: 420, w: 80%)

#shot("03_mattermost_alerts_webhooktest_p1_firing.png", [Kanal `alerts`: Webhook-Test (10:53) und Connector-Test aus Kibana (10:56)], x0: 290, x1: 1000, y0: 745, y1: 900, ph: 1400, w: 75%)

== 4 Grafana: Contact Point, Policy, Regeln

*Contact Point* `Mattermost alerts`: Typ Webhook, `POST`, `url: $MATTERMOST_WEBHOOK_URL` (aus der `.env`), Resolved-Nachrichten an (`disableResolveMessage: false`). Der Payload ist eigenes JSON `{"username": "Grafana", "text": …}`, den Text baut das deutsche Template `saii.mattermost.text`. Grafana 12.0.2 kann beim Webhook einen eigenen Payload, darum nicht der Typ Slack wie in der Folien-Demo.

#table(columns: (34%, 1fr, 1fr), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Notification Policy*], [*Kurswert*], [*Umgesetzt (Child Policy)*]),
  [Label Matcher], [`environment = dmz`, optional `team = saii`], [`environment = dmz` und `team = saii`],
  [Contact Point], [Mattermost alerts], [`Mattermost alerts`],
  [Group by], [`alertname, service, instance`], [`alertname, service, instance`],
  [Group wait / interval / repeat], [30 s / 5 min / 4 h], [30 s / 5 min / 4 h],
  [Send resolved], [ja], [ja (am Contact Point)],
  [Default Policy], [bleibt als Sicherheitsnetz, kontrollierter Default-Empfänger], [bleibt, Empfänger `Mattermost alerts`, gleiche Werte. Alarme ohne passende Labels gehen so nicht verloren],
)

*Regeln* (Ordner SAII, alle 10 s ausgewertet, alle mit `team=saii`, `environment=dmz`, `service`, `severity`, `host=LM2`, dazu Annotationen `summary`, `description`, `value`, `threshold`, `runbook_url`, `dashboard_url`):

#table(columns: (auto, 1fr, auto, auto), inset: 3.5pt, stroke: 0.4pt + luma(170),
  table.header([*Regel*], [*Bedingung*], [*for*], [*Priorität*]),
  [`ZeiterfassungDown`], [`up{job="zeiterfassung"} < 1` (kein Wert = Alarm)], [1 min], [critical],
  [`ZeiterfassungUnhealthy`], [`probe_success{job="zeiterfassung-health"} < 1` (Blackbox-Probe auf `/health`)], [1 min], [critical],
  [`ZeiterfassungHighErrorRate`], [Anteil 5xx über 5 min > 5 %], [5 min], [warning],
  [`ZeiterfassungSlowStamps`], [p95 von `/stamp` > 500 ms], [10 min], [warning],
  [`LM2HighCpuUsage`], [CPU über 1 min > 85 %], [1 min], [warning],
  [`LM2HighMemoryUsage`], [RAM belegt > 85 %], [5 min], [warning],
  [`LM2NodeDown`], [`up{job="lm2-node"} < 1`], [1 min], [critical],
  [`LM2RootFilesystemLow`], [`/` frei < 15 %], [10 min], [warning],
)

*Alarmnachricht* nach der Folie «gute Alarmnachricht»:

#table(columns: (30%, 1fr), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Folie*], [*In unserer Nachricht*]),
  [Status + Alertname (was)], [`FIRING` / `RESOLVED` · `ZeiterfassungDown`, dazu `Was:` mit der Zusammenfassung],
  [System + Umgebung (wo)], [`Wo: zeiterfassung auf LM2, Umgebung dmz`],
  [Start + Dauer (seit wann)], [`Seit:` (Firing) bzw. `Behoben:` (Resolved). Die Dauer steht nicht explizit drin, sie ergibt sich aus den beiden Zeiten],
  [Wert + Schwelle (wie schlimm)], [`Messwert: 0 (Schwelle up = 0)`],
  [Priorität], [`Priorität critical` aus dem Label `severity`],
  [Nächster Schritt], [`Nächster Schritt:` aus der Annotation `description`],
  [Dashboard + Runbook], [Links `Runbook` (GitHub, `monitoring/runbooks/`) und `Dashboard` (Grafana LM2)],
  [Keine Tokens, Passwörter, Personendaten], [Template nutzt nur Labels und Annotationen, keine Secrets],
)

#shot("42_grafana_contact_points_maskiert.png", [Contact Points: `Mattermost alerts` (Webhook, URL verborgen), von 2 Policies genutzt, provisioniert], x0: 320, x1: 1580, y0: 60, y1: 480, w: 85%)

#shot("43_grafana_notification_policies.png", [Policy-Baum: Default Policy plus Child Policy `environment = dmz`, `team = saii`], x0: 320, x1: 1580, y0: 60, y1: 440, w: 95%)

#shot("40_grafana_alert_rules_saii.png", [Alert Rules im Ordner SAII: 8 provisionierte Regeln, alle Normal], x0: 320, x1: 1580, y0: 370, y1: 890, w: 85%)

== 5 Funktionstest P1: Zeiterfassung down

Fehler: Container der Zeiterfassung gestoppt, Runbook `zeiterfassung-down` abgearbeitet, Container wieder gestartet. Ziel: Service down → Firing → Recovery → Resolved in `alerts`.

#table(columns: (auto, 1fr, auto), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Zeit*], [*Ereignis*], [*Quelle*]),
  [10:57:32], [*Fehler:* `docker stop zeiterfassung`], [Run-Log],
  [10:57:55], [`ZeiterfassungDown` Pending (A = 0)], [Grafana-History],
  [10:58:55], [Alerting (StartsAt 10:58:50)], [Grafana-History],
  [10:59:25], [*FIRING ZeiterfassungDown* in Mattermost], [Mattermost],
  [10:59:28], [*FIRING ZeiterfassungUnhealthy* (die `/health`-Probe schlägt auch fehl, erwartet)], [Mattermost],
  [10:59:37], [Runbook: `docker compose ps -a` → `Exited (0) 2 minutes ago`, Logs → `Handling signal: term`, `curl /health` → `000`. Massnahme: `docker compose up -d zeiterfassung`], [Runbook-Ausgabe],
  [10:59:55], [Grafana Normal (EndsAt 10:59:50), *Recovery*], [Grafana-History],
  [10:59:58], [Kontrolle: `/health` 200, `Up 20 seconds (healthy)`], [Runbook-Ausgabe],
  [11:04:25], [*RESOLVED ZeiterfassungDown* in Mattermost], [Mattermost],
  [11:04:28], [*RESOLVED ZeiterfassungUnhealthy* in Mattermost], [Mattermost],
)

Erkennung: 1 min 53 s vom Stopp bis zur Nachricht (Scrape 15 s + `for: 1m` + Group wait 30 s). Resolved kam 4 min 48 s nach dem Fix um 10:59:37 (4 min 30 s nach Grafana Normal um 10:59:55), weil das Group interval von 5 min die Resolved-Nachricht zurückhält.

#block(breakable: false)[
Nachricht wie empfangen (Links durch `<URL>` ersetzt):

```text
:red_circle: **FIRING** · **ZeiterfassungDown** · Priorität critical
**Was:** Zeiterfassung ist nicht erreichbar
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 10:58:50
**Messwert:** 0 (Schwelle up = 0)
**Nächster Schritt:** Prometheus erreicht /metrics der Zeiterfassung seit mindestens einer Minute nicht.
  Personen können nicht stempeln. Container prüfen und neu starten.
[Runbook](<URL>) · [Dashboard](<URL>)

:large_green_circle: **RESOLVED** · **ZeiterfassungDown** · Priorität critical
**Was:** Zeiterfassung ist nicht erreichbar
**Wo:** zeiterfassung auf LM2, Umgebung dmz
**Seit:** 04.12.2026 10:59:50 · **behoben:** 04.12.2026 10:59:50
**Messwert:** 1 (Schwelle up = 0)
…
```
]

#shot("10_p1_mattermost_firing_resolved.png", [P1 in `alerts`: Firing von `ZeiterfassungDown` und `ZeiterfassungUnhealthy` um 10:59, Resolved um 11:04], x0: 290, x1: 1555, y0: 515, y1: 1265, ph: 1400, w: 78%)

#shot("11_p1_grafana_zeiterfassungdown_history.png", [Grafana, `ZeiterfassungDown` → History: Pending 10:57:55, Alerting 10:58:55, Normal 10:59:55], x0: 320, x1: 1580, y0: 60, y1: 640, w: 72%)

== 6 Erkenntnisse und Abweichungen

- *«Seit» in den P1-Resolved-Nachrichten ist falsch.* Grafana setzt den Startzeitpunkt beim Auflösen neu, darum steht dort «Seit 10:59:50 · behoben 10:59:50» statt Seit 10:58:50. Das Template haben wir um 11:05 korrigiert: Resolved zeigt nur noch `Behoben:`. Die späteren Läufe (CPU, Incident) zeigen die korrigierte Form.
- *Resolved kommt bis zu 5 min später* als die Recovery (Group interval 5 min). Für die Kurswerte gewollt, das Runbook sagt es jetzt ausdrücklich.
- `ZeiterfassungUnhealthy` feuert bei gestopptem Container mit. Zwei Nachrichten für eine Ursache, aber beide richtig.
- Webhook statt Slack-Integration wie in der Demo: Grafana 12 erlaubt einen eigenen JSON-Payload, so können wir die Nachricht auf Deutsch und nach der Folie aufbauen.
- Die Webhook-URL ist in Grafana kein geschütztes Feld, Grafana-Admins können sie sehen. Für den Kurs akzeptiert, in den Härtungsnotizen offen.
- Gepinnte Patch-Versionen (Mattermost 12.1.1, PostgreSQL 17.12) statt `latest`. Mattermost hat kein SMTP, es verschickt keine E-Mails.
