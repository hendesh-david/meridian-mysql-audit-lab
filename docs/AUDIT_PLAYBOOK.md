# Meridian Logistics — Auditor's Field Playbook

## Your Role
You are an independent IT auditor engaged to assess a MySQL 8.4 Community Server supporting a regional freight and logistics company. Management has declared five schemas: `m_people`, `m_core_fin`, `m_logistics`, `m_analytics`, and `m_staging`. You have been issued the restricted `m_auditor` account first, with `m_lead_auditor` available for wider read-only checks. Management's documents are in `client-pack/`: they give you the criteria and a set of claims to test. You must determine whether the available audit evidence is complete and whether database security and data-integrity controls are suitably designed and operating.

Do not assume every anomaly is a confirmed incident. Distinguish a configuration weakness, a design gap, a suspicious indicator, a confirmed unauthorized event, and a business-process exception. Preserve evidence and validate each conclusion.

## Rules of Engagement
- Work only on the isolated Meridian Docker lab container (`127.0.0.1:3307`) or disposable lab VM.
- Begin read-only. Use a separate controlled test session for write/trigger/PITR exercises.
- Do not disable or drop any scheduled event until its definition, `DEFINER`, `LAST_EXECUTED`, and target row counts have been preserved as evidence.
- Where your accounts can't see something, ask the DBA: `scripts/dba-extract.sh <label> "<SELECT or SHOW ...>"` runs one read-only query as root and saves the output with a hash. Don't log in as root for your own testing.
- Do not drop users or objects during evidence collection. Locking, disabling, and cleanup are separate controlled actions (reset the container cleanly via `docker compose down -v && docker compose up -d --build --wait`).
- Record query text, execution identity, timestamp, result count, result location, and any limitations.
- Use synthetic records only. Do not copy the scripts or starter credentials into a real environment.
- Never report `LAST_EXECUTED` or a row in a synthetic access log as proof by itself that data was successfully read or exfiltrated.

---

## Mission 0 — Planning and Risk Assessment
**Objective:** Decide what to test, against which criteria, and how much of it.

**Procedures:**
1. Read `client-pack/` and list every criterion you can cite (policy clause, delegation limit, approved setting, control total).
2. Write a one-page scope memo: systems, period, exclusions, access limits, and what the build date of the lab prevents you from concluding.
3. Rank risks by likelihood and impact, and tie each planned test to a risk.
4. Decide where you will test the full population and where you will sample. For samples, record the population, size, method and seed so someone else can redraw the same items.
5. List the management statements and prior findings you will test, and the evidence each one needs.

**Evidence:** Scope memo, risk register, test plan, information request list.
**Questions:** Which risks can't be tested from inside the database? Which client document would change your conclusion if it turned out to be wrong?

---

## Mission 1 — Scope Completeness and Data Ownership
**Objective:** Establish the full database scope and determine whether all schemas and sensitive data stores are authorized.

**Procedures:**
1. Record `CURRENT_USER()`, `USER()`, active roles, and server identity.
2. Run `SHOW DATABASES` as `m_auditor`, then compare against `m_lead_auditor` (zero write privileges).
3. Compare actual schemas against the management-declared list in this brief. Then test `m_lead_auditor` itself: for each object type, check whether an empty result means "none exist" or "not visible to me", and ask the DBA for what you can't see.
4. Inventory tables, views, routines, triggers, and events in every discovered schema.
5. Identify table/column names indicating payroll, salary, bank, tax, customer contact, or export data.
6. Establish an owner, purpose, classification, retention period, and approval for each sensitive dataset.

**Evidence:** Database inventory, schema owners, object inventory, column inventory, management scope statement, control totals reconciliation, and an access limitation note for each audit account.
**Questions:** Can the auditor discover objects outside its own grants? Does management know about the shadow schema? Is the shadow data a controlled copy, an unauthorized extract, or still indeterminate?

---

## Mission 2 — Identity, Roles, and Effective Privileges
**Objective:** Determine whether each account has only the privileges needed for its job and whether access is attributable to an individual.

**Procedures:**
1. Inventory accounts, host patterns, authentication plugins, lock status, password attributes, and account comments.
2. Separate users from roles; enumerate role edges (including nested roles), default roles, and mandatory roles.
3. Review global, schema, table, column, routine, and **proxy (`mysql.proxies_priv`)** grants. Check dynamic privileges (`mysql.global_grants`) separately.
4. Identify `WITH GRANT OPTION`, `CREATE USER`, broad DDL, `FILE`, `PROCESS`, `SYSTEM_USER`, `SYSTEM_VARIABLES_ADMIN`, `SET_ANY_DEFINER`, `ROLE_ADMIN`, backup, and binary-log administration privileges.
5. Compare `client-pack/03_access_register.csv` against actual accounts in both directions, and intended duties against actual capabilities for developers, finance, HR, operations, ETL, and application identities.
6. Test current roles using a controlled session and `CURRENT_ROLE()`; inspect effective access after `SET ROLE` changes.
7. Reconcile leavers and movers in `client-pack/04_joiners_movers_leavers.csv` against MySQL accounts, lock status and later activity.
8. Test authentication strength: blank passwords, passwords derived from the account name, deprecated plugins, lockout and expiry.
9. For each risky grant, decide whether it can be used under the current configuration or is only latent. Report both, rated differently.

**Evidence:** `SHOW GRANTS`, account inventory, role graph, user-role matrix, proxy/dynamic grant extracts, HR leaver list, and access recertification approval.
**Questions:** Is a shared account attributable to a person? Can the developer grant access onward? Can a normal application or proxy account reach finance/payroll? Can a user activate a role not active by default?

---

## Mission 3 — Sensitive Data Exposure and Data Lineage
**Objective:** Trace sensitive information across operational, analytics, staging, and shadow schemas.

**Procedures:**
1. Identify PII and financial fields in table metadata (`information_schema.columns` regex sweep).
2. Compare row counts and sample hashes or aggregate values between source and destination tables; avoid dumping full personal records into workpapers.
3. Trace payroll and customer fields into every schema where a copy could exist, declared or not.
4. Review `extract_job_log`, `application_access_log`, job names, destination paths, actors, timestamps, and outcomes.
5. Determine whether the extract has an approved purpose, owner, retention rule, recipient, and deletion record.
6. Identify stale and duplicate copies; assess whether they expand the attack surface.

**Evidence:** Column classification, source-to-target mapping, aggregate reconciliation, export-job records, and management approval.
**Questions:** What data moved, from where, to where, under which identity, when, and under whose authority? Which of those questions cannot be answered from available evidence?

---

## Mission 4 — Stored Objects and Definer Security
**Objective:** Identify privilege amplification or persistence through routines, views, triggers, and events.

**Procedures:**
1. Inventory all routines, views, triggers, and events, including their `DEFINER`, status, and creation/update metadata.
2. Inspect `SHOW CREATE` output for every sensitive object.
3. Determine which objects use `SQL SECURITY DEFINER` or `INVOKER`; remember triggers and events always execute in definer context.
4. Reconcile each definer with an active account and current business owner.
5. Identify users with `CREATE ROUTINE`, `CREATE VIEW`, `TRIGGER`, `EVENT`, `SET_ANY_DEFINER`, or broad schema DDL.
6. Execute safe test calls using synthetic IDs and confirm the data reachable through each object.
7. Match every definer to an account. Consider three states separately: active owner, locked or departed owner, and an account that no longer exists.
8. Read routine bodies for caller text joined into dynamic SQL, embedded credentials, and administrative statements. Prove any weakness with a harmless read on this copy only.

**Evidence:** Object inventory, object definitions, grant map, definer owner confirmation, test results, and before/after account status.
**Questions:** Could a low-privilege developer invoke a privileged routine? Does locking the definer stop an object? What happens if the definer is dropped? Could a trigger copy sensitive data during an otherwise legitimate update?

---

## Mission 5 — Server Hardening, Authentication, and Network Exposure
**Objective:** Determine whether database access is restricted, authenticated, and protected in transit.

**Procedures:**
1. Review `bind_address`, `port`, `socket`, X Protocol (`33060`), `require_secure_transport`, `local_infile`, TLS versions, and certificate/key paths.
2. Check actual listening sockets and firewall rules from the host.
3. Review per-account `REQUIRE SSL/X509` settings, authentication plugins, anonymous users, and password attributes.
4. Review password validation (`validate_password`), connection control/lockout controls (`FAILED_LOGIN_ATTEMPTS` / `PASSWORD_LOCK_TIME`), and password policy against CIS MySQL 8.4 Community and NIST SP 800-63B.
5. Determine whether local socket connections, TCP connections, and application connections are handled differently.
6. Identify unsupported, deprecated, or disabled authentication mechanisms.

**Evidence:** SQL variable output, account attributes, `ss -tulnp`, firewall rules, certificate metadata, and tested connection outcomes.
**Questions:** Is the service reachable remotely? Does a blank account SSL requirement mean plaintext exposure in this topology? Is X Protocol intentionally used? Can brute-force activity be detected or slowed?

---

## Mission 6 — Data Quality and Financial Integrity
**Objective:** Determine whether records are complete, valid, accurate, unique, timely, and properly authorized.

**Procedures:**
1. Profile key fields for nulls, duplicates, invalid lengths, unexpected values, and outliers.
2. Test referential integrity between customers, shipments, invoices, payments, employees, and event history.
3. Test chronology: booking, pickup, delivery, invoice, due date, payment, and payroll effective dates.
4. Recalculate invoice totals and payroll net pay independently.
5. Identify duplicate bank references, repeated settlements, overpayments, unmatched statements, and manual overrides.
6. Recalculate every journal's debits and credits; separate unposted, reversed, and posted entries.
7. Test vendor payments against the delegation of authority: limits, splitting, duties, timing, bank details, purchase orders and numbering.
8. Test period cut-off against `client-pack/08_close_calendar.csv`.
9. Compare raw imports with validated operational records and document rejected/accepted row rules.
10. Propose remediation without overwriting the evidence.

**Evidence:** Query logic, population counts, exception details, amount reconciliations, and control-owner explanations.
**Questions:** Is an error systematic or isolated? What is the affected population and monetary exposure? Does the application prevent recurrence or does the database merely store bad input?

---

## Mission 7 — Logging, Monitoring, and Forensic Readiness
**Objective:** Determine whether suspicious activity can be detected and reconstructed.

**Procedures:**
1. Review error (`log_error_verbosity`), general, slow-query, binary, and audit logging configuration.
2. Identify which events are not captured (especially successful `SELECT` activity and actor attribution in binary logs) and evaluate Performance Schema as a compensating control.
3. Verify log destination, ownership, mode, retention (`binlog_expire_logs_seconds`), rotation, time synchronization, and remote forwarding.
4. Generate controlled failed logins, a successful login, a privilege grant, an object change, and a synthetic payroll read.
5. Correlate database evidence, OS authentication logs, and SIEM events.
6. Check whether alerts have an owner, severity, response procedure, and tested escalation route.
7. Test the application access log itself: continuity by day, activity outside working hours, runs of failures followed by success, unusual source addresses, and accounts that should be inactive.
8. Preserve evidence with timestamps, SHA-256 hashes, and chain-of-custody notes.

**Evidence:** Effective variables, plugin/component inventory, relevant log lines, Performance Schema extracts, SIEM searches, alert test result, and evidence-handling record.
**Questions:** Can you attribute the query to a human or application identity? Can you distinguish a successful login from an authorized read? What would disappear if a local administrator deleted the logs?

---

## Mission 8 — Encryption and Key Management
**Objective:** Establish whether sensitive database files, backups, and logs are protected when stored or copied.

**Procedures:**
1. Inventory encrypted and unencrypted InnoDB tablespaces.
2. Review redo/undo log and binary/relay log encryption settings.
3. Identify keyring component/plugin, key storage location, file permissions, backup procedure, and rotation process.
4. Confirm the key is not stored only alongside the encrypted database files.
5. Perform a recovery test with encrypted data and required key material on a separate instance.
6. Verify backup encryption and who can restore or decrypt it.

**Evidence:** Tablespace metadata, keyring configuration, filesystem permissions, key-backup record, rotation evidence, and restore result.
**Questions:** Which files remain readable to an OS-level intruder? Can data be recovered after a host failure? Who controls and can export the key?

---

## Mission 9 — Backup, PITR, and Recovery
**Objective:** Prove that data can be restored within approved RPO/RTO targets.

**Procedures:**
1. Analyse `client-pack/10_backup_job_log.csv` for missing runs, odd sizes and durations, and schemas left out. On a VM, also inspect the OS-level jobs, timers, scripts and service accounts.
2. Confirm base backup frequency, consistency options, scope, and file permissions.
3. Confirm binary-log continuity and retention cover the required recovery window.
4. Capture a baseline dump (`--single-transaction --routines --triggers --events --source-data=2`) and its binary-log coordinate or GTID context.
5. Restore to a separate instance and check that views, triggers and routines work there, not only that they exist; verify row counts and financial totals.
6. Perform a point-in-time recovery to a selected position before a synthetic erroneous transaction.
7. Record elapsed recovery time and compare against management's RTO/RPO.

**Evidence:** Job definitions, backup logs, backup/binlog SHA-256 hashes, restore logs, row-count reconciliation, PITR target, and timing.
**Questions:** Are binary logs useful without a valid base backup? Are routines, triggers, and events included? Can the team restore the keyring as well as the encrypted data?

---

## Mission 10 — Replication and Resilience
**Objective:** Determine whether replica access and recovery mechanisms create additional routes to sensitive data.

**Procedures:**
1. Inventory replication accounts and their privileges (including host patterns).
2. Inspect source/replica TLS and credentials handling.
3. Review `SHOW REPLICA STATUS`, lag, filters, GTID mode, `read_only`, and `super_read_only` on a two-instance extension.
4. Check whether replicas are monitored, patched, access-restricted, and included in backup/data retention policies.
5. Validate failover and recovery authority.

**Evidence:** Replication account grants, channel configuration, TLS evidence, replica status, read-only settings, and failover test.
**Questions:** Does a reporting replica contain the full payroll dataset? Can an analyst make writes on it? Could replication credentials expose the source?

---

## Mission 11 — Change Management and Configuration Drift
**Objective:** Determine whether schema and server changes are approved, attributable, and reversible.

**Procedures:**
1. Compare the object inventory against `docs/DATA_MODEL.md` and `client-pack/06_change_register.csv`. Check each ticket too: who approved it, and whether approval came before go-live.
2. Review grants that permit `CREATE`, `ALTER`, `DROP`, `TRIGGER`, `EVENT`, `CREATE ROUTINE`, and `CREATE USER`.
3. Compare runtime variables, persisted variables (`performance_schema.persisted_variables`), option files, and command-line overrides (`performance_schema.variables_info`).
4. Compare every setting with `client-pack/09_approved_settings.csv`. Inspect `mysqld-auto.cnf`, service definitions, and configuration ownership.
5. Reconcile actual DDL activity to change tickets and deployment records.

**Evidence:** DDL privilege matrix, object timestamps, configuration variable source, approved change requests, and deployment logs.

---

## Mission 12 — Host Security and Operational Governance
**Objective:** Determine whether the MySQL service, its files, and its supporting operating system are appropriately protected.

*Note for Dockerized Lab:* Inspect `my.cnf`, datadir/log/plugin permissions, and `.mysql_history` inside the container (`docker exec -it meridian_audit_lab bash`). The database image has no `ps`, `ss` or `mysqlbinlog`; the optional workstation container does (`docker compose --profile workstation run --rm workstation`). Assess AppArmor/SELinux, UFW/nftables, systemd, auditd, NTP, and sudo rules on the underlying Linux host (or standalone VM).

**Procedures:**
1. Review service user, process isolation, systemd restrictions, and shell access.
2. Inspect datadir, log, plugin, key, backup, and config permissions.
3. Review AppArmor/SELinux, UFW/nftables, patch state, auditd, time sync (`timedatectl`), and sudo rules.
4. Search carefully for credentials in shell history (`.mysql_history`), process arguments, client option files (`.my.cnf`, `.mylogin.cnf`), scripts, and service environments (`MYSQL_PWD`).
5. Verify separation of duties across DBA, system administrator, developer, and security-monitoring functions.

**Evidence:** File metadata, process/socket output, AppArmor status, firewall configuration, patch inventory, sudoers review, and service configuration.

---

## Mission 13 — Follow-up and Management Assertions
**Objective:** Establish whether earlier findings were fixed and whether management's statements hold.

**Procedures:**
1. Retest every item in `client-pack/11_prior_findings.csv`, including those reported as closed.
2. Test each statement in `client-pack/12_management_statements.md` and mark it supported, contradicted or not verifiable.
3. Record what works. A report that lists only failures isn't an accurate picture.
4. Look for a common cause behind repeat findings.

**Evidence:** Retest results with dates, statement-by-statement conclusions, and a list of effective controls.

---

## Required Audit Workpapers
For each control, document:
- Control objective and risk addressed.
- Expected control / benchmark criterion.
- Population and selection method.
- Exact query or test procedure.
- Identity used and privileges available to it.
- Evidence reference, time collected, and integrity/hash where appropriate.
- Result: effective, partially effective, ineffective, not implemented, not applicable, or unable to conclude.
- Exceptions, root cause, business impact, recommendation, owner, and due date.
- Retest evidence and closure decision.

## Finding-Writing Standard
Use this structure:
1. **Title:** Specific and risk-oriented.
2. **Criteria:** Policy, baseline, or control expectation.
3. **Condition:** What you observed, with scope and evidence.
4. **Cause:** Why the condition exists, if established.
5. **Risk/consequence:** What could happen and to which business process/data.
6. **Recommendation:** A practical, proportionate corrective action.
7. **Management response:** Owner, action, and target date.
8. **Auditor conclusion:** Severity and residual risk after remediation.

Do not write "the database is insecure" when a precise statement is possible. Do not call every unusual row a fraud event. Distinguish evidence of control weakness from evidence that an incident occurred.
