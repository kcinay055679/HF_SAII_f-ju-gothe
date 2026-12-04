#set page(paper: "a4", margin: (x: 1.3cm, y: 1.1cm))
#set text(font: ("Liberation Sans", "Arial"), size: 9.3pt, lang: "de")
#set par(leading: 0.45em, spacing: 0.55em)
#show heading.where(level: 2): it => block(above: 0.8em, below: 0.4em, text(size: 10.5pt, fill: rgb("#1565C0"), it.body))
#show raw: set text(size: 7.8pt)
#let tab(..args) = table(inset: 3.2pt, stroke: 0.4pt + luma(170), fill: (_, y) => if y == 0 { luma(235) }, ..args)
#let box2(body) = block(width: 100%, inset: 5pt, radius: 2pt, fill: rgb("#FFF8E1"), stroke: 0.4pt + rgb("#F0C36D"), body)

#grid(columns: (1fr, auto),
  text(size: 14pt, weight: "bold")[Backup & Restore: Zusammenfassung],
  align(right + bottom, text(fill: luma(90))[Team f_you_goethe · 26a · SAII · Tag 13 · 04.12.2026]),
)
#v(0.3em)
Yanick und Yogani. Teil A ist Theorie und unsere Betriebe, Teil B ist der Plan für unsere Zeiterfassung auf LM2.

#grid(columns: (1fr, 1fr), gutter: 12pt,
[
== Teil A · Backup-Arten

#tab(columns: (auto, 1fr, 1fr),
  [*Art*], [*Was wird gesichert*], [*Restore braucht*],
  [Voll], [alles, jedes Mal], [1 Backup, am einfachsten. Dafür gross und langsam],
  [Inkrementell], [Änderungen seit dem letzten Backup], [Vollbackup + ganze Kette, ein kaputtes Glied und der Rest ist weg],
  [Differenziell], [Änderungen seit dem letzten Vollbackup], [Vollbackup + neustes differenzielles. Wird jeden Tag grösser],
)

*Restore am Freitag:* inkrementell = Sonntag voll + Mo, Di, Mi, Do (5 Backups, alle müssen lesbar sein). Differenziell = Sonntag voll + Do (2 Backups). Freitag ist in beiden Fällen weg.

== Teil A · Unsere Betriebe und privat

#tab(columns: (auto, 1fr, 1fr),
  [], [*Yanick*], [*Yogani*],
  [Lösung], [Infra als IaC in Git, Server via BackupPC], [NetApp SnapCenter],
  [Was], [Root von allen Servern], [Oracle- und MS-SQL-DBs],
  [Wie oft], [nachts, 1× pro Woche externe Disk in den Tresor], [alle 4 h, nachts Full],
  [Wohin], [externer Server], [NetApp],
  [Restore getestet?], [glaub schon], [weiss ich nicht],
  [Privat], [Google Cloud Auto-Backup, kein 3-2-1], [iCloud Auto-Backup, kein 3-2-1],
)

Was uns auffällt: bei beiden weiss niemand sicher, ob der Restore getestet wird. Genau das sagt der Merksatz, ein Backup zählt erst nach einem erfolgreichen Restore. Privat hängt bei uns beiden alles an einem Cloud-Anbieter, wird der Account gesperrt ist alles weg.

== Teil B · Fallstudie (Volume gelöscht Fr 16:30)

#tab(columns: (auto, auto, auto, 1fr),
  [], [*Ist*], [*Soll*], [*Erfüllt?*],
  [RTO], [16:30–18:15 = *1 h 45 min*], [≤ 1 h], [nein, 45 min zu lang],
  [RPO], [Do 23:00–Fr 16:30 = *17 h 30 min*], [≤ 1 h], [nein, ein ganzer Arbeitstag Stamps weg],
)
Ein Backup pro Nacht schafft ein RPO von 1 h nie, egal wie schnell der Restore ist. Dafür braucht es während der Bürozeit mindestens stündlich ein Backup, und für die RTO ein getestetes Runbook.

#box2[
*Erfüllen wir RTO und RPO?*\
*RPO ≤ 1 h: ja.* Im schlimmsten Fall sind 59 min Stamps weg.\
*RTO ≤ 1 h: ja, mit Reserve.* Der Alarm kommt nach ca. 1 min, das Restore-Skript lief im Test in 4 s (lokal, Volume gelöscht, die 2 Stamps vor dem Backup waren wieder da, der Stamp danach wie erwartet weg). Ziel inkl. Handarbeit unter 15 min. Der Beweis auf LM2 kommt mit dem Restore-Protokoll.
]

],
[
== Teil B · Was sichern wir wie oft wohin

#tab(columns: (2.3cm, 1.5cm, 1fr, 1.9cm),
  [*Komponente*], [*Typ*], [*Wie / Wohin*], [*Wie oft*],
  [Zeiterfassung (SQLite)], [Daten], [SQLite-Online-Backup (WAL-sicher), mit `age` verschlüsselt, LM1 holt ab], [stündlich 07–19 + 23:00],
  [Mattermost], [Daten + Konfig], [`pg_dump` + `tar` der Volumes → LM1], [täglich 23:00],
  [Grafana], [Konfig], [Dashboards, Regeln, Contact Point aus Git provisioniert], [jeder Commit],
  [Elasticsearch], [Daten], [`_snapshot` → LM1, 7 Tage Retention], [täglich],
  [Compose, Config], [Konfig], [Git (`SAII_Zeiterfassung`), keine Handänderungen auf LM2], [jeder Commit],
  [`.env`, Passwörter, Webhook], [Secret], [nur im Passwortmanager, nie im Backup oder Git], [bei Änderung],
)

== Teil B · Backup-Plan Zeiterfassung

#tab(columns: (2.5cm, 1fr), fill: none,
  [*Art*], [Vollbackup jede Stunde. Die DB hat ein paar MB, inkrementell macht nur den Restore komplizierter],
  [*Wohin*], [LM1 holt die Backups von LM2 ab, LM2 steht in der DMZ und kommt nicht ins LAN. Der Schlüssel von LM1 darf auf LM2 nur lesen, ein gehacktes LM2 kann die Kopien also nicht löschen. Dazu wöchentlich eine Kopie ausserhalb der Schul-Infra (3-2-1, noch offen)],
  [*Aufbewahrung*], [stündliche 48 h, tägliche 14 Tage, wöchentliche 8 Wochen],
  [*Schutz*], [mit `age` verschlüsselt bevor die Datei LM2 verlässt. Der private Schlüssel liegt nur im Passwortmanager],
  [*Verantwortlich*], [Yanick, Stellvertretung Yogani],
  [*Restore-Test*], [heute zum ersten Mal, dann monatlich und nach jeder Änderung am Skript],
)

== Teil B · Restore in 5 Schritten

Alarm `ZeiterfassungDown` in Mattermost, Zeit notieren -> App stoppen -> neustes Backup holen, Zeitpunkt = Datenverlust -> `restore-zeiterfassung.sh` prüft das Backup, legt eine alte DB zur Seite und spielt es ein -> App starten, Endzeit notieren.

*Erfolgskriterium:* `/health` gibt 200, Container `healthy`, Stamps bis zum Backup-Zeitpunkt im Status board, neuer Test-Stamp geht, `Resolved` in Mattermost.

],
)
