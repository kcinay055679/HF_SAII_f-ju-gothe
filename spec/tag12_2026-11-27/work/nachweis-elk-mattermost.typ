// Compile from the repo root: typst compile --root . spec/tag12_2026-11-27/work/nachweis-elk-mattermost.typ …
#set page(paper: "a4", margin: (x: 1.4cm, y: 1.2cm), footer: context align(right, text(size: 8pt, fill: luma(110))[Seite #counter(page).display() / #counter(page).final().first()]))
#set text(font: ("Liberation Sans", "Arial"), size: 10pt, lang: "de")
#set par(leading: 0.5em, spacing: 0.7em)
#show heading.where(level: 2): set text(size: 11.5pt)
#show heading: set block(above: 1em, below: 0.45em)
#show raw.where(block: true): set text(size: 8pt)
#show raw.where(block: true): block.with(fill: luma(245), inset: 6pt, radius: 2pt, width: 100%)
#let dir = "/abgaben/tag12_2026-11-27/nachweise/"
#let shot(file, caption, w: 100%) = figure(image(dir + file, width: w), caption: caption, supplement: [Bild])
#let tbl(..args) = table(inset: 4pt, stroke: 0.4pt + luma(170), ..args)

#grid(columns: (1fr, auto),
  text(size: 15pt, weight: "bold")[Nachweis ELK → Mattermost],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 12]),
)
#v(-0.3em)
Kibana auf LM2 (ELK 9.5.7, Compose-Projekt `saii-elk`) prüft die SSH-Logs von LM2 mit einer Regel und meldet Häufungen von Fehlversuchen über einen Webhook-Connector in den Mattermost-Kanal `alerts` (Team `SAII`, Mattermost auf LM2, Port 8065). Alles ist als Code im App-Repo `SAII_Zeiterfassung` abgelegt (`logging/setup-kibana-alerting.sh`, gestartet mit `make elk-alerting`, Runbook `monitoring/runbooks/lm2-ssh-failed-logins.md`). Umgesetzt und getestet am 04.12.2026, alle Zeiten in Schweizer Zeit.

== Abgabecheckliste

#tbl(columns: (30%, 1fr, auto),
  table.header([*Punkt*], [*Nachweis*], [*Bild*]),
  [Doku recherchiert], [Kibana-Regeln, Elasticsearch-Query-Regel, Webhook-Connector, Lizenz (Abschnitt 1)], [7],
  [Regel ≥ 3 Fehlversuche in 5 min], [`LM2 SSH-Fehlversuche`, Typ Elasticsearch query, gruppiert nach Quell-IP (Abschnitt 2)], [4, 6],
  [Connector ohne Secret], [`saii-mattermost`, Webhook POST, URL verborgen (Abschnitt 3)], [1],
  [Meldung mit Host, Person, Quell-IP, Zeit, Runbook], [Firing-Meldung in `alerts` (Abschnitt 3, 4)], [2],
  [Fehlversuche kontrolliert ausgelöst], [4 falsche Passwörter für `saii-angreifer` um 11:11 (Abschnitt 4)], [3],
  [Alarm und Recovery], [Firing 11:12:24, Resolved 11:17:24 in Mattermost], [2, 5],
  [Suchbeleg], [Kibana Discover, 4 Treffer], [3],
)

== 1. Recherche

Gelesene Elastic-Dokumentation (Stand 04.12.2026):
- «Create and manage rules»: #link("https://www.elastic.co/docs/explore-analyze/alerting/alerts/create-manage-rules")
- «Elasticsearch query»-Regel: #link("https://www.elastic.co/docs/explore-analyze/alerting/alerts/rule-type-es-query")
- «Rule action variables»: #link("https://www.elastic.co/docs/explore-analyze/alerting/alerts/rule-action-variables")
- «Webhook connector»: #link("https://www.elastic.co/docs/reference/kibana/connectors-kibana/webhook-action-type")
- «Alerting setup» (Voraussetzungen, Encryption Key): #link("https://www.elastic.co/docs/explore-analyze/alerting/alerts/alerting-setup")
- Elastic Subscriptions (Funktionen pro Lizenzstufe): #link("https://www.elastic.co/subscriptions")

Was wir daraus mitnehmen:
- *Regeltyp:* Die Regel «Elasticsearch query» (`.es-query`) führt in einem festen Intervall eine Suche über ein Zeitfenster aus und vergleicht die Trefferzahl mit einer Schwelle. Mit «group by» entsteht pro Wert eines Felds (bei uns `source.ip`) ein eigener Alert. Passt genau auf «≥ 3 Fehlversuche derselben Quelle in 5 Minuten».
- *Connector vs. Rule Action:* Der *Connector* sagt, *wohin und wie* zugestellt wird (Webhook, URL, Methode, Header), einmal angelegt und von mehreren Regeln genutzt. Die *Action* gehört zur Regel und sagt, *wann und was* gesendet wird: Action Group, Häufigkeit und Nachrichtentext mit Variablen wie `{{context.value}}`, `{{context.hits}}`, `{{context.link}}`.
- *Action Groups:* Die Query-Regel kennt die Gruppe «query matched» (Schwelle erreicht, bei uns Firing) und «recovered» (Alert nicht mehr aktiv, bei uns Resolved). Wir senden mit «On status changes» je eine Nachricht beim Wechsel, nicht bei jeder Ausführung.
- *Voraussetzungen:* Alerting braucht in Kibana einen festen `xpack.encryptedSavedObjects.encryptionKey`. Ohne ihn antwortete `/api/actions/connector_types` mit HTTP 500. Der Key liegt bei uns in `logging/.env` (Modus 600).
- *Lizenz:* Kibana 9.5.7 meldet die nötige Lizenz pro Connector-Typ über `GET /api/actions/connector_types` (`minimum_license_required`, abgefragt am 04.12. auf LM2): `.webhook` gold, `.slack` gold, `.index` basic, `.server-log` basic. Unser ELK lief mit der Basic-Lizenz, Webhook und Slack waren also nicht nutzbar. Wir haben die 30-Tage-Trial gestartet: aktiv seit 04.12.2026 10:55, *läuft am 03.01.2027 10:55 ab* (Bild 7). Das ist vor der Abnahme am 09.01.2027, und eine Trial lässt sich auf demselben Cluster nicht neu starten. *Risiko akzeptiert für Tag 12*, Massnahme geplant: vor der Abnahme dieselbe Prüfung als Grafana-Regel auf einer Elasticsearch-Datenquelle (funktioniert mit Basic), Versand über den bestehenden Grafana-Contact-Point nach Mattermost.

== 2. Erkennung: Regel

#tbl(columns: (28%, 1fr),
  table.header([*Einstellung*], [*Wert*]),
  [Name / ID], [`LM2 SSH-Fehlversuche` / `saii-ssh-failed-logins`, Tags `saii, mattermost`],
  [Regeltyp], [Elasticsearch query (`.es-query`), Zeitfeld `@timestamp`],
  [Index], [`logs-lm2-system-*` (Systemlogs von LM2, inkl. `auth.log`)],
  [Abfrage], [`event.action:"ssh-login" AND event.outcome:"failure"`],
  [Schwelle], [Anzahl `> 2`, also ≥ 3 Treffer],
  [Zeitfenster], [letzte 5 Minuten],
  [Prüfintervall], [jede Minute],
  [Gruppierung], [top 10 nach `source.ip`, ein Alert pro Quell-IP],
  [Aktionen], [Connector `saii-mattermost`: «query matched» → Firing-Text, «recovered» → Resolved-Text, beide «On status changes»],
)

Die Felder `event.action`, `event.outcome`, `user.name` und `source.ip` setzt Logstash beim Zerlegen der `sshd`-Zeilen aus `auth.log` (seit Tag 11).

*Zweite ELK-Regel* (UC-D, gleicher Aufbau): `Zeiterfassung Serverfehler (ELK)` auf `logs-zeiterfassung-*`, Abfrage `service.name:"zeiterfassung" AND http.response.status_code:>=500`, Schwelle ≥ 5 in 5 Minuten, gruppiert nach `url.path`. Im Incident-Test (P3) meldete sie den Fehler 53 s nach dem Auslösen und war damit unser schnellster Alarm. Details im Incident Report.

== 3. Benachrichtigung: Connector und Meldung

Connector `saii-mattermost` (Name «Mattermost alerts», Typ Webhook): Methode POST, keine Authentifizierung, Header `Content-Type: application/json`, URL = Incoming Webhook `saii-alerts` von Mattermost. Die URL ist das Secret (wer sie kennt, kann in `alerts` posten). Sie steht in keinem Bild, keinem Repo und keinem Runbook. Im Export ist sie als `http://192.168.120.60:8065/…/<REDACTED>` gekürzt, im Bild durch «Webhook-URL verborgen (Secret)» ersetzt. Test am 04.12. um 10:56:28 über `_execute`: Status `ok`, Nachricht kam als Bot «Kibana» in `alerts` an.

#shot("31_kibana_connector_saii_mattermost_maskiert.png", [Connector `saii-mattermost`: Webhook, POST, URL maskiert, keine Authentifizierung, Header], w: 62%)

Was die Meldung enthält, abgebildet auf den Auftrag:

#tbl(columns: (22%, 32%, 1fr),
  table.header([*Auftrag*], [*Feld in der Meldung*], [*Quelle (Variable)*]),
  [Host], [`Host li264-vmLM2`, dazu «Wo: LM2, Umgebung dmz»], [`_source.host.name` je Treffer],
  [Benutzer], [`Person saii-angreifer`], [`_source.user.name` (Login-Name aus `sshd`)],
  [Quell-IP], [`Quell-IP 192.168.110.70`, «Gruppe (source.ip)»], [`_source.source.ip`, `alert.id`],
  [Zeit], [«Zeit» der Regelausführung und Zeit pro Treffer, Schweizer Zeit], [`context.date`, `_source.@timestamp` mit `FormatDate … Europe/Zurich`],
  [Runbook-Link], [«Runbook» → `lm2-ssh-failed-logins.md` auf GitHub, dazu «Kibana» → Discover], [fester Link, `context.link`],
  [Zusätzlich], [Status, Regelname, Priorität, Anzahl und Schwelle, nächster Schritt], [`context.value`],
)

== 4. Nachweis: kontrollierte Fehlversuche (P2)

Vom Laptop aus vier SSH-Logins auf LM2 als nicht existierender Benutzer `saii-angreifer`, mit falschem Passwort, 2 s Abstand (`ssh -o PubkeyAuthentication=no -o NumberOfPasswordPrompts=1 …`). Der Weg geht über den Tailscale-Subnet-Router auf KL1, deshalb sieht LM2 als Quelle 192.168.110.70 (KL1), wie bei einem Login direkt von KL1. Start und Ende sind im Journal von LM2 mit `logger -t tag12-p2` markiert.

#block(breakable: false)[#tbl(columns: (auto, 1fr, auto),
  table.header([*Zeit*], [*Ereignis*], [*Beleg*]),
  [11:11:21], [Start (Marke `tag12-p2`)], [Journal],
  [11:11:23, :28, :35, :39], [4 × `Failed password for invalid user saii-angreifer from 192.168.110.70`], [Bild 3],
  [11:12:21], [Regelausführung: 4 Treffer für 192.168.110.70, Alert aktiv], [Bild 4],
  [*11:12:24*], [*FIRING LM2 SSH-Fehlversuche* in Mattermost, 63 s nach dem ersten Fehlversuch], [Bild 2],
  [11:12:38], [Runbook: dieselbe IP hat 5 erfolgreiche `vmadmin`-Logins (unsere Schlüssel-Logins) und 4 Fehlversuche für `saii-angreifer`, Quelle KL1/Tailscale = eigener Test → keine Sperre, dokumentiert], [Runbook-Ausgabe],
  [11:17:22], [Regelausführung ohne Gruppe über der Schwelle (5 min nach dem letzten Fehlversuch)], [Bild 5],
  [*11:17:24*], [*RESOLVED LM2 SSH-Fehlversuche* in Mattermost], [Bild 2],
)]

Meldungen wie empfangen (Links als `<URL>`, Treffer gekürzt):

```text
:red_circle: **FIRING** · **LM2 SSH-Fehlversuche** · Priorität warning
**Was:** mindestens 3 fehlgeschlagene SSH-Logins derselben Quell-IP auf LM2 in 5 Minuten
**Wo:** LM2, Umgebung dmz
**Gruppe (source.ip):**  · **Anzahl:** 4 in 5 Minuten (Schwelle ≥ 3)
**Zeit:** 04.12.2026 11:12:21
**Treffer:**
- 04.12.2026 11:11:39 · Host li264-vmLM2 · Person saii-angreifer · Quell-IP 192.168.110.70
- … (3 weitere, 11:11:35, 11:11:28, 11:11:23)
**Nächster Schritt:** Runbook abarbeiten. [Runbook](<URL>) · [Kibana](<URL>)

:large_green_circle: **RESOLVED** · **LM2 SSH-Fehlversuche**
**Gruppe (source.ip):** 192.168.110.70 · keine Häufung mehr in den letzten 5 Minuten
**Zeit:** 04.12.2026 11:17:22
[Runbook](<URL>)
```

#shot("14_p2_mattermost_ssh_firing_recovered.png", [Kanal `alerts`: oben Grafana-Meldungen aus P1, unten Kibana FIRING (11:12) mit Host, Person, Quell-IP und Zeit je Treffer, RESOLVED (11:17)], w: 74%)

#shot("12_p2_kibana_discover_ssh_fehlversuche.png", [Suchbeleg in Discover: `event.action: "ssh-login" and event.outcome: "failure" and source.ip: *`, 11:05–11:20, 4 Treffer])

#grid(columns: (1fr, 1fr), gutter: 8pt,
  shot("13_p2_kibana_rule_ssh_active.png", [Regel während des Alarms: Active, 1 aktiver Alert seit 11:12:21, zwei Aktionen auf «Mattermost alerts»]),
  shot("15_p2_kibana_rule_ssh_verlauf.png", [Regel nach der Recovery: Ok, 0 aktiv, Ausführungen jede Minute erfolgreich]),
)

#grid(columns: (1fr, 1fr), gutter: 8pt,
  shot("30_kibana_regeln.png", [Beide ELK-Regeln aktiviert, letzte Ausführung erfolgreich]),
  shot("34_kibana_trial_lizenz.png", [Trial-Lizenz aktiv bis 03.01.2027 10:55 CET]),
)

== 5. Erkenntnisse und Abweichungen

- *Leeres Feld «Gruppe» in der Firing-Meldung von P2.* `{{context.group}}` bleibt bei der Query-Regel in Kibana 9.5.7 leer, die Quell-IP stand nur in den Treffern. Behoben mit `{{alert.id}}` (Commit `ec76d07`), die Recovered-Meldung von P2 und die Meldungen im Incident-Test P3 zeigen den Wert (`/stamp`, `/board`, `/health`).
- *Parser-Fehler in Logstash.* Unser eigenes `sudo grep "Failed password" /var/log/auth.log` während P2 erzeugte eine sudo-Logzeile mit «Failed password», die Logstash ebenfalls als `ssh-login`/`failure` markierte (2 Dokumente ohne `source.ip`). Sie zählten nicht für den Alarm (keine Gruppe), standen aber in Discover. Behoben in `20-ssh-auth.conf`: Fehlversuch nur, wenn der Grok-Filter eine Quell-IP findet (`ec76d07`, Logstash um 11:20 neu gestartet). Die zwei alten Dokumente bleiben falsch markiert, darum filtert der Suchbeleg zusätzlich auf `source.ip: *`.
- *Webhook-URL in Kibana lesbar.* In Kibana 9.5.7 steht die URL beim Webhook-Connector in der Konfiguration (`config.url`), verschlüsselt werden nur Benutzer und Passwort. Unser erster Versuch, die URL als Secret zu übergeben, scheiterte mit HTTP 400. Da Kibana bei uns ohne Login läuft (Security aus, Kurs-Setup), kann jeder mit Zugang zu Port 5601 die URL lesen. In Grafana ist die Webhook-URL ebenfalls kein geschütztes Feld.
- *P2 vom Laptop statt aus einer Shell auf KL1:* Tailscale-SSH auf KL1 verlangte eine Browser-Bestätigung. Die Quell-IP ist trotzdem 192.168.110.70, der Nachweis ist gleichwertig.

#tbl(columns: (32%, 1fr),
  table.header([*Risiko*], [*Massnahme*]),
  [Trial-Lizenz endet 03.01.2027, vor der Abnahme], [Grafana-Regel auf Elasticsearch-Datenquelle für SSH-Fehlversuche und 5xx vor der Abnahme, dann Kibana-Regeln abschalten],
  [Webhook-URL lesbar in Kibana und für Grafana-Admins], [Kibana-Security einschalten oder Port 5601 auf die Admin-Zone beschränken. Bei Verdacht Webhook rotieren (`saii-alerts` löschen, `setup-mattermost.sh`, Grafana neu erstellen, `make elk-alerting`), Ablauf im README],
  [Alarm erst nach ≤ 1 min + Ingest (63 s im Test)], [für SSH-Brute-Force ausreichend, Sperre bleibt ein manueller Runbook-Schritt],
  [Links in der Meldung (Runbook auf GitHub, Kibana auf 192.168.120.60) nur aus dem Tailnet / lan0 erreichbar], [für den Betrieb aus lan0 ok, bei der Abnahme beachten],
)
