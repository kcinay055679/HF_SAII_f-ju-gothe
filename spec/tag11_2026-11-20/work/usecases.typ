// Compile from the repo root: typst compile --root . spec/tag11_2026-11-20/work/usecases.typ …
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
  text(size: 15pt, weight: "bold")[Use Cases Zeiterfassung],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 11]),
)
#v(-0.3em)
Fünf Use Cases für die Zeiterfassung: zwei im Tool-Gedanken (was Personen und Admins mit der App tun) und drei im Monitoring-Gedanken (was der Betrieb erkennen und nach Mattermost melden muss). Begriffe wie im Glossar des Projekts: *Person* (wer stempelt), *Admin*, *Stamp* (ein erfasstes Ereignis), *Action* (EIN, PAUSE, ZURUECK, AUS, in der Oberfläche «ZURÜCK»), *Status* (OUT, WORKING, ON BREAK).

Die App v1.5 auf LM2 hat noch kein Login und keinen Adminbereich. Use Case 1 bis 3 setzen das Login voraus und beschreiben deshalb den Zielzustand aus den Kundenanforderungen. Use Case 3 bis 5 (Monitoring) sind die Grundlage für die Mattermost-Anbindung an Tag 12.

== Use Case 1: Arbeitsbeginn stempeln (Tool)

#uc(
  ("Akteur", [Angemeldete Person]),
  ("Ziel", [Arbeitsbeginn erfassen]),
  ("Vorbedingung", [Person ist angelegt und hat ein Passwort, Status ist OUT]),
  ("Ablauf", [Person meldet sich über HTTPS an, wählt EIN, optional mit Notiz (max. 200 Zeichen)]),
  ("Ergebnis", [Der Server speichert den Stamp mit eigener UTC-Zeit, Status wechselt auf WORKING. Die Person sieht den Stamp in ihren letzten Stamps, der Admin sieht ihn im Adminbereich. Ein ungültiger Übergang (z. B. ein zweites EIN) wird mit einer verständlichen Meldung abgelehnt (HTTP 409)]),
  ("Nachweis", [HTTP-Test: Login, `POST /stamp` mit `EIN` → 201, zweites `EIN` → 409, Stamp im Adminbereich sichtbar]),
)

== Use Case 2: Arbeitszeiten prüfen (Tool)

#uc(
  ("Akteur", [Admin]),
  ("Ziel", [Arbeitszeiten einer Person an einem Tag kontrollieren]),
  ("Vorbedingung", [Admin ist angemeldet und hat die Rolle `admin`]),
  ("Ablauf", [Adminbereich öffnen, nach Person und Datum filtern]),
  ("Ergebnis", [Alle Stamps der Person an diesem Tag mit Action, Notiz und Zeit in Schweizer Zeit (gespeichert in UTC). Eine Person ohne Admin-Rolle erhält beim direkten Aufruf von `/admin` den Status 403]),
  ("Nachweis", [HTTP-Test: Admin sieht alle Stamps, normale Person erhält 403 auf `/admin`]),
)

== Use Case 3: 5× fehlgeschlagenes Login an der Zeiterfassung alarmieren (Monitoring)

#uc(
  ("Akteur", [Fremde Person (oder Skript), die Passwörter durchprobiert]),
  ("Ziel", [Zugriff auf ein Konto der Zeiterfassung, Betrieb will das erkennen]),
  ("Vorbedingung", [Login vorhanden, die App schreibt fehlgeschlagene Logins als JSON-Log (`app.event.action`, `app.event.outcome`, `app.source.ip`, `app.user.name`)]),
  ("Ablauf", [Mehrere Logins mit falschem Passwort hintereinander]),
  ("Ergebnis", [ELK erkennt die Häufung, im Mattermost-Kanal des Betriebs erscheint ein Alarm]),
  ("Bedingung", [Mindestens 5 fehlgeschlagene Logins derselben Quell-IP]),
  ("Zeitfenster", [Innerhalb von 10 Minuten, rund um die Uhr (Login ist über HTTPS erreichbar, nicht nur nachts)]),
  ("Log-Abfrage", [`service.name: "zeiterfassung" and app.event.action: "login" and app.event.outcome: "failure"`]),
  ("Gruppierung", [Nach `app.source.ip`]),
  ("Reaktion", [Alert mit Quell-IP, betroffenen Personen-Namen, Anzahl, Zeitpunkt und Runbook-Link]),
  ("Benachrichtigung", [Mattermost über geschützten Webhook (URL als Secret, nicht im Git)]),
  ("Status", [Pending → Firing → Resolved (nach 10 Minuten ohne weitere Fehlversuche)]),
  ("Runbook", [IP zuordnen (intern/extern), erfolgreiche Logins derselben IP suchen, betroffene Person informieren, IP bei Bedarf an der Firewall LF1 sperren. Runbook wird an Tag 12 geschrieben]),
  ("Nachweis", [4 Fehlversuche: kein Alarm · 5. Fehlversuch: Mattermost-Alarm · 10 Minuten später: Resolved]),
)

== Use Case 4: Zeiterfassung nicht erreichbar alarmieren (Monitoring)

#uc(
  ("Akteur", [Betriebsteam (Prometheus als Auslöser)]),
  ("Ziel", [Ausfall der Zeiterfassung bemerken, bevor Personen sich melden]),
  ("Vorbedingung", [Prometheus fragt `/metrics` der App alle 15 Sekunden ab, Regel `ZeiterfassungDown` ist aktiv]),
  ("Ablauf", [Container oder Pod der Zeiterfassung fällt aus oder antwortet nicht mehr]),
  ("Ergebnis", [Alarm in Mattermost, nach der Behebung eine Resolved-Meldung]),
  ("Bedingung", [`up{job="zeiterfassung"} == 0`]),
  ("Zeitfenster", [Bedingung muss 1 Minute ununterbrochen gelten (`for: 1m`), rund um die Uhr]),
  ("Log-Abfrage", [Zur Diagnose: `service.name: "zeiterfassung" and (log.level: "WARNING" or http.response.status_code >= 500)`]),
  ("Gruppierung", [Nach Instanz (Container bzw. Pod)]),
  ("Reaktion", [Alert mit Service, Schweregrad `critical`, Startzeit, Zusammenfassung und Runbook-Link]),
  ("Benachrichtigung", [Alertmanager → Mattermost über geschützten Webhook, `send_resolved: true`]),
  ("Status", [Pending → Firing → Resolved]),
  ("Runbook", [`monitoring/runbooks/zeiterfassung-down.md` (Container-Status, Logs, `/health`, Neustart)]),
  ("Nachweis", [`docker stop zeiterfassung` → nach gut 1 Minute Firing in Mattermost · `docker start` → Resolved]),
)

== Use Case 5: Serverfehler beim Stempeln alarmieren (Monitoring)

#uc(
  ("Akteur", [Betriebsteam (ELK und Prometheus als Auslöser)]),
  ("Ziel", [Erkennen, dass Personen nicht mehr stempeln können, obwohl die App läuft]),
  ("Vorbedingung", [Logstash zerlegt die Zugriffslogs der App in `http.response.status_code` und `url.path` (seit 27.11. aktiv), Regel `ZeiterfassungHighErrorRate` ist aktiv]),
  ("Ablauf", [Die App antwortet auf `POST /stamp` mit 5xx, z. B. weil `/data` schreibgeschützt oder die Datenbank nicht erreichbar ist]),
  ("Ergebnis", [Alarm in Mattermost mit betroffenem Pfad, die gespeicherte Suche zeigt die fehlerhaften Anfragen]),
  ("Bedingung", [Mehr als 5 % der Anfragen mit Status 5xx (Prometheus), bzw. mindestens 5 Antworten mit Status ≥ 500 (ELK)]),
  ("Zeitfenster", [5 Minuten, rund um die Uhr]),
  ("Log-Abfrage", [`service.name: "zeiterfassung" and http.response.status_code >= 500` (gespeicherte Suche «Zeiterfassung Fehler (5xx, ERROR, WARNING)» zeigt zusätzlich die Fehlerzeilen der App)]),
  ("Gruppierung", [Nach `url.path`]),
  ("Reaktion", [Alert mit Service, Pfad, Anzahl bzw. Fehlerquote, Startzeit und Runbook-Link]),
  ("Benachrichtigung", [Mattermost über geschützten Webhook]),
  ("Status", [Pending → Firing → Resolved]),
  ("Runbook", [`monitoring/runbooks/zeiterfassung-errors.md` (Logs nach Fehlermeldung durchsuchen, `/health` prüfen, Volume und Datenbank prüfen)]),
  ("Nachweis", [Kontrollierter Fehler vom 27.11.2026: `/data` 7 Minuten schreibgeschützt, siehe Root-Cause-Zeitleiste]),
)
