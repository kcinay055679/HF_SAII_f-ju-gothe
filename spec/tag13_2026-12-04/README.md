# Tag 13 · 04.12.2026 · Backup, Restore und Testvorbereitung

Source: `docs/General/TAG 13 - 04.12.2026/SAII_Tag13_Backup_Restore_Testvorbereitung_final.pptx` (20 slides), `docs/General/TAG 13 - 04.12.2026/Gruppenauftrag/SAII_Tag13_Gruppenarbeit_Backup_v2.docx` (+ same as `.pdf`). Arrived as `~/Downloads/OneDrive_2026-12-04(1).zip`.

## Ziel

Prove the Zeiterfassung can be recovered: tell data, configuration and secrets apart in a backup plan, create a reproducible backup, run and document a restore, and rate RTO and RPO. "Ein Backup zählt erst nach einem erfolgreichen Restore-Test." Second half: scope and format of Test 2 (45 min, paper, individual, 2 own A4 pages as Spicker; topics Docker/Kubernetes, GitOps, Observability, Security, Recovery, Architektur; tasks: 5 weighted multiple-choice questions by the 5-3-3-1-0 method, draw a network plan for a case study, propose an install path for a customer app, label components and data flows, justify decisions).

## Aufträge

1. **Gruppenarbeit: Backup & Restore** (docx; done outside the classroom while the exam runs, "Zurück im Zimmer um: ___"):
   - Teil A: Frage 1 backup types (voll, inkrementell, differenziell) with what/pro/con, plus the restore chain question; Frage 2 how each person's employer backs up; Frage 3 own data and the 3-2-1 rule
   - Teil B (Fallstudie): Aufgabe 4 compute actual RTO/RPO (volume deleted Fri 16:30, last backup Thu 23:00, back 18:15; customer wants RTO ≤ 1 h, RPO ≤ 1 h during office hours); Aufgabe 5 backup table per component (Zeiterfassung, Mattermost, Grafana, Elasticsearch, compose files, secrets); Aufgabe 6 backup plan; Aufgabe 7 restore runbook in 5 steps with a success criterion
   - Aufgabe 8: Teil A + B on one slide or A4 page as PDF `TeamName_Klasse_SAII_Tag13.pdf` in the Teams folder "Tag 13"; short presentation after the exam
2. **Your Turn: Restore-Test** ("PROJEKTAUFTRAG"):
   - back up the relevant Zeiterfassung data
   - document the before state with two test entries
   - trigger a controlled data loss
   - restore and measure the duration
   - record RTO, actual data loss and an improvement
3. **Your Turn: Testvorbereitung** ("PROJEKTAUFTRAG"):
   - finish two A4 pages of Spicker
   - sketch the project's network architecture from memory
   - write five exam questions for another team, swap, answer without internet
   - keep unclear topics as a personal Lernliste

Reference from the slides:

```text
Backup scope   Daten: Zeiterfassung DB/volume, Mattermost DB + uploads, Elasticsearch only per retention decision
               Konfig: Compose/Kubernetes/GitOps manifests, Grafana/Kibana dashboards + alert rules, secret names + how to get them back
Backup-Plan    objects + owners · target outside the running system · interval from RPO · retention + encryption · restore date + success criteria
Restore proof  record start data → backup → change data on purpose → restore → compare with target state
Demo           test entries → timestamped backup → delete entries / swap volume → restore by runbook → check entries, login, health
RTO            max. accepted recovery time, measured from the outage, runbook + automation drive it
RPO            max. accepted data loss, backup interval drives it, the last usable backup counts
5-3-3-1-0      5 questions × 5 answers, mark exactly one: most complete 5, two defensible 3 each, superficial 1, wrong 0
Spicker        own overviews, commands with purpose, components + ports sketch, troubleshooting order, RTO/RPO, GitOps, alert states, data flow
```

## Abgaben

Slide 19 "Abgabe Tag 13": Restore-Protokoll mit gemessener Dauer · Vorher-Nachher-Nachweis · RTO/RPO-Bewertung · aktualisierte Risikoliste · persönliche Testvorbereitung abgeschlossen.

| Abgabe | Format | File name | Who | Channel | Deadline |
| --- | --- | --- | --- | --- | --- |
| Gruppenarbeit summary (Teil A + B on one slide or A4) | PDF | `TeamName_Klasse_SAII_Tag13.pdf` → `f_you_goethe_26a_SAII_Tag13.pdf` | group | Teams, folder "Tag 13" | before the presentation after the exam, 04.12. |
| Backup-/Restore-Protokoll with measured duration, Vorher-Nachher-Beleg, RTO/RPO-Bewertung | not specified; PDF assumed | `f_you_goethe_26a_SAII_Restore_Protokoll.pdf` (assumed) | group | Teams project folder | not stated, assumed 11.12.2026 |
| Updated Risikoliste | not specified; PDF assumed | `f_you_goethe_26a_SAII_Risikoliste.pdf` (assumed) | group | Teams project folder | not stated, assumed 11.12.2026 |
| Lernliste | not specified | not stated | each person (assumed) | Teams project folder | not stated, before Test 2 |
| Spicker | 2 A4 pages | none | each person | not handed in | Test 2 |

## Status

- [x] Gruppenarbeit filled: [`work/f_you_goethe_26a_SAII_Tag13_Gruppenarbeit_Backup.odt`](work/) (Yanick's parts done, the `.docx` is the older draft). Yogani's answers from the Teams copy, Aufgabe 6 "Speicherziel" corrected to LM1 pulling. Open: "zurück im Zimmer um"
- [x] Gruppenarbeit summary PDF (one A4) from [`work/tag13-a4.typ`](work/tag13-a4.typ)
- [ ] Summary PDF handed in via Teams folder "Tag 13"
- [x] Backup, pull and restore scripts in `zeiterfassung/backup/` (app `b883fae`), tested locally on a throwaway instance with a stub `age`: backup, volume deleted, restore in 4 s, Stamp after the backup lost as expected
- [ ] Backup set up on the VMs: age key, `age` on LM1/LM2, cron on both, LM1 read-only key on LM2 (steps in `zeiterfassung/backup/README.md`)
- [ ] Restore-Test on LM2: two test Stamps before, controlled loss, restore, duration measured
- [ ] Backup-/Restore-Protokoll with Vorher-Nachher-Beleg and RTO/RPO-Bewertung
- [x] Restore runbook `zeiterfassung/monitoring/runbooks/zeiterfassung-restore.md`
- [ ] Risikoliste updated
- [ ] Lernliste in Teams
- [ ] Spicker (2 × A4), not handed in
- [ ] Abgaben handed in via Teams

## Ergebnisse

[`abgaben/tag13_2026-12-04/`](../../abgaben/tag13_2026-12-04/)

- `f_you_goethe_26a_SAII_Tag13.pdf`: Aufgabe 8, Teil A + B on one A4 page

## Working files

Drafts go to [`work/`](work/). Spec for this Tag: [`spec.md`](spec.md).

## Erkenntnisse

- Test 2: the SAII Modulplan has 04.12. "Test 2 / Reserve", the A&C plan has 11.12. "Test 2 & Projekt-Gate". The Gruppenarbeit sheet says the exam runs in the classroom while the group works outside, so at least part of the class writes Test 2 today. See [LEARNINGS](../LEARNINGS.md).
- The slides' demo checks "Login" after the restore. App v1.5 has no login (ADR-0004), our check is `/health`, the Status board and a new Stamp.
- The slides ask for an "aktualisierte Risikoliste", but no earlier Tag in our tracking asked for a first one (the A&C plan lists "risk list" on 04.12.). Assumed to be new.
