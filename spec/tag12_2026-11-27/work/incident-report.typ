#set page(paper: "a4", margin: (x: 1.4cm, y: 1.2cm), footer: context align(right, text(size: 8pt, fill: luma(110))[Seite #counter(page).display() / #counter(page).final().first()]))
#set text(font: ("Liberation Sans", "Arial"), size: 10pt, lang: "de")
#set par(leading: 0.5em, spacing: 0.7em)
#show heading.where(level: 2): set text(size: 11.5pt)
#show heading: set block(above: 1em, below: 0.45em)
#show table: it => block(breakable: false, it)
#let dir = "/abgaben/tag12_2026-11-27/nachweise/"
#let shot(file, caption, w: 100%) = figure(image(dir + file, width: w), caption: caption, supplement: [Bild])
#let tab(..args) = table(inset: 4pt, stroke: 0.4pt + luma(170), ..args)

#grid(columns: (1fr, auto),
  text(size: 15pt, weight: "bold")[Incident Report INC-2026-12-04-01],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 12]),
)
#v(-0.3em)
Zeiterfassung auf LM2 schreibgeschützt: Stempeln fällt aus. Zeiten in Schweizer Zeit (CET).

#tab(columns: (24%, 1fr),
  [*Incident-ID*], [INC-2026-12-04-01 (Probelauf P3 aus Tag 12)],
  [*Datum*], [Freitag, 04.12.2026],
  [*Dauer*], [Störung 1 min 52 s (11:24:57 bis 11:26:49). Alarme offen bis 11:36:06, das letzte Resolved kam 9 min 17 s nach Fehlerbeginn],
  [*Schweregrad*], [Hoch (Alarm `ZeiterfassungUnhealthy` mit Priorität critical): keine Person konnte stempeln, das Status board war ausgefallen],
  [*Betroffener Service*], [Zeiterfassung (Container `zeiterfassung`, Image `zeiterfassung:1.5`) auf LM2, Umgebung dmz],
  [*Art*], [*Kontrollierter Incident.* Wir haben den Fehler absichtlich ausgelöst, um die neue Alarmierung nach Mattermost zu prüfen. Es ist derselbe Fehler wie in der Root-Cause-Zeitleiste von Tag 11, damit sich die Erkennung vorher und nachher vergleichen lässt. Betroffen war nur die Test-Person «Test Monitoring»],
  [*Status*], [*Geschlossen.* Ursache behoben, alle Alarme resolved, Verbesserungen unten erfasst],
)

== Symptom

Ein Testskript auf LM2 setzte ab 11:22:57 jede Sekunde einen Stamp für die Test-Person «Test Monitoring» (abwechselnd EIN und AUS) und rief das Status board ab. Ab 11:24:58 sah der Betrieb:

- *Stempeln schlägt fehl:* jedes `POST /stamp` antwortet 500, es wird kein Stamp gespeichert.
- *Status board fällt aus:* `GET /board` antwortet ebenfalls 500, obwohl es nur liest.
- *Health-Check rot:* `/health` antwortet 503, Docker markiert den Container als `unhealthy`. Der Container läuft aber weiter und `/metrics` antwortet, darum bleibt `ZeiterfassungDown` stumm.
- *Mattermost:* im Kanal `alerts` erscheinen zuerst drei Kibana-Alarme «Zeiterfassung Serverfehler (ELK)», danach `ZeiterfassungUnhealthy`.

*Auswirkung:* zwischen 11:24:58 und 11:26:49 108 fehlgeschlagene Stamps, 108 fehlgeschlagene Abrufe des Status boards und 17 fehlgeschlagene Health-Checks (233 Antworten ≥ 500 in Elasticsearch). Im echten Betrieb hätte in dieser Zeit keine Person ein- oder ausstempeln können. Daten gingen keine verloren, die SQLite-Datenbank blieb unverändert.

== Zeitlinie

#let t0 = 11 * 3600 + 22 * 60
#let span = 15 * 60
#let lw = 3.4cm
#let pw = 14.2cm
#let sec(h, m, s) = h * 3600 + m * 60 + s - t0
#let xp(t) = pw * (t / span)
#let lane(label, from, to, fill, note: none) = grid(columns: (lw, pw),
  align(horizon, text(size: 8pt, label)),
  box(width: pw, height: 0.55cm, {
    place(dx: 0pt, dy: 0.27cm, line(length: pw, stroke: 0.3pt + luma(200)))
    place(dx: xp(from), dy: 0.08cm, rect(width: xp(to) - xp(from), height: 0.39cm, fill: fill, stroke: none))
    if note != none { place(dx: xp(from) + 2pt, dy: 0.13cm, text(size: 7pt, fill: white, weight: "bold", note)) }
  }),
)

#block(breakable: false, {
  lane([Testlast], sec(11, 22, 57), sec(11, 35, 50), luma(170), note: [1 Stamp + 1 `/board` pro Sekunde])
  lane([*Störung* (`/data` 555)], sec(11, 24, 57), sec(11, 26, 49), rgb("#c0392b"), note: [1:52])
  lane([Kibana 5xx (ELK)], sec(11, 25, 50), sec(11, 31, 50), rgb("#d35400"), note: [Firing → Resolved])
  lane([Grafana Unhealthy], sec(11, 26, 38), sec(11, 31, 38), rgb("#8e44ad"), note: [Firing → Resolved])
  lane([Grafana HighErrorRate], sec(11, 31, 6), sec(11, 36, 6), rgb("#2c3e50"), note: [Firing → Resolved])
  grid(columns: (lw, pw), [], box(width: pw, height: 0.5cm, {
    place(dx: 0pt, dy: 0pt, line(length: pw, stroke: 0.5pt))
    for i in range(0, 16) {
      place(dx: xp(i * 60), dy: 0pt, line(start: (0pt, 0pt), end: (0pt, 3pt), stroke: 0.5pt))
      if calc.rem(i, 2) == 0 { place(dx: xp(i * 60) - 0.4cm, dy: 0.12cm, box(width: 0.8cm, align(center, text(size: 7pt)[11:#str(22 + i)]))) }
    }
  }))
  text(size: 8pt, fill: luma(90))[Balken = Zeitraum von der Firing- bis zur Resolved-Nachricht in Mattermost. Der rote Balken ist die eigentliche Störung.]
})

#tab(columns: (auto, 20%, 1fr),
  table.header([*Zeit*], [*Quelle*], [*Ereignis*]),
  [11:22:57], [Testskript], [Testlast startet, alle Stamps antworten 201],
  [11:24:57], [Systemlog (Kibana)], [*Fehler ausgelöst:* `chmod 555 /data` als root im Container, Marker `tag12-p3 … P3 FAULT START`],
  [11:24:58], [App-Log (Kibana)], [*Detection in den Logs:* erste 500 auf `/stamp` und `/board`, erste 503 auf `/health`, `attempt to write a readonly database`],
  [11:25:08], [Grafana], [`ZeiterfassungUnhealthy` pending (`probe_success` = 0)],
  [11:25:36], [Grafana], [`ZeiterfassungHighErrorRate` pending (5xx-Quote 18.4 %)],
  [≈ 11:25:45], [Docker], [Container `unhealthy` nach drei fehlgeschlagenen Health-Checks (geschätzt, um 11:26:49 bestätigt)],
  [11:25:50], [Mattermost], [*Firing 1:* drei Nachrichten «Zeiterfassung Serverfehler (ELK)», je eine für `/board` (40), `/stamp` (40) und `/health` (6) in 5 Minuten. 53 s nach Fehlerbeginn],
  [11:26:08], [Grafana], [`ZeiterfassungUnhealthy` alerting],
  [11:26:38], [Mattermost], [*Firing 2:* `ZeiterfassungUnhealthy`, Priorität critical. 1 min 41 s nach Fehlerbeginn],
  [11:26:49], [Runbook], [*Reaktion:* Runbook `zeiterfassung-unhealthy` gestartet (Marker `P3 REACTION`). Container `unhealthy`, `/health` 503 mit `Permission denied: '/data/.health-…'`, Log `readonly database`, `/data` hat Modus 555],
  [11:26:49], [Runbook], [*Recovery:* `chmod 755 /data` (Marker `P3 FIX`), letzte 503 um 11:26:49.38, danach antworten die Stamps wieder 201],
  [11:27:01], [Docker], [Container wieder `healthy`],
  [11:27:08], [Grafana], [`ZeiterfassungUnhealthy` normal],
  [11:27:09], [Runbook], [Kontrolle: `755 appuser`, `/health` 200, Stamps 201],
  [11:30:36], [Grafana], [`ZeiterfassungHighErrorRate` alerting, *4 min nach der Behebung*: die 5-Minuten-Rate enthält noch die alten Fehler (24.7 %)],
  [11:31:06], [Mattermost], [*Firing 3:* `ZeiterfassungHighErrorRate` (Messwert 14.12 %)],
  [11:31:38], [Mattermost], [*Resolved:* `ZeiterfassungUnhealthy` (behoben 11:27:00, Nachricht erst nach dem Gruppenintervall von 5 min)],
  [11:31:50], [Mattermost], [*Resolved:* «Zeiterfassung Serverfehler (ELK)» für `/board`, `/health`, `/stamp`],
  [11:35:50], [Testskript], [Testlast endet],
  [11:36:06], [Mattermost], [*Resolved:* `ZeiterfassungHighErrorRate` (behoben 11:31:30). Incident geschlossen],
)

== Belege

#tab(columns: (24%, 1fr),
  [*Mattermost*], [Bild 1 und 2: alle Firing- und Resolved-Nachrichten im Kanal `alerts`. Alle Posts als Text: `60_mattermost_alerts_alle_posts.txt`],
  [*Logsuche*], [Bild 3: Kibana Discover `service.name: "zeiterfassung" and http.response.status_code >= 500`, 233 Treffer zwischen 11:24:58 und 11:26:49. Bild 4: Ursache im App-Log und die Marker `tag12-p3` im Systemlog],
  [*Dashboard*], [Bild 5: Panel «Zeiterfassung Fehlerquote 5xx», Spitze 47.8 % um 11:27, zurück auf 0 um ≈ 11:31:45. Bild 6: Zustandsverlauf von `ZeiterfassungHighErrorRate` (der Verlauf von `ZeiterfassungUnhealthy` liegt als `26_p3_grafana_zeiterfassungunhealthy_history.png` bei)],
  [*Containerstatus*], [Ausgabe des Runbooks (`24_p3_runbook_ausgabe.txt`), Auszug unten],
)

#grid(columns: (1fr, 1fr), gutter: 0.4cm,
  shot("20_p3_mattermost_kibana_5xx_firing.png", [Mattermost: drei Kibana-Alarme um 11:25, einer pro Pfad]),
  shot("21_p3_mattermost_grafana_firing_resolved.png", [Mattermost: Unhealthy und HighErrorRate Firing, danach alle Resolved]),
  shot("22_p3_kibana_discover_5xx.png", [Kibana: alle 5xx der Zeiterfassung, 233 Treffer]),
  shot("23_p3_kibana_discover_ursache.png", [Kibana: `readonly database`, `Permission denied` und die Marker REACTION und FIX]),
  shot("25_p3_grafana_fehlerquote_5xx.png", [Grafana: 5xx-Quote im 5-Minuten-Fenster, sinkt erst um 11:31 auf 0]),
  shot("27_p3_grafana_higherrorrate_history.png", [Grafana: Verlauf `ZeiterfassungHighErrorRate`, pending 11:25:36, alerting 11:30:36, normal 11:31:36]),
)

#block(breakable: false)[
Containerstatus und Prüfschritte aus dem Runbook (gekürzt, Container-Logs in UTC):

#text(size: 8pt)[```
### 11:26:49 1. docker compose ps zeiterfassung
zeiterfassung   Up 27 minutes (unhealthy)
### 11:26:49 2. curl /health
{"error":"[Errno 13] Permission denied: '/data/.health-bkj027hp'","pod":"6b781dd042b7","status":"unhealthy"}  HTTP 503
### 11:26:49 3. Logs (Fehlerzeilen)
[2026-12-04 10:26:48,834] ERROR in app: Exception on /board [GET]
sqlite3.OperationalError: attempt to write a readonly database
[2026-12-04 10:26:49,381] WARNING in app: health check failed: [Errno 13] Permission denied: '/data/.health-bkj027hp'
### 11:26:49 4. /data Rechte und Platz
555 appuser            /dev/sda2  63G  14G  48G  22% /
### 11:26:49 Massnahme: chmod 755 /data
### 11:27:09 Kontrolle
755 appuser
{"pod":"6b781dd042b7","status":"healthy","version":"1.5"}  HTTP 200
zeiterfassung   Up 27 minutes (healthy)
2026-12-04 11:27:09 CET stamp 201
```]
]

== Root Cause

*Technische Ursache:* Das Datenverzeichnis `/data` im Container hatte Modus 555 statt 755 und war damit für den App-Benutzer `appuser` (UID 10001) nicht mehr beschreibbar. Ausgelöst wurde das absichtlich mit `chmod 555 /data` als root im Container.

*Begründung:*
- In `/data` liegt die SQLite-Datenbank. Ohne Schreibrecht scheitert jeder Stamp mit `sqlite3.OperationalError: attempt to write a readonly database` (Bild 4, Runbook-Ausgabe).
- Auch das Status board fällt aus, obwohl es nur liest: jede Datenbankverbindung setzt `PRAGMA journal_mode = WAL` und führt das Schema-Skript aus (`connect()` in `app/store.py`), und beides braucht Schreibzugriff auf `/data`.
- `/health` legt zur Prüfung eine Datei in `/data` an und scheitert mit `Permission denied`, darum 503 und `unhealthy`.
- Zeitlicher Zusammenhang: Der Marker `FAULT START` (11:24:57) und der erste Fehler (11:24:58) liegen 1 s auseinander. Nach `chmod 755 /data` (11:26:49) kam keine einzige 5xx-Antwort mehr. Platz war genug vorhanden (22 % belegt).

*Warum `ZeiterfassungDown` nicht auslöste:* Die Regel prüft nur `up`, also ob Prometheus `/metrics` abfragen kann. `/metrics` braucht `/data` nicht und lief weiter. Das war schon an Tag 11 so und ist der Grund für die neue Regel `ZeiterfassungUnhealthy`.

== Runbook

Abgearbeitet wurde `monitoring/runbooks/zeiterfassung-unhealthy.md` (neu an Tag 12). Die Prüfschritte lagen als vorbereitete Befehlsfolge bereit, darum zeigt die Ausgabe für alle Schritte dieselbe Sekunde. Für die 5xx-Alarme gilt seit dem Incident das überarbeitete Runbook `zeiterfassung-errors.md` (siehe Verbesserung), das bei einem 503 auf `/health` auf dieses Runbook verweist.

#tab(columns: (24%, 1fr, 30%),
  table.header([*Teil*], [*Was das Runbook verlangt*], [*Ergebnis in P3*]),
  [*Prüfschritte*], [1\. `docker compose ps zeiterfassung` \ 2\. `curl localhost:8080/health`, ein 503 nennt die Ursache \ 3\. Logs lesen (`docker compose logs` oder Kibana-Suche `zeiterfassung-fehler`) \ 4\. `stat -c '%a %U' /data` (erwartet `755 appuser`) und `df -h /` \ 5\. Bei vollem Dateisystem zuerst `LM2RootFilesystemLow`], [`unhealthy` \ 503, `Permission denied` \ `readonly database` \ `555 appuser`, 22 % belegt \ nicht nötig],
  [*Sichere Massnahme*], [Ursprüngliche Rechte wiederherstellen: `docker exec -u 0 zeiterfassung chmod 755 /data`. Das Volume `zeiterfassung-data` nie löschen. Nur wenn keine Ursache erkennbar ist: `docker compose restart zeiterfassung`. Test-Stamp nur mit einer Test-Person], [`chmod 755 /data` um 11:26:49, kein Neustart, keine Daten verloren],
  [*Erfolgskriterium*], [`/health` liefert 200, `docker compose ps` zeigt `healthy`. In Mattermost kommt `RESOLVED` für `ZeiterfassungUnhealthy` und danach für die 5xx-Alarme. Ursache, Zeitpunkt und Massnahme sind dokumentiert], [200 und `healthy` um 11:27:09, alle Resolved bis 11:36:06, dokumentiert in diesem Bericht],
)

== Verbesserung

*Was sich seit Tag 11 verbessert hat.* Am 27.11. kam der erste Alarm (`ZeiterfassungHighErrorRate`) erst 5 min 25 s nach Fehlerbeginn und landete in keinem Chat. Heute:

#tab(columns: (1fr, auto, auto),
  table.header([*Alarm*], [*Tag 11 (27.11.)*], [*Tag 12 (04.12.)*]),
  [Erster Alarm im Team-Kanal], [keiner], [53 s (Kibana 5xx)],
  [Alarm auf den Health-Check (`ZeiterfassungUnhealthy`, neu)], [gab es nicht], [1 min 41 s],
  [`ZeiterfassungHighErrorRate` firing], [5 min 25 s], [6 min 9 s, nach der Behebung],
  [`ZeiterfassungDown`], [löste nicht aus], [löste nicht aus],
  [Störung behoben nach], [7 min (geplant)], [1 min 52 s (nach Runbook)],
)

#block(breakable: false)[
*Umgesetzt nach dem Incident* (Runbook `monitoring/runbooks/zeiterfassung-errors.md`, App-Repo Commit `172b231`, auf LM2 gezogen):

#tab(columns: (28%, 1fr),
  table.header([*Dokument*], [*Umgesetzt*]),
  [Runbook `zeiterfassung-errors.md`], [*Umgesetzt.* War noch im alten Format von Tag 10. Jetzt mit Prüfschritten, sicherer Massnahme und Erfolgskriterium, gilt für beide 5xx-Alarme (Kibana und Grafana), verweist auf die Kibana-Suche `zeiterfassung-fehler`, prüft `/data` (Rechte und Platz) und leitet bei 503 auf `/health` direkt zu `zeiterfassung-unhealthy` weiter. Die Kibana-Regel verlinkt dieses Runbook, und sie war in P3 das erste Signal],
  [Reaktion im Runbook], [*Umgesetzt.* In P3 begann die Reaktion erst mit `ZeiterfassungUnhealthy`, 59 s nach dem ersten Kibana-Alarm. Das Runbook sagt jetzt: Wer einen 5xx-Alarm sieht, beginnt sofort mit den Prüfschritten und wartet nicht auf einen zweiten Alarm],
  [Erfolgskriterium], [*Umgesetzt.* Resolved in Mattermost kann bis zu 5 min nach der Behebung kommen. Ein `ZeiterfassungHighErrorRate`-Firing nach der Behebung ist kein neuer Fehler, solange `/health` 200 liefert und in Kibana keine neuen 5xx erscheinen],
)
]

#block(breakable: false)[
*Offene Vorschläge* (Regeln und App, noch nicht umgesetzt):

#tab(columns: (28%, 1fr),
  table.header([*Regel / Bereich*], [*Vorschlag*]),
  [Regel `ZeiterfassungHighErrorRate`], [Feuerte erst 4 min 17 s *nach* der Behebung (Rate über 5 Minuten plus `for: 5m`) und verwirrt so im Incident. Vorschlag: kürzeres Fenster (`rate(…[1m])`, `for: 1m`) oder die Regel streichen und für Serverfehler auf `ZeiterfassungUnhealthy` und die Kibana-Regel setzen. Entscheid vor der Abnahme],
  [Kibana-Regel «Zeiterfassung Serverfehler (ELK)»], [Schickt eine Nachricht pro Pfad, hier drei gleichzeitig. Nach `service.name` gruppieren oder eine Sammelnachricht verwenden],
  [App und Betrieb], [Rechte von `/data` beim Containerstart prüfen und mit klarer Meldung abbrechen. Unter Kubernetes nimmt eine Readiness-Probe auf `/health` den Pod aus dem Service],
)
]

== Webhooks sicher dokumentiert

Die Webhook-URL von Mattermost ist ein Secret: wer sie kennt, kann in `alerts` schreiben. Sie steht in keinem Repo, keinem Runbook, keinem Screenshot und keiner Abgabe, in den Belegen ist sie maskiert oder durch `<REDACTED>` ersetzt. Dokumentiert ist sie im Abschnitt «secrets» der `README.md` im App-Repo, ohne Wert:

- *Wo:* in der `.env` im Repo-Ordner auf LM2 (nicht in Git), von dort in der Umgebung des Grafana-Containers (Contact Point `Mattermost alerts`) und im Kibana-Connector `saii-mattermost`. Eine Sicherungskopie liegt nur auf dem Laptop des Betreibers (Ordner 700, Datei 600). Die anderen Secrets (Postgres- und Mattermost-Admin-Passwort, Kibana-Schlüssel) liegen genauso in `.env`-Dateien.
- *Wer darf lesen:* Die `.env`-Dateien haben Modus 600, lesbar für `vmadmin`, root und die Gruppe `docker` (über `docker inspect`).
- *Rotation:* Webhook `saii-alerts` in Mattermost löschen, `setup-mattermost.sh` neu ausführen (legt einen neuen an und schreibt `.env` neu), Grafana neu erstellen und `make elk-alerting` ausführen.

*Risiko:* Weder Grafana noch Kibana behandeln die URL als geschütztes Feld. Kibana 9.5 speichert sie im Klartext in der Connector-Konfiguration, und unser Kibana läuft im Lab ohne Login. Wer die Oberflächen von Grafana (als Admin) oder Kibana erreicht, kann die URL lesen. Für den Kurs nehmen wir das in Kauf, weil beide nur im Lab-Netz erreichbar sind. Für den Betrieb gehört es in die Härtungsmassnahmen: Security in Elasticsearch und Kibana einschalten und den Webhook danach rotieren.
