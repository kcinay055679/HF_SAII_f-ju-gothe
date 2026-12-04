// Compile from the repo root: typst compile --root . spec/tag12_2026-11-27/work/usecases-v2.typ …
#set page(paper: "a4", margin: (x: 1.4cm, y: 1.2cm), footer: context align(right, text(size: 8pt, fill: luma(110))[Seite #counter(page).display() / #counter(page).final().first()]))
#set text(font: ("Liberation Sans", "Arial"), size: 10pt, lang: "de")
#set par(leading: 0.5em, spacing: 0.7em)
#show heading.where(level: 2): set text(size: 11.5pt)
#show heading: set block(above: 1.1em, below: 0.5em)
#show table: it => block(breakable: false, it)

#let uc(..rows) = table(columns: (24%, 1fr), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*Merkmal*], [*Definition*]),
  ..rows.pos().map(((k, v)) => ([*#k*], v)).flatten(),
)

#grid(columns: (1fr, auto),
  text(size: 15pt, weight: "bold")[Use Cases Zeiterfassung v2: Alarmierung],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 12]),
)
#v(-0.3em)
Fünf Use Cases, die den Betrieb der Zeiterfassung auf LM2 überwachen und im Mattermost-Kanal `alerts` alarmieren, jeweils mit *Firing* und *Resolved*. Quelle ist Grafana (Metriken aus Prometheus) oder Kibana (Logs aus ELK). Alle fünf wurden am 04.12.2026 auf LM2 umgesetzt und mit einem kontrollierten Fehler bewiesen (Läufe P1 bis P4, Zeiten in Schweizer Zeit). Begriffe wie im Glossar: *Person* (wer stempelt), *Admin*, *Stamp* (ein erfasstes Ereignis), *Action* (EIN, PAUSE, ZURUECK, AUS), *Status* (OUT, WORKING, ON BREAK).

== Was sich gegenüber Tag 11 geändert hat

- *Use Case 1 (Arbeitsbeginn stempeln) und 2 (Arbeitszeiten prüfen)* sind Funktionen der App, keine Alarme. Sie lassen sich nicht in Mattermost alarmieren und fallen hier weg.
- *Use Case 3 (5× fehlgeschlagenes Login)* braucht ein Login, das die App v1.5 noch nicht hat. Er kommt zurück, sobald es Login und Adminbereich gibt (dann auch UC 1 und 2 als Tool-Use-Cases).
- *Use Case 4 → UC-C* (Zeiterfassung down) und *Use Case 5 → UC-D* (Serverfehler beim Stempeln) bleiben, jetzt mit Mattermost statt nur Grafana.
- *Neu UC-A* (SSH-Fehlversuche auf LM2) aus Auftrag 2 (ELK → Mattermost), als Ersatz für das fehlende App-Login.
- *Neu UC-B* (Zeiterfassung unhealthy): schliesst den Befund von Tag 11, dass eine halb kaputte App (`/data` schreibgeschützt, `/metrics` antwortet noch) keinen Alarm `ZeiterfassungDown` auslöst.
- *Neu UC-E* (LM2 CPU hoch): die Demo aus den Folien, mit `for: 1m` statt 5 Minuten.

Gemeinsam für alle Grafana-Regeln: Labels `team=saii`, `environment=dmz`, `service`, `severity`, `host=LM2`. Die Notification Policy (`environment=dmz`, `team=saii`) leitet an den Contact Point «Mattermost alerts», gruppiert nach `alertname, service, instance`, Group wait 30 s, Group interval 5 min, Repeat 4 h, Resolved-Meldungen an. Kibana-Regeln laufen jede Minute und senden über den Connector `saii-mattermost`. Die Webhook-URL ist ein Secret: sie liegt nur in `.env`-Dateien (Modus 600) auf LM2 und steht in keinem Repo, Runbook oder Screenshot. Runbooks liegen in `zeiterfassung/monitoring/runbooks/`.

== UC-A: SSH-Fehlversuche auf LM2 (Kibana)

#uc(
  ("Akteur", [Fremde Person oder Skript, das SSH-Passwörter auf LM2 durchprobiert]),
  ("Ziel", [Zugriff auf LM2, der Betrieb will das erkennen]),
  ("Vorbedingung", [Filebeat liefert `auth.log` von LM2, Logstash setzt `event.action`, `event.outcome`, `source.ip`, `user.name`. Kibana-Regel `LM2 SSH-Fehlversuche` ist aktiv (Trial-Lizenz bis 03.01.2027)]),
  ("Ablauf", [Mehrere SSH-Logins mit falschem Passwort von derselben Quell-IP]),
  ("Ergebnis", [Alarm in Mattermost mit Host, Person (Login-Name), Quell-IP, Zeit und Anzahl, nach 5 Minuten ohne Fehlversuch eine Resolved-Meldung]),
  ("Bedingung", [Anzahl Treffer ≥ 3 pro Quell-IP]),
  ("Zeitfenster", [5 Minuten, Prüfung jede Minute, rund um die Uhr]),
  ("Log-Abfrage", [Index `logs-lm2-system-*`: `event.action:"ssh-login" AND event.outcome:"failure"`]),
  ("Gruppierung", [Nach `source.ip`]),
  ("Reaktion", [Runbook abarbeiten: IP zuordnen, erfolgreiche Logins derselben IP suchen, bei fremder IP sperren]),
  ("Benachrichtigung", [Kibana-Connector `saii-mattermost` (Webhook) → Kanal `alerts`, Aktion bei Firing und bei Recovered]),
  ("Status", [Firing → Recovered (Kibana kennt kein Pending)]),
  ("Runbook", [`lm2-ssh-failed-logins.md` (neu)]),
  ("Nachweis", [P2, 04.12.2026: 4 Fehlversuche als `saii-angreifer` von 192.168.110.70 (KL1) um 11:11:23–11:11:39 · *Firing 11:12:24* (Anzahl 4, Schwelle ≥ 3) · Runbook: kontrollierter Test, keine Sperre · *Resolved 11:17:24*. Belege `14_p2_mattermost_ssh_firing_recovered.png`, `12_p2_kibana_discover_ssh_fehlversuche.png`]),
)

== UC-B: Zeiterfassung unhealthy (Grafana)

#uc(
  ("Akteur", [Betriebsteam (Prometheus mit Blackbox-Exporter als Auslöser)]),
  ("Ziel", [Erkennen, dass die App zwar läuft, aber nicht mehr funktioniert (Personen können nicht stempeln)]),
  ("Vorbedingung", [Blackbox-Exporter prüft `http://zeiterfassung:8080/health` (Job `zeiterfassung-health`, Modul `http_2xx`). `/health` schreibt eine Probedatei nach `/data` und fragt die Datenbank ab, sonst 503]),
  ("Ablauf", [`/health` antwortet nicht mit 200, z. B. weil `/data` schreibgeschützt ist oder der Container steht]),
  ("Ergebnis", [Alarm in Mattermost mit Messwert und nächstem Schritt, nach der Behebung Resolved]),
  ("Bedingung", [`probe_success{job="zeiterfassung-health"} < 1` (fehlende Daten zählen als Alarm)]),
  ("Zeitfenster", [`for: 1m`, Auswertung alle 10 s, rund um die Uhr]),
  ("Metrik", [`probe_success{job="zeiterfassung-health"}`]),
  ("Gruppierung", [Nach `alertname, service, instance`]),
  ("Reaktion", [Alert `ZeiterfassungUnhealthy`, Priorität `critical`, mit Runbook- und Dashboard-Link]),
  ("Benachrichtigung", [Grafana Contact Point «Mattermost alerts» (Webhook) → Kanal `alerts`]),
  ("Status", [Pending → Firing → Resolved]),
  ("Runbook", [`zeiterfassung-unhealthy.md` (neu): `/health`, Logs und Rechte von `/data` prüfen]),
  ("Nachweis", [P3, 04.12.2026: `/data` um 11:24:57 auf 555 gesetzt · *Firing 11:26:38* (1 min 41 s nach dem Fehler) · Runbook zeigt `Permission denied` auf `/data`, Fix `chmod 755 /data` um 11:26:49 · *Resolved 11:31:38* (behoben 11:27:00). Feuerte auch in P1 mit (10:59:28 → 11:04:28). Belege `21_p3_mattermost_grafana_firing_resolved.png`, `26_p3_grafana_zeiterfassungunhealthy_history.png`]),
)

== UC-C: Zeiterfassung down (Grafana)

#uc(
  ("Akteur", [Betriebsteam (Prometheus als Auslöser)]),
  ("Ziel", [Ausfall der Zeiterfassung bemerken, bevor Personen sich melden]),
  ("Vorbedingung", [Prometheus fragt `/metrics` der App alle 15 Sekunden ab, Regel `ZeiterfassungDown` ist aktiv]),
  ("Ablauf", [Container der Zeiterfassung stoppt oder antwortet nicht mehr]),
  ("Ergebnis", [Alarm in Mattermost, nach dem Neustart eine Resolved-Meldung]),
  ("Bedingung", [`up{job="zeiterfassung"} < 1` (fehlende Daten zählen als Alarm)]),
  ("Zeitfenster", [`for: 1m`, rund um die Uhr]),
  ("Metrik", [`up{job="zeiterfassung"}`]),
  ("Gruppierung", [Nach `alertname, service, instance`]),
  ("Reaktion", [Alert `ZeiterfassungDown`, Priorität `critical`, mit Startzeit, Messwert, Runbook- und Dashboard-Link]),
  ("Benachrichtigung", [Grafana Contact Point «Mattermost alerts» (Webhook) → Kanal `alerts`]),
  ("Status", [Pending → Firing → Resolved]),
  ("Runbook", [`zeiterfassung-down.md` (nach P1 überarbeitet: `docker compose ps -a`, Bedeutung von `Exited (0)`, nie `down -v`)]),
  ("Nachweis", [P1, 04.12.2026: `docker stop zeiterfassung` um 10:57:32 · *Firing 10:59:25* (1 min 53 s) · Runbook, `docker compose up -d zeiterfassung` um 10:59:37, `/health` 200 um 10:59:58 · *Resolved 11:04:25* (Group interval 5 min hält die Meldung zurück). Belege `10_p1_mattermost_firing_resolved.png`, `11_p1_grafana_zeiterfassungdown_history.png`]),
)

== UC-D: Serverfehler beim Stempeln (Kibana und Grafana)

#uc(
  ("Akteur", [Betriebsteam (ELK und Prometheus als Auslöser)]),
  ("Ziel", [Erkennen, dass Personen nicht mehr stempeln können, obwohl die App läuft]),
  ("Vorbedingung", [Logstash zerlegt die Zugriffslogs in `http.response.status_code` und `url.path`, die App liefert `http_requests_total` nach Status. Kibana-Regel `Zeiterfassung Serverfehler (ELK)` und Grafana-Regel `ZeiterfassungHighErrorRate` sind aktiv]),
  ("Ablauf", [Die App antwortet auf `POST /stamp` (und `GET /board`) mit 5xx, z. B. weil `/data` schreibgeschützt ist]),
  ("Ergebnis", [Alarm in Mattermost mit betroffenem Pfad, Anzahl und den letzten Treffern (Kibana) bzw. Fehlerquote (Grafana)]),
  ("Bedingung", [Kibana: ≥ 5 Antworten mit Status ≥ 500 pro Pfad · Grafana: mehr als 5 % der Anfragen mit 5xx]),
  ("Zeitfenster", [Kibana: 5 Minuten, Prüfung jede Minute · Grafana: Rate über 5 Minuten, `for: 5m`]),
  ("Log-Abfrage", [Index `logs-zeiterfassung-*`: `service.name:"zeiterfassung" AND http.response.status_code:>=500`]),
  ("Metrik", [`100 * sum(rate(http_requests_total{status=~"5.."}[5m])) / sum(rate(http_requests_total[5m]))`]),
  ("Gruppierung", [Kibana nach `url.path` · Grafana nach `alertname, service, instance`]),
  ("Reaktion", [Runbook abarbeiten: Fehlermeldung in den Logs suchen, `/health`, Volume und Datenbank prüfen]),
  ("Benachrichtigung", [Kibana-Connector `saii-mattermost` und Grafana Contact Point «Mattermost alerts» → Kanal `alerts`]),
  ("Status", [Kibana: Firing → Recovered · Grafana: Pending → Firing → Resolved]),
  ("Runbook", [`zeiterfassung-errors.md`]),
  ("Nachweis", [P3, 04.12.2026 (gleicher Lauf wie UC-B, Fehler 11:24:57 bis 11:26:49): Kibana *Firing 11:25:50* für `/stamp` (40), `/board` (40) und `/health` (6), *Resolved 11:31:47–11:31:50* · Grafana *Firing 11:31:06* (14.12 %, erst nach dem Fix wegen 5-Minuten-Fenster plus `for: 5m`), *Resolved 11:36:06*. Belege `20_p3_mattermost_kibana_5xx_firing.png`, `22_p3_kibana_discover_5xx.png`, `27_p3_grafana_higherrorrate_history.png`]),
)

== UC-E: LM2 CPU hoch (Grafana)

#uc(
  ("Akteur", [Betriebsteam (Prometheus mit Node-Exporter als Auslöser)]),
  ("Ziel", [Überlast auf LM2 erkennen, bevor App, ELK und Monitoring langsam werden]),
  ("Vorbedingung", [Node-Exporter auf LM2 (Job `lm2-node`), Regel `LM2HighCpuUsage` ist aktiv]),
  ("Ablauf", [Ein Prozess belegt die CPU von LM2 (1 vCPU) über längere Zeit]),
  ("Ergebnis", [Alarm in Mattermost mit Messwert und Schwelle, nach Ende der Last Resolved]),
  ("Bedingung", [CPU-Auslastung > 85 %]),
  ("Zeitfenster", [Rate über 1 Minute, `for: 1m` (Demo-Wert der Folien, an Tag 10 noch 5 Minuten; mit 5-Minuten-Rate erreicht eine kurze Last auf 1 vCPU die 85 % nie)]),
  ("Metrik", [`100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{job="lm2-node",mode="idle"}[1m])))`]),
  ("Gruppierung", [Nach `alertname, service, instance`]),
  ("Reaktion", [Alert `LM2HighCpuUsage`, Priorität `warning`, Verursacher mit `top` und `docker stats` finden]),
  ("Benachrichtigung", [Grafana Contact Point «Mattermost alerts» (Webhook) → Kanal `alerts`]),
  ("Status", [Pending → Firing → Resolved]),
  ("Runbook", [`lm2-high-cpu.md` (überarbeitet: apt, Image-Pulls, Neustarts prüfen, nie ganz ELK gleichzeitig neu starten)]),
  ("Nachweis", [P4, 04.12.2026: `timeout 360 yes` ab 11:38:12 · *Firing 11:40:23* (100 %) · Runbook findet `yes`, `pkill -x yes` um 11:40:45 · *Resolved 11:45:23* (behoben 11:41:10). Belege `50_p4_mattermost_cpu_firing_resolved.png`, `52_p4_grafana_lm2highcpuusage_history.png`]),
)

== Übersicht der Nachweise (04.12.2026)

#text(size: 8.5pt, table(columns: (auto, auto, 1fr, auto, auto, auto), inset: 4pt, stroke: 0.4pt + luma(170),
  table.header([*UC*], [*Quelle*], [*Regelname*], [*Firing*], [*Resolved*], [*Nachweis-Datei*]),
  [UC-A], [Kibana], [`LM2 SSH-Fehlversuche`], [11:12:24], [11:17:24], [`14_p2_mattermost_ssh_firing_recovered.png`],
  [UC-B], [Grafana], [`ZeiterfassungUnhealthy`], [11:26:38], [11:31:38], [`21_p3_mattermost_grafana_firing_resolved.png`],
  [UC-C], [Grafana], [`ZeiterfassungDown`], [10:59:25], [11:04:25], [`10_p1_mattermost_firing_resolved.png`],
  [UC-D], [Kibana], [`Zeiterfassung Serverfehler (ELK)`], [11:25:50], [11:31:50], [`20_p3_mattermost_kibana_5xx_firing.png`],
  [UC-D], [Grafana], [`ZeiterfassungHighErrorRate`], [11:31:06], [11:36:06], [`21_p3_mattermost_grafana_firing_resolved.png`],
  [UC-E], [Grafana], [`LM2HighCpuUsage`], [11:40:23], [11:45:23], [`50_p4_mattermost_cpu_firing_resolved.png`],
))

Alle 21 Meldungen des Kanals `alerts` vom 04.12.2026 stehen ohne URLs in `60_mattermost_alerts_alle_posts.txt`. Offen: Die Kibana-Regeln (UC-A, UC-D ELK) laufen auf einer Trial-Lizenz bis 03.01.2027. Vor der Abnahme am 09.01.2027 folgt ein Ersatz über Grafana mit Elasticsearch als Datenquelle. `ZeiterfassungHighErrorRate` meldet wegen des langen Fensters erst nach der Behebung, das Fenster wird noch verkürzt oder die Regel durch UC-B und die Kibana-Regel ersetzt.
