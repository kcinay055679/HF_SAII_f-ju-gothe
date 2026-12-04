# Spec Tag 13 · Backup, Restore und RTO/RPO

Day README: [README.md](README.md). Written 04.12.2026, confirmed by Yanick the same day. D3 changed while writing the scripts, see there.

## Goal

The Zeiterfassung on LM2 can be restored from a backup that lives outside LM2, within the customer's RTO ≤ 1 h and RPO ≤ 1 h during office hours. One restore is run, timed and documented with a before/after proof. The Gruppenarbeit answers and the restore runbook describe the same setup.

## Decisions

| # | Decision |
| --- | --- |
| D1 | Backup type: full backup of the SQLite DB every hour 07:00–19:00 plus nightly 23:00. The DB is a few MB, incremental would only complicate the restore. Worst case data loss 59 min. |
| D2 | Method: SQLite online backup (`sqlite3.Connection.backup` via the app image's Python), never a plain file copy, the DB runs in WAL mode. |
| D3 | Target: LM1, which **pulls** from LM2 over `rsync`/SSH with a key restricted to `rrsync -ro` on the backup folder. Was "LM2 pushes to LM1", but the firewall blocks DMZ → LAN ([NETWORK.md](../NETWORK.md)); pull is also safer, a hacked LM2 can't delete the copies on LM1. Weekly an extra copy outside the school infrastructure (3-2-1), not set up yet. |
| D4 | Retention: hourly 48 h, daily 14 days, weekly 8 weeks, pruned by the backup script. |
| D5 | Encryption with `age` before the archive leaves LM2; key and `.env` files in the team password manager, never next to the backup or in Git. |
| D6 | Config (compose, Prometheus, Grafana provisioning, runbooks, Kibana setup scripts) is backed up by Git. Mattermost: nightly `pg_dump` + `tar` of `mattermost-data`/`mattermost-config`. Elasticsearch: daily `_snapshot`, 7 days. |
| D7 | Restore check (no login in v1.5): `/health` 200, container `healthy`, Stamps up to the backup time visible on the Status board, a new Stamp succeeds, `ZeiterfassungDown` resolves in Mattermost. Target restore time < 15 min. |

## Implementation

All code in `zeiterfassung/` on the laptop, pushed, then `git pull` on LM2 (`~/SAII_Zeiterfassung`).

1. `backup/backup-zeiterfassung.sh` (LM2): online backup of `/data/zeiterfassung.db` from the running container, integrity check, `age`-encrypt to `~/backups/zeiterfassung/zeiterfassung-YYYYMMDD-HHMM.db.age`, keep 24 h. Cron per D1.
1b. `backup/pull-backups.sh` (LM1): pull per D3, prune per D4. Cron at :15.
2. `backup/restore-zeiterfassung.sh`: stop app, fetch + decrypt a named backup, recreate volume `zeiterfassung_zeiterfassung-data`, copy as `/data/zeiterfassung.db`, delete `-wal`/`-shm`, `chown 10001:10001`, start, run the checks of D7, print the duration.
3. Runbook `monitoring/runbooks/zeiterfassung-restore.md` (German), the 5 steps from Aufgabe 7.
4. Restore-Test on LM2: two test Stamps (before state with screenshot + DB row count), backup, delete the volume, restore, compare, measure time from deletion to `/health` 200.

## Verification

- Before/after: Status board screenshots and `SELECT COUNT(*)` before deletion and after restore match.
- Time: timestamps from the script output, RTO measured from `docker volume rm` to the first `/health` 200.
- Mattermost shows `ZeiterfassungDown` Firing and Resolved for the test.

## Open

- Where does the off-site copy go (school OneDrive/Teams vs. personal drive)? Needs a decision, secrets stay encrypted either way.
- Team members' names for "Verantwortlich/Stellvertretung" and Frage 2/3 of the Gruppenarbeit.
