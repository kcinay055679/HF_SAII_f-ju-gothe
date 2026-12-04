# Drehbuch VideoProof SAII Tag 12 (max. 1 Minute)

Arbeitsdatei, keine Abgabe. Ziel: zeigen, dass UC-A bis UC-E in Mattermost alarmieren. Ein Alarm braucht 1–6 Minuten, deshalb werden alle Auslöser **vor** der Aufnahme gestaffelt gestartet. Die 60 Sekunden zeigen dann den Kanal `alerts` mit frischen Firing- (und ein paar Resolved-)Meldungen, die Regel-Quelle und die Auslöser mit Zeitstempel. Im Video offen sagen, dass vorher ausgelöst wurde.

**Keine Secrets im Bild:** Grafana Contact Point, Kibana Connector, Mattermost Integrations/Webhooks und System Console nicht öffnen. Keine `.env` anzeigen, kein `cat`, kein `docker inspect`. Lesezeichenleiste und Benachrichtigungen ausblenden.

## 1. Vorbereitung (ca. 15 Minuten vor der Aufnahme)

Vorab (T−10 min):

- [ ] Mattermost `http://192.168.120.60:8065` als `saii-admin` einloggen (Passwort aus `~/.config/saii/mattermost.env`, vor der Aufnahme einloggen), Team SAII, Kanal `alerts`.
- [ ] Tabs: Grafana `:3000` → Alerting → Alert rules (Ordner SAII), Kibana `:5601` → Stack Management → Rules. Terminal mit `ssh vmadmin@192.168.120.60`.
- [ ] Ausgangslage prüfen: alle Regeln Normal, `uptime` Load < 1, `cd ~/SAII_Zeiterfassung && docker compose ps` → zeiterfassung `healthy`, `docker exec zeiterfassung stat -c '%a %U' /data` → `755 appuser`.

Ablauf (T = Start, Zeiten aus P1–P4 im Handoff):

| T | Aktion (auf LM2, ausser SSH) | Erwartet in Mattermost |
| --- | --- | --- |
| 0:00 | `logger -t tag12-video "UC-C/B docker stop"; docker stop zeiterfassung` | ≈ 2:00 FIRING ZeiterfassungDown (UC-C) + ZeiterfassungUnhealthy (UC-B) |
| ≈ 2:30 | sobald beide da: `docker compose up -d zeiterfassung`, warten bis `healthy` | ≈ 7:30 RESOLVED Down + Unhealthy |
| 3:00 | `logger -t tag12-video "UC-D /data read-only"; nohup ~/tag12-p3-fault.sh > ~/tag12-video-p3.out 2>&1 &` (Traffic sofort, `chmod 555 /data` nach 2 min) | ≈ 6:00 FIRING Zeiterfassung Serverfehler (ELK) ×3 (UC-D), ≈ 7:00 UC-B nochmals |
| ≈ 7:00 | Fix von Hand: `docker exec -u 0 zeiterfassung chmod 755 /data` | ≈ 11:00 FIRING ZeiterfassungHighErrorRate (UC-D Grafana, kommt erst nach dem Fix) |
| 8:00 | `logger -t tag12-video "UC-A SSH"`, dann **vom Laptop** 4 Logins mit falschem Passwort (Block unten) | ≈ 9:00 FIRING LM2 SSH-Fehlversuche (UC-A) |
| 9:30 | `logger -t tag12-video "UC-E CPU"; nohup timeout 300 yes >/dev/null 2>&1 &` | ≈ 11:30 FIRING LM2HighCpuUsage (UC-E) |
| ≈ 11:30 | sobald UC-E und HighErrorRate da sind: **Aufnahme starten** | |

SSH-Fehlversuche vom Laptop (über Tailscale, LM2 sieht Quell-IP 192.168.110.70):

```bash
ASK=$(mktemp); printf '#!/bin/sh\necho falsch\n' > "$ASK"; chmod 700 "$ASK"
for i in 1 2 3 4; do
  SSH_ASKPASS="$ASK" SSH_ASKPASS_REQUIRE=force ssh -o PreferredAuthentications=password \
    -o PubkeyAuthentication=no -o NumberOfPasswordPrompts=1 saii-angreifer@192.168.120.60 true
  sleep 2
done; rm -f "$ASK"
```

Warnungen:

- **LM2 hat 1 vCPU.** CPU-Last immer zuletzt starten, nie zwei Lasten gleichzeitig. Unter Last laufen Kibana-Regeln verzögert.
- **ELK-Stack nicht neu starten** (`make elk-up`, `docker compose restart` im `logging/`): Load steigt auf ≈ 10, Kibana braucht Minuten, und UC-E feuert ungewollt.
- Nie `docker compose down -v` (löscht Volumes). P1 und P3 nicht überlappen: `chmod` braucht den laufenden Container.
- Fehlt eine Meldung nach der erwarteten Zeit + 2 min: nicht nochmals auslösen, zuerst Grafana/Kibana-Regelstatus prüfen.

## 2. Drehbuch (60 Sekunden)

| Sek. | Bild | Text (gesprochen) |
| --- | --- | --- |
| 0–5 | Mattermost, Kanal `alerts`, oben die neuesten Meldungen | «Ich bin Yanick Minder, SAII. Das ist unser Mattermost-Kanal alerts auf LM2.» |
| 5–15 | zu Down/Unhealthy Firing und Resolved scrollen, kurz auf «Was/Wo/Seit» zeigen | «Die Alarme habe ich vor rund zehn Minuten ausgelöst. Container gestoppt: UC-C Down und UC-B Unhealthy feuern, nach dem Neustart kommt Resolved.» |
| 15–24 | Kibana-Meldungen «Serverfehler (ELK)» und Grafana «HighErrorRate» | «UC-D: Ich habe /data read-only gesetzt. Kibana meldet die Serverfehler pro Pfad, Grafana die Fehlerquote.» |
| 24–32 | Meldung «LM2 SSH-Fehlversuche», Trefferzeilen | «UC-A: vier SSH-Logins mit falschem Passwort. Kibana meldet Host, Person, Quell-IP und Zeit.» |
| 32–38 | Meldung «LM2HighCpuUsage», Messwert 100 | «UC-E: CPU-Last auf LM2, Grafana meldet über 85 Prozent.» |
| 38–46 | Grafana Alert rules, Ordner SAII (Firing/Normal sichtbar), dann Kibana Rules | «Die Regeln: vier in Grafana, zwei in Kibana, beide senden an denselben Kanal.» |
| 46–56 | Terminal: `journalctl -t tag12-video --since today -o short` | «Hier die Auslöser mit Zeitstempel, passend zu den Meldungen.» |
| 56–60 | zurück zu Mattermost | «Alle fünf Use Cases alarmieren. Danach stelle ich alles wieder her.» |

Alternative (Annahme: Lehrperson akzeptiert Schnitte, vorher nachfragen): den ganzen Ablauf ab T 0:00 mit sichtbarer Uhr aufnehmen (Mattermost und Terminal nebeneinander) und auf 60 Sekunden schneiden, Wartezeiten mit 2× bis 10× Tempo, jeder Auslöser und jede Firing-Meldung in Echtzeit. Ehrlicher, aber mehr Schnittaufwand.

## 3. Nachher

- [ ] `pkill -x yes` (endet sonst nach 5 min von selbst), `uptime` → Load sinkt.
- [ ] `pkill -f tag12-p3-fault.sh` (stoppt den Traffic, das Skript würde sonst noch ≈ 20 min laufen).
- [ ] `docker exec zeiterfassung stat -c '%a %U' /data` → `755 appuser`, sonst `docker exec -u 0 zeiterfassung chmod 755 /data`.
- [ ] `docker compose ps` → zeiterfassung `healthy`, `curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8080/health` → 200 (Port anpassen, falls anders gemappt).
- [ ] Nach ≈ 5–10 min: in Mattermost für jede Firing-Meldung ein Resolved, alle Regeln Normal.
- [ ] Video speichern als `f_you_goethe_26a_SAII_VideoProof_Minder.mp4` (Name angenommen) und in Teams, Ordner Tag12, ablegen. Vorher einmal ganz anschauen: keine URL mit `/hooks/`, kein Passwort im Bild, Länge ≤ 60 s.
