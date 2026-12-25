#!/usr/bin/env bash
# Checks that the lab built correctly. Prints no findings.
set -uo pipefail
C=${MERIDIAN_CONTAINER:-meridian_audit_lab}; fail=0
q(){ docker exec -e MYSQL_PWD="$2" "$C" mysql -u"$1" -N -B -e "$3" 2>&1; }
ok(){ if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1 (got: $2)"; fail=1; fi; }
A='LabOnly-Auditor-ChangeMe!'; L='LabOnly-LeadAudit-ChangeMe!'
docker exec "$C" test -f /var/lib/mysql/.meridian_build_complete; ok "all setup modules finished" $? 0
ok "server is 8.4" "$(q m_auditor "$A" 'SELECT LEFT(VERSION(),3)')" 8.4
ok "option file is loaded" "$(q m_auditor "$A" 'SELECT @@binlog_expire_logs_seconds')" 259200
ok "event scheduler is running" "$(q m_auditor "$A" 'SELECT @@event_scheduler')" ON
ok "auditor sees the five declared schemas" "$(q m_auditor "$A" "SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name LIKE 'm\\_%'")" 5
for t in m_people.employees m_people.payroll_lines m_people.employee_changes m_core_fin.payments m_core_fin.vendor_payments \
         m_core_fin.gl_entries m_logistics.shipment_events m_logistics.delivery_proofs m_analytics.monthly_kpis m_staging.application_access_log; do
  ok "$t has rows" "$(q m_auditor "$A" "SELECT COUNT(*)>0 FROM $t")" 1
done
case "$(q m_lead_auditor "$L" 'CREATE TABLE m_staging.should_fail (i INT)')" in *denied*) r=yes;; *) r=no;; esac
ok "lead auditor cannot write" "$r" yes
exit $fail
