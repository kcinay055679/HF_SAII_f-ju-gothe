# Tag 09 · 06.11.2026 · GitOps, CI, Monitoring

Source: `docs/General/SAII_Tag9_final.pdf`

## Ziel

Understand GitOps with Argo CD, CI vs CD, and monitoring with Prometheus, Grafana and ELK. Use that to research what the Zeiterfassung should be monitored on, update the network and data flow plans for monitoring and the new Smartlearn project environment, and start the app's Docker image.

## Aufträge

1. **Catch-up for anyone absent**: the Tag 08 Aufträge (team, plans, Ablaufplan + Git). See [tag08](../tag08_2026-10-30/README.md).
2. **Recherche**:
   - How can Kubernetes or Docker be monitored with Prometheus, Grafana and the ELK stack?
   - What would we monitor in our Zeiterfassung, and how?
   - Explain best practices so the customer understands them. Input from the slides: the golden signals latency, traffic, errors and saturation. For the Zeiterfassung that means response time, request rate, HTTP errors and CPU or DB load.
3. **Überarbeiten**:
   - adapt the network plan and the data flow plan to the new monitoring knowledge
   - research the new Smartlearn environment "Projekt SAII HS2026" and adapt the network plan to it
4. **Starten**: build the Zeiterfassung app with Docker for our image. No Abgabe.

## Abgaben

| Abgabe | Format | Who | Channel | Deadline |
| --- | --- | --- | --- | --- |
| Recherche | 1 A4 with sketch + text, **plus a video of max 2.5 min** | group, 1 person submits | Teams | end of lesson |
| Netzwerkplan + Datenflussplan, revised | `.drawio` or `.visio` (no PDF-only) | group, 1 person submits | Teams | end of lesson |
| App with Docker | – | – | – | no Abgabe |

## Status

Re-checked 04.12.2026 item by item against `abgaben/`, the repo and the Teams download (every file in `abgaben/tag09_2026-11-06/` is byte-identical in the Teams folder "Abgaben Tag9 - Recherche + Überarbeiteter NW Plan V2").

- [x] Recherche A4 (sketch + text): `f_you_goethe_26a_SAII_Recherche_Monitoring.pdf` in abgaben (source `work/recherche-a4.typ`). One A4 page with the monitoring sketch, Kubernetes/Docker monitoring, golden signals and alert rules. In Teams.
- [ ] Recherche video ≤ 2.5 min: open. Script `work/video-skript.md` (~1:40) exists, but no recording anywhere: no MP4 in `abgaben/`, none in the Teams download.
- [x] Netzwerkplan v2, PDF only: `f_you_goethe-Netzwerkplan.drawio.pdf`, in Teams. Superseded by v3, because the slides ask for `.drawio`/`.visio`, not PDF only.
- [x] Netzwerkplan v2 `.drawio`: recovered from the PDF metadata into [`spec/diagrams/netzwerkplan.drawio`](../diagrams/netzwerkplan.drawio). Working source only, not an Abgabe.
- [x] Netzwerkplan adapted to the Smartlearn project environment (in v3, facts in [NETWORK.md](../NETWORK.md)): v3 PDF shows the 10.50.0.0/16 uplink, LAN 192.168.110.0/24 and DMZ 192.168.120.0/24 plus the monitoring components.
- [x] Datenflussplan with monitoring: `.drawio` + PDF (exported by draw.io, source embedded) in abgaben, Prometheus/Grafana/ELK flows in the PDF. In Teams.
- [x] App with Docker: multi-stage `zeiterfassung/app/Dockerfile` (build, test, runtime stages, `EXPOSE 8080`, [ADR-0006](../adr/0006-container-port-8080.md)). No Abgabe asked.
- [x] Netzwerkplan v3: `.drawio` + PDF (exported by draw.io, source embedded) in abgaben. In Teams.
- Auftrag 1 (catch-up of Tag 08 for those absent): done through [tag08](../tag08_2026-10-30/README.md). Its Datenflussplan went into the Tag 9 Teams folder.

## Ergebnisse

[`abgaben/tag09_2026-11-06/`](../../abgaben/tag09_2026-11-06/). All files below are in Teams (checked 04.12. against the Teams download, byte-identical):

- `f_you_goethe-Netzwerkplan.drawio.pdf`: Netzwerkplan v2, PDF only (handed in 06.11), superseded by v3
- `f_you_goethe_26a_SAII_Recherche_Monitoring.pdf`: Recherche A4 (sketch + text)
- `f_you_goethe_26a_SAII_Netzwerkplan_v3.drawio`: Netzwerkplan v3, source
- `f_you_goethe_26a_SAII_Netzwerkplan_v3.pdf`: Netzwerkplan v3, PDF with the source embedded
- `f_you_goethe_26a_SAII_Datenflussplan.drawio`: Datenflussplan with monitoring, source (also covers Tag 08)
- `f_you_goethe_26a_SAII_Datenflussplan.pdf`: Datenflussplan, PDF with the source embedded
- not handed in: the Recherche video (MP4, ≤ 2:30), planned as `f_you_goethe_26a_SAII_Recherche.mp4`

## Working files

Remaining work is specified in [spec.md](spec.md). [`work/`](work/) holds drafts for this Tag (Recherche notes, video script). Final versions go to `abgaben/tag09_2026-11-06/`.

## Erkenntnisse

- The network plan source is lost, port conflict, app baseline vs requirements: see [LEARNINGS](../LEARNINGS.md).
- The Teams folder for Tag 9 holds no video at all, so the Recherche Abgabe is only half handed in four weeks after the deadline ("end of lesson" 06.11.).
