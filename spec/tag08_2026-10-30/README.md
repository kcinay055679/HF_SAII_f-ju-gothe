# Tag 08 · 30.10.2026 · Projektstart

Source: the "Projektauftrag" part of `docs/General/SAII_Tag9_final.pdf`, repeated there for anyone who was absent. There are no separate Tag 8 slides in `docs/`.

## Ziel

Start the customer project: form the team, plan the architecture as a network plan and a data flow plan, and plan the work packages plus Git setup.

## Aufträge

1. **Gruppenbildung**: send the team name, class and members to the lecturer via Teams.
2. **Netzwerkplan und Datenflussplan** (45 min): architecture for Kali, LM1, Git/registry and LM2. Must show:
   - systems involved
   - communication directions
   - interfaces and ports
   - where code, images and configuration live
   - the path from commit to alert
   - open assumptions
   - application, monitoring and Mattermost marked
   - the data flow plan also shows login, stamping and access
3. **GIT aufbauen + Kurzplanung Arbeitspakete**: a short sequence of work steps, and set up Git.

## Abgaben

| Abgabe | Format | File name | Who | Channel |
| --- | --- | --- | --- | --- |
| Team members | Teams message | – | 1 per team | Teams |
| Netzwerkplan | hand-drawn photo **and** the original as `.drawio`/`.visio` + PDF | `Team-Name_Klasse_SAII.xyz` | 1 per team | Teams |
| Datenflussplan | as above | `Team-Name_Klasse_SAII.xyz` | 1 per team | Teams |
| Ablaufplan | any | `Teamname_Klasse_SAII_AblaufProjekt.xyz` | 1 per team | Teams |

Group work is allowed, but every member has to rebuild everything in their own environment.

## Status

- [x] Team formed and registered: f_you_goethe, 26a. The lecturer only creates a team's Teams group once the team has sent its members (Tag 9 slides), and our Teams group holds the Abgaben folders for Tag 8 to 12 (Teams download, 04.12.)
- [x] Netzwerkplan v1, hand-drawn photo: `Bild-20261030-141717-cd69c3cf_3898.jpeg`, byte-identical in the Teams folder "Abgaben Tag8"
- [x] Netzwerkplan v1 as `.drawio` + PDF: superseded, not redone. The first drawio version (`abgaben/tag09_2026-11-06/f_you_goethe-Netzwerkplan.drawio.pdf`, v2) and v3 were handed in in the Teams folder "Abgaben Tag9" (byte-identical, 04.12.)
- [x] Datenflussplan: one plan for Tag 8 and Tag 9 (see [spec.md](spec.md)), `abgaben/tag09_2026-11-06/f_you_goethe_26a_SAII_Datenflussplan.drawio` + `.pdf`, byte-identical in the Teams folder "Abgaben Tag9". It covers commit to alert, login, stamping, Admin access, storage locations and open assumptions
- [x] Grober Ablaufplan: `f_you_goethe_grober-ablaufplan.pdf`, byte-identical in the Teams folder "Abgaben Tag8"
- [x] Git set up: project repo `HF_SAII_f-ju-gothe` + app repo `SAII_Zeiterfassung` (submodule), cloned on LM1. Write access for the other members isn't part of the Tag 8 Abgabe; on 04.12. both repos still had only the owner as collaborator and no open invitations (`gh api .../collaborators`). Tracked in STATUS work package 02

Closed 04.12.2026: all Aufträge done, all Abgaben handed in (Teams download verified)

## Ergebnisse

Remaining work was specified in [spec.md](spec.md); all of it is covered except member write access (STATUS work package 02).

[`abgaben/tag08_2026-10-30/`](../../abgaben/tag08_2026-10-30/), both handed in via Teams ("Abgaben Tag8"):

- `Bild-20261030-141717-cd69c3cf_3898.jpeg`: Netzwerkplan v1, hand-drawn (zones, LM1, Git, CI, registry, LM2 cluster with monitoring and Mattermost webhook)
- `f_you_goethe_grober-ablaufplan.pdf`: Ablaufplan with 13 work packages

Handed in with Tag 09 ([`abgaben/tag09_2026-11-06/`](../../abgaben/tag09_2026-11-06/), Teams "Abgaben Tag9"): the Datenflussplan and the drawio Netzwerkplan that replace the missing Tag 8 originals.

## Erkenntnisse

- Day numbering differs from the module plans, see [LEARNINGS](../LEARNINGS.md).
- The Teams folder "Abgaben Tag8" is named "Datenfluss, Netzwerkplan v1 & Grober Ablaufplan" but holds no Datenflussplan; it sits in "Abgaben Tag9". If the lecturer looks for it under Tag 8, point to Tag 9.
- The Ablaufplan file name `f_you_goethe_grober-ablaufplan.pdf` doesn't follow the asked `Teamname_Klasse_SAII_AblaufProjekt.xyz`. Already handed in, not worth resubmitting.
