// Compile from the repo root: typst compile --root . spec/tag11_2026-11-20/work/rootcause-zeitleiste.typ …
#set page(paper: "a4", margin: (x: 1.4cm, y: 1.2cm), footer: context align(right, text(size: 8pt, fill: luma(110))[Seite #counter(page).display() / #counter(page).final().first()]))
#set text(font: ("Liberation Sans", "Arial"), size: 10pt, lang: "de")
#set par(leading: 0.5em, spacing: 0.7em)
#show heading.where(level: 2): set text(size: 11.5pt)
#show heading: set block(above: 1em, below: 0.45em)
#show table: it => block(breakable: false, it)
#let dir = "/abgaben/tag11_2026-11-20/nachweise/rootcause/"
#let shot(file, caption, w: 100%) = figure(image(dir + file, width: w), caption: caption, supplement: [Bild])

#grid(columns: (1fr, auto),
  text(size: 15pt, weight: "bold")[Root-Cause-Zeitleiste],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 11]),
)
#v(-0.3em)
Kontrollierter Fehler «Zeiterfassung schreibgeschützt» auf LM2 am 27.11.2026, Zeiten in Schweizer Zeit. Während 7 Minuten war das Datenverzeichnis `/data` im Container `zeiterfassung` schreibgeschützt. Ein Testskript auf LM2 erzeugte dabei jede Sekunde einen Stamp für die Test-Person «Test Monitoring» und rief das Status board ab, damit Fehler überhaupt sichtbar werden.

== Kurzfassung

#table(columns: (24%, 1fr), inset: 4pt, stroke: 0.4pt + luma(170),
  [*Auswirkung*], [Von 09:55:24 bis 10:02:23 schlug jeder Stamp fehl (HTTP 500), ebenso das Status board. 408 `POST /stamp` schlugen fehl, es wurde kein Stamp gespeichert, `/health` meldete 503, der Container war unhealthy],
  [*Ursache*], [`/data` hatte Modus 555 statt 755. SQLite konnte die Datenbank nicht mehr schreiben: `sqlite3.OperationalError: attempt to write a readonly database`, der Healthcheck: `[Errno 13] Permission denied: '/data/.health-…'`],
  [*Auslöser*], [Absichtlich, `chmod 555 /data` als root im Container (Marker `tag11-fault` im Systemlog)],
  [*Behebung*], [Ursprünglichen Modus wiederhergestellt: `chmod 755 /data`, um 10:02:23 (Systemlog-Marker, das Testskript protokolliert eine Sekunde später)],
  [*Erkennung*], [Logs nach 1 s, Docker-Healthcheck nach 34 s, Prometheus-Alarm `ZeiterfassungHighErrorRate` pending nach 25 s und firing erst nach 5 min 25 s],
)

== Zeitleiste

#table(columns: (auto, 22%, 1fr), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Zeit*], [*Quelle*], [*Ereignis*]),
  [09:53:23], [Testskript], [Last startet: 1 Stamp und 1 `/board` pro Sekunde, alle Antworten 201/200],
  [09:55:23], [Systemlog (Kibana)], [*Ursache:* Marker `FAULT START: chmod 555 /data`, danach ist `/data` schreibgeschützt],
  [09:55:24], [App-Log (Kibana)], [*Erster Fehler:* `ERROR in app: Exception on /stamp [POST]`, `sqlite3.OperationalError: attempt to write a readonly database`, Antwort 500],
  [09:55:26], [App-Log (Kibana)], [Erster fehlgeschlagener Healthcheck: `WARNING … Permission denied`, `/health` → 503],
  [09:55:48], [Prometheus], [`ZeiterfassungHighErrorRate` *pending* (5xx-Quote über 5 % im 5-Minuten-Fenster)],
  [09:55:57], [Docker], [Dritter fehlgeschlagener Healthcheck, Container *unhealthy*],
  [10:00:48], [Prometheus], [`ZeiterfassungHighErrorRate` *firing* nach `for: 5m`, Quote bei 92 %],
  [10:01–10:02], [Prometheus], [5xx-Quote 100 %],
  [10:02:23], [Systemlog (Kibana)], [*Behebung:* Marker `FAULT FIX: chmod 755 /data`. Letzter Fehler im App-Log um 10:02:23.188, ab 10:02:24 wieder 201],
  [10:02:35], [Docker], [Container wieder *healthy*],
  [10:07], [Prometheus], [Alarm *resolved*: die Fehler fallen aus dem 5-Minuten-Fenster, Quote 7.8 % um 10:07, 0 % ab 10:08],
)

== Gespeicherte Suche

«Zeiterfassung Fehler (5xx, ERROR, WARNING)» im Data View `logs-zeiterfassung-*`:

```
http.response.status_code >= 500 or log.level: ("ERROR" or "WARNING")
```

Die Felder `http.response.status_code`, `url.path` und `log.level` gibt es seit diesem Tag: Logstash zerlegt die Zugriffs- und Fehlerzeilen der App (`30-zeiterfassung-http.conf` im App-Repo), weil die App noch keine JSON-Logs schreibt. Im Zeitraum 09:50–10:15 findet die Suche 1688 Einträge: 816 Antworten 500 (408 `/stamp`, 408 `/board`), 28 Antworten 503 (`/health`) und die zugehörigen 816 ERROR- und 28 WARNING-Zeilen.

== Erkenntnisse

- *Logs zeigen das Warum, Metriken das Wie-schlimm.* Prometheus meldet nur «5xx-Quote hoch». Die Ursache (schreibgeschütztes Verzeichnis) steht nur im Log. Der Marker im Systemlog und der erste App-Fehler liegen 1 Sekunde auseinander, so findet man die Änderung zum Fehler.
- *Der Alarm ist langsam.* Bis firing vergehen 5 min 25 s (Rate über 5 Minuten plus `for: 5m`), bis resolved nach der Behebung nochmals knapp 5 Minuten. Für Tag 12 prüfen: kürzeres Fenster oder ein Alarm auf den Healthcheck.
- *`ZeiterfassungDown` hat nicht ausgelöst*, obwohl die App für Personen ausgefallen war: `/metrics` lief weiter, `up` blieb 1. Ein «Down»-Alarm nur auf `up` deckt einen halb kaputten Dienst nicht ab.
- *Unhealthy heisst nicht neu gestartet.* Docker Compose markiert den Container nur, ein Neustart hätte auch nichts behoben. Unter Kubernetes würde die Liveness-Probe den Pod neu starten, die Readiness-Probe ihn aus dem Service nehmen.
- Ohne Last gibt es keine Fehler: ohne das Testskript hätte nur der Healthcheck alle 15 s einen 503 geliefert.

#shot("06_ereignisse_lm2.png", [Ereignisse auf LM2: Testskript, Systemlog-Marker, erste Fehler im App-Log, Prometheus-Alarm], w: 85%)

#shot("01_grafana_fehlerquote.png", [Grafana: 5xx-Fehlerquote steigt ab 09:55 auf 100 % und fällt nach der Behebung über das 5-Minuten-Fenster bis 10:07 auf 0])

#shot("02_grafana_anfragen.png", [Grafana: Anfragen pro Sekunde, Last durch das Testskript von 09:53 bis 10:11])

#shot("03_kibana_saved_search_fehler.png", [Gespeicherte Suche «Zeiterfassung Fehler (5xx, ERROR, WARNING)»: Fehler genau von 09:55 bis 10:02])

#shot("04_kibana_ursache_readonly.png", [Ursache im App-Log: `attempt to write a readonly database` und `Permission denied` beim Healthcheck])

#shot("05_kibana_marker_system.png", [Systemlog `logs-lm2-system-*`: Marker für Fehlerbeginn (09:55:23) und Behebung (10:02:23)])
