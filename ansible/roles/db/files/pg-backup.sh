#!/bin/bash
set -euo pipefail
umask 027

BACKUP_DIR="/var/backups/postgres"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
DUMP_FILE="${BACKUP_DIR}/technoapp_${TS}.dump"

pg_dump -Fc -d technoapp -f "${DUMP_FILE}.tmp"
mv "${DUMP_FILE}.tmp" "${DUMP_FILE}"
(cd "${BACKUP_DIR}" && sha256sum "$(basename "${DUMP_FILE}")" > "$(basename "${DUMP_FILE}").sha256")

find "${BACKUP_DIR}" -maxdepth 1 -type f -mtime +7 -delete
