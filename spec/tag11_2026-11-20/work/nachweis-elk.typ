// Compile from the repo root: typst compile --root . spec/tag11_2026-11-20/work/nachweis-elk.typ …
#set page(paper: "a4", margin: (x: 1.4cm, y: 1.2cm), footer: context align(right, text(size: 8pt, fill: luma(110))[Seite #counter(page).display() / #counter(page).final().first()]))
#set text(font: ("Liberation Sans", "Arial"), size: 10pt, lang: "de")
#set par(leading: 0.5em, spacing: 0.7em)
#show heading.where(level: 2): set text(size: 11.5pt)
#show heading: set block(above: 1em, below: 0.45em)
#let dir = "/abgaben/tag11_2026-11-20/nachweise/"
#let shot(file, caption, w: 100%) = figure(image(dir + file, width: w), caption: caption, supplement: [Bild])

#grid(columns: (1fr, auto),
  text(size: 15pt, weight: "bold")[Nachweis ELK auf LM2],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 11]),
)
#v(-0.3em)
Auf LM2 (192.168.120.60) läuft der Logging-Stack Filebeat, Logstash, Elasticsearch und Kibana (alle 9.5.7) als eigenes Compose-Projekt `saii-elk` aus dem App-Repo `SAII_Zeiterfassung`, Ordner `logging/` (`git pull` + `make elk-up`). Er läuft neben dem Monitoring von Tag 10 und liest dessen Container-Logs mit. Umgesetzt und aufgenommen am 27.11.2026 über Tailscale aus lan0, Zeiten in Schweizer Zeit.

== Datenfluss

Filebeat läuft als Container auf LM2 und liest die Host-Logs `/var/log/syslog`, `auth.log` und `kern.log` sowie die Logs aller Docker-Container (`/var/lib/docker/containers`). Zu Container-Logs ergänzt Filebeat Name, ID und Image über den Docker-Socket. Filebeat schickt alles an Logstash (Port 5044). Logstash erkennt SSH-Logins in `auth.log` und zerlegt sie in `event.action`, `event.outcome`, `user.name` und `source.ip`, übernimmt bei Systemlogs die Zeit aus der Logzeile als `@timestamp` und bestimmt den Zielindex: Container mit `zeiterfassung` im Namen → `logs-zeiterfassung-*`, Systemlogs → `logs-lm2-system-*`, alle anderen Container → `logs-lm2-docker-*`. Elasticsearch (Port 9200) speichert die Einträge als Dokumente in diesen Data Streams. Kibana (Port 5601) greift über Data Views darauf zu, `logs-*` sucht über alle Quellen.

== Kontroll- und Abgabecheckliste

#table(columns: (30%, 1fr, auto), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Punkt*], [*Nachweis*], [*Bild*]),
  [Compose-Datei validiert], [`docker compose -f logging/compose.yaml config -q` ohne Fehler, Logstash `--config.test_and_exit`: «Configuration OK», Filebeat `test config`: «Config OK»], [–],
  [Alle vier Container], [`saii-elasticsearch` (healthy), `saii-kibana`, `saii-logstash`, `saii-filebeat` laufen], [2],
  [Elasticsearch auf 9200], [antwortet mit Cluster `saii`, Version 9.5.7, Cluster-Status green], [1, 2],
  [Kibana auf 5601], [erreichbar aus lan0, Discover und Datenquellen], [3–6],
  [Logstash-API auf 9600], [Status green, Version 9.5.7], [2],
  [Filebeat mit Logstash verbunden], [«Connection to … logstash:5044 established»], [2],
  [Indizes system, docker, App], [`logs-lm2-system-*`, `logs-lm2-docker-*`, `logs-zeiterfassung-*` vorhanden, alle green], [2],
  [Data View `logs-*`], [erstellt und Standard, dazu je ein Data View pro Index], [3],
  [4× falsches Passwort], [4 fehlgeschlagene SSH-Logins als `vmadmin` von KL1 (192.168.110.70) um 09:26–09:27, in Kibana gefunden], [2, 4],
  [Suche gespeichert], [«LM2 SSH Failed Logins»: `event.action: "ssh-login" and event.outcome: "failure"`], [4],
)

== Review der KI-generierten Konfiguration

Den Stack hat die KI (Claude Code) erzeugt, wir haben jede Datei geprüft und folgende Punkte bewusst entschieden oder korrigiert:
- Image-Versionen fest auf 9.5.7, kein `latest`. Heap begrenzt (Elasticsearch 1 GB, Logstash 256 MB), weil LM2 nur 1 vCPU hat und neben dem Monitoring läuft.
- Namen wie `logs-lm2-system-2026.11.27` erzeugt Elasticsearch als Data Stream, der nur `create` annimmt. Logstash schreibt deshalb mit `action => "create"`.
- Einzelner Knoten: Replikas auf 0 (Template `logs@custom`), sonst bleiben alle Indizes gelb.
- Ohne Anpassung war `@timestamp` bei Systemlogs die Lesezeit von Filebeat, nicht die Zeit des Ereignisses. Für eine Root-Cause-Zeitleiste falsch, darum übernimmt Logstash die Zeit aus der Logzeile.
- Kibana-Telemetrie ausgeschaltet, es gehen keine Nutzungsdaten an Elastic.
- *Bekanntes Risiko:* Elasticsearch-Security ist aus (Kurs-Setup). Port 9200 und 5601 sind in dmz0 ohne Login offen, jeder mit Zugang zur DMZ kann alle Logs lesen und löschen. Vor der Abnahme: Security einschalten oder die Ports an der Firewall auf KL2 und die Admin-Zone beschränken.

== Leitfragen

+ *Weshalb hat die Zeiterfassung einen eigenen Index?* Die App-Logs lassen sich so gezielt durchsuchen, ohne das Rauschen der System- und anderen Container-Logs. Man kann ihnen eine eigene Aufbewahrungsdauer und eigene Zugriffsrechte geben (z. B. Kunde sieht nur App-Logs).
+ *Welche Aufgabe übernimmt Filebeat?* Leichter Agent auf dem Host: liest Logdateien und Container-Logs, merkt sich die Position pro Datei, ergänzt Metadaten (Container, Host) und schickt die Ereignisse an Logstash.
+ *Welche Aufgabe übernimmt Logstash?* Verarbeitet die Ereignisse: zerlegt Text in Felder (SSH-Logins, JSON der App), setzt den richtigen Zeitstempel und bestimmt den Zielindex. Danach Weiterleitung an Elasticsearch.
+ *Wo werden die Logdokumente gespeichert?* In Elasticsearch, in den Backing-Indizes der Data Streams (`.ds-logs-…`), auf dem Docker-Volume `saii-elk_elasticsearch-data` auf LM2.
+ *Unterschied Index und Data View?* Der Index (bzw. Data Stream) ist der Speicherort in Elasticsearch. Der Data View ist nur eine Sicht in Kibana: ein Muster wie `logs-*` über einen oder mehrere Indizes plus das Zeitfeld `@timestamp`.
+ *Weshalb den Zeitraum kontrollieren?* Discover zeigt nur Dokumente im gewählten Zeitraum (Standard 15 Minuten). Liegt der Fehler ausserhalb, findet die Suche nichts, obwohl die Logs da sind. Ein enger Zeitraum um den Fehler macht die Suche schneller und die Treffer eindeutig. Zeitzone beachten: Kibana zeigt Lokalzeit, gespeichert ist UTC.

#shot("01_elasticsearch_9200.png", [Elasticsearch auf Port 9200: Cluster `saii`, Version 9.5.7], w: 45%)

#shot("02_elk_kontrolle.png", [Kontrolle auf LM2: vier Container, Indizes green, Logstash-API green, Filebeat mit Logstash verbunden, die vier Fehlversuche in `auth.log`])

#shot("03_kibana_data_views.png", [Kibana-Datenquellen: `logs-*` (Standard) und je ein Data View pro Index])

#shot("04_kibana_saved_search_ssh_failed.png", [Gespeicherte Suche «LM2 SSH Failed Logins»: 4 Treffer, Benutzer `vmadmin`, Quell-IP 192.168.110.70 (KL1)])

#shot("05_kibana_discover_logs_all.png", [Discover über alle Quellen mit Data View `logs-*`])

#shot("06_kibana_discover_zeiterfassung.png", [Logs des Zeiterfassungs-Containers. Die App schreibt heute nur Gunicorn-Zugriffslogs als Text, strukturierte JSON-Logs (`app.*`) fehlen noch])
