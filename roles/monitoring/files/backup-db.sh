#!/bin/bash
set -euo pipefail

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/mnt/db_backups"
DB_HOST="192.168.100.89"
DB_USER="backup"
DB_PASS="BackupPass123!"
DB_NAME="wordpress"
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${DATE}.sql.gz"

mysqldump -h "${DB_HOST}" -u "${DB_USER}" -p"${DB_PASS}" "${DB_NAME}" | gzip > "${BACKUP_FILE}"

find "${BACKUP_DIR}" -name "${DB_NAME}_*.sql.gz" -mtime +7 -delete

echo "Backup OK: ${BACKUP_FILE}"
