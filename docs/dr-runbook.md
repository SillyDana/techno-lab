# Disaster Recovery (DR) Runbook

## Measured Objectives
- **RPO:** `24 h` (`db-backup.timer` daily; `db-backup-sync.timer` daily `02:00:00 UTC`).
- **RTO (live DB restore):** `12.6 s` (checksum + fetch + DROP/CREATE + `pg_restore`).
- **Cold rebuild (Rehearsal #1, 2026-12-20):** Empty S3 state -> `terraform apply` + `ansible-playbook site.yml` (`failed=0`, HTTPS cert auto-reissued).

## Restore Database from `bastion-01:/var/backups/db/`
1. Verify SHA-256 and fetch latest dump from `bastion-01`:
   - `cd ~/techno-lab/ansible && mkdir -p /tmp/dr-restore`
   - `ansible bastion-01 -b -m shell -a 'cd /var/backups/db && LATEST=$(ls -t *.dump | head -n 1) && sha256sum -c "${LATEST}.sha256" && cp "$LATEST" /tmp/dr-latest.dump'`
   - `ansible bastion-01 -b -m fetch -a "src=/tmp/dr-latest.dump dest=/tmp/dr-restore/dr-latest.dump flat=yes"`
   - `ansible bastion-01 -b -a "rm -f /tmp/dr-latest.dump"`
2. Copy to `db-01` and run `pg_restore`:
   - `ansible db-01 -b -m copy -a "src=/tmp/dr-restore/dr-latest.dump dest=/tmp/restore.dump owner=postgres group=postgres mode=0600"`
   - `ansible db-01 -b -m shell -a 'cd /tmp && sudo -u postgres psql -c "DROP DATABASE IF EXISTS technoapp;" && sudo -u postgres psql -c "CREATE DATABASE technoapp OWNER appuser;" && sudo -u postgres pg_restore -d technoapp /tmp/restore.dump && rm -f /tmp/restore.dump'`
   - `rm -rf /tmp/dr-restore`
3. Verify row count and `curl --cacert artifacts/tls/ca.crt https://<app-ip>/health`.

## Total Rebuild
1. Ensure `mgmt_cidr` in `terraform/terraform.tfvars` matches your current public IPv4.
2. Run `terraform -chdir=terraform apply`, then `cd ansible && ansible all -m wait_for_connection -a "timeout=180" && ansible-playbook site.yml`.

## Cold Rehearsal #2 (2026-12-21, fresh `git clone` -> `/tmp/techno-lab-rehearsal`)
- `terraform apply` from empty S3 state: **`26.3 s`** (`bastion-01`: `51.20.115.34`, `app-01`: `13.61.16.152`).
- 2nd `ansible-playbook site.yml`: **`changed=0`**, `failed=0`, `unreachable=0` on all 4 nodes (including `sudo NOEXEC:`).
- Full reachability matrix verified: `docs/evidence/reachability-matrix.txt`.
- Full reboot test (`FR-20`): `bastion-01` (21 s), `app-01` (24 s), `logs-01` (23 s), `db-01` (19 s) all returned with `nftables`, `wg0`, `rsyslog`, `auditd`, and `postgresql` active (`docs/evidence/reboot-test.txt`).
