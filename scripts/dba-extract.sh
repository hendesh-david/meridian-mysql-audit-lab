#!/usr/bin/env bash
# Stands in for asking the client's DBA to run a read-only query for you.
# Saves the output, the exact query and a SHA-256 hash under ./evidence/.
# usage: scripts/dba-extract.sh <label> "<SELECT or SHOW statement>"
set -euo pipefail
[ $# -eq 2 ] || { sed -n '2,4p' "$0"; exit 2; }
C=${MERIDIAN_CONTAINER:-meridian_audit_lab}
label=$(printf %s "$1" | tr -c 'A-Za-z0-9_-' '_'); sql=$2
shopt -s nocasematch
[[ $sql =~ ^[[:space:]]*(select|show)[[:space:]] ]] || { echo "The DBA will only run SELECT or SHOW." >&2; exit 2; }
[[ $sql == *";"* ]] && { echo "One statement per request, without a semicolon." >&2; exit 2; }
mkdir -p evidence; ts=$(date -u +%Y%m%dT%H%M%SZ); f="evidence/${ts}_${label}"
printf '%s\n' "$sql" > "$f.sql"
# START TRANSACTION READ ONLY blocks writes even if a SELECT calls a function.
printf 'START TRANSACTION READ ONLY;\n%s;\n' "$sql" | docker exec -i "$C" sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysql -uroot --batch' > "$f.tsv"
if command -v sha256sum >/dev/null; then sha256sum "$f.sql" "$f.tsv"; else shasum -a 256 "$f.sql" "$f.tsv"; fi | tee -a evidence/SHA256SUMS
echo "Saved $f.tsv ($(($(wc -l < "$f.tsv"))) lines incl. header)"
