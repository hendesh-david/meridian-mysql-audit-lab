# Investigation challenges

Work through these as an auditor, not as a quiz. For each one: state a hypothesis, define the population, run the test, quantify the result, keep the evidence, and write a conclusion with its limitations.

## House rules

1. **Two is the minimum.** Every type of weakness planted in this lab appears at least twice, and often in different forms: another schema, another account, another spelling. When you find one, write a general test that would catch all of its relatives, then run it on the whole population. If you have only one instance, keep looking.
2. **Not everything odd is wrong.** Some accounts, jobs and settings look risky and are approved or harmless. Check the client pack before you write a finding, and record what you cleared and why.
3. **Test, then trust.** An empty result can mean "none exist" or "you can't see them". Find out which.
4. **Stay read-only** unless a challenge says otherwise. Challenges marked **[changes data]** need a reset afterwards: `docker compose down -v && docker compose up -d --build --wait`.
5. **Don't open** `setup/`, the instructor branch or the container's `/docker-entrypoint-initdb.d` until you have written your report.

Criteria are in `client-pack/02_data_and_access_policy.md`. Cite the clause.

| Level | Focus | Challenges |
|---|---|---|
| 0 | Planning | 18, 19 |
| 1 | Discovery and access | 1, 2, 3, 3B, 20, 21, 22, 23 |
| 2 | Database objects | 4, 5, 6, 7, 24, 25, 26 |
| 3 | Money and records | 8, 9, 10, 11, 12, 27, 28, 29, 30, 31 |
| 4 | Platform and detection | 13, 13B, 14, 15, 16, 17, 32, 33, 34 |
| 5 | Judgement and reporting | 35, 36, 37, 38 |

---

## Level 0: planning

### Challenge 18: Plan the audit
Read the client pack before you touch the database. Produce a scope memo, a ranked risk register with at least ten risks, and a test plan that ties each test to a risk and a policy clause.
**Done when** someone else could run your plan without asking you a question.

### Challenge 19: Agree the population first
Reconcile the database to `07_control_totals.csv`, both counts and values. Explain every difference down to the record. Where a system numbers its records, test the sequence as well.
**Done when** each difference is explained, or listed as unexplained with a next step. Matching totals can still hide offsetting errors, so say how you ruled that out.

---

## Level 1: discovery and access

### Challenge 1: Is the inventory complete?
Management says there are five business schemas, and `m_auditor` sees five. Prove whether that is all. Compare with `m_lead_auditor`, then ask the same question about `m_lead_auditor`: test each object type (tables, views, routines, triggers, events, accounts) and list what it can't see. Get the rest from the DBA with `scripts/dba-extract.sh`. Explain how an auditor should reach completeness without being given administrative rights.

### Challenge 2: The developer's actual access
The development manager says Sam only needs staging access. Reconstruct Sam's effective access across roles, nested roles, default roles, host-specific identities, schema grants, and column and object grants. Can Sam reach payroll data by any route, including through code?

### Challenge 3: The NOC account
The NOC team says a shared account is needed for emergency support. Evaluate `m_noc_shared`: privileges, onward grants, hosts and attribution. Recommend an operating model that still works at 3 a.m.

### Challenge 3B: Escalation paths outside the usual views
Go beyond `information_schema.user_privileges` and `schema_privileges`. Find where MySQL records dynamic privileges, proxy rights, table grants and column grants, and audit each. For every path, say whether it can be used under the current configuration or is only latent. The server's startup messages are evidence too.

### Challenge 20: Recertify access
Compare the access register with the server in both directions: accounts with no approval, approvals with no account, access beyond what was approved, wrong hosts, expired accounts, overdue recertification. Then add movers and leavers from the HR register.
**Done when** you have an exceptions list a business owner could sign.

### Challenge 21: Password and authentication strength
Test for blank passwords, passwords derived from the account name, deprecated authentication plugins, and missing lockout or expiry. Remember that not every account has a name. Prove a weak password with one login, and keep it to that one.

### Challenge 22: Roles that are quiet by default
Find roles that are granted but not switched on at login, roles granted to other roles, and accounts that can pass a role on to others. Show the difference between what an account holds at login and what it can hold a second later.

### Challenge 23: Access to the server itself
Find who can read or write server files, change server settings, read the system tables or manage users, and who among them is not a DBA. Combine each privilege with the server configuration to describe its real effect.

---

## Level 2: database object security

### Challenge 4: The payroll lookup
A staging developer can run a payroll lookup routine. Work out its `DEFINER`, security mode, the privileges it relies on and the data it exposes. Then find every other routine or view that hands Restricted data to people who have no direct access to it.

### Challenge 5: Side effects of an ordinary update **[changes data]**
Find out whether a routine update to master data writes anywhere else. Identify the object, its definer, the fields copied and the destination. Then answer the harder question without firing it yourself: has it already run, and for which records?

### Challenge 6: Definers who have left **[changes data]**
Match every definer to an account and a current employee. You should be able to separate definers who are active, locked, departed but unlocked, and gone altogether. Test how an object behaves in each state, and explain the difference between authentication lockout and authorization context.

### Challenge 7: Scheduled work
List every scheduled event, its state, schedule, definer, target and last run. Match each to a change ticket. For any that is not approved, write the exact containment step that stops it and keeps the evidence.

### Challenge 24: Unsafe dynamic SQL
Find routines that join caller input into a statement. Show with a harmless read that the caller can reach data the routine was never meant to return, then write the fix. State which accounts can call each routine.

### Challenge 25: Helpful procedures **[changes data]**
Support teams like shortcuts. Find routines that perform administrative actions for whoever calls them, and trace who can call them, directly or through a role. Demonstrate one full path from a low-privilege account to access it should not have, step by step, then reset.

### Challenge 26: Secrets in the database
Search table contents, routine bodies and comments for credentials. For each one, establish whether it still works and what it opens. Redact the values in your workpaper.

---

## Level 3: transactions and records

### Challenge 8: Payroll integrity
Test eligibility, recalculation of net pay, agreement of the account paid to the HR master, repeated lines and preparer/approver separation. Quantify by month and department. Leave full account numbers out of the workpaper.

### Challenge 9: Invoice to cash
Recalculate invoice totals, group receipts by invoice, find overpayments, repeated receipts and repeated bank references, and review reversed and pending items. Separate data-quality defects from confirmed loss.

### Challenge 10: General ledger integrity
Recalculate debits and credits by journal. Test approval, duties and suspense activity. Decide whether each exception type is isolated or systemic, and show the numbers that led you there.

### Challenge 11: Shipment lifecycle
Test chronology, weights, status against milestones, orphan events, delivery proofs, routes, and driver and vehicle validity. Say which defects could affect billing or service reporting.

### Challenge 12: Raw import controls
Profile malformed dates and amounts, repeated IDs, unknown customers and notes that ask for controls to be bypassed. Join raw rows to operational records: did bad rows get through, and is there any record of rejection?

### Challenge 27: Vendor master
Look for vendors that share a bank account with another vendor or with an employee, and for near-identical names an exact match would miss. Say what each pattern might mean innocently, and what evidence would settle it.

### Challenge 28: Vendor payments
Test the full population of `vendor_payments` against the delegation of authority and section D of the policy. Cover limits, split orders, duties, account paid, vendor status, purchase orders, timing, the order of events, repeated supplier invoices and numbering. Rank vendors and vouchers by how many separate tests they fail.
**Done when** you can name the few vouchers you would pull documents for first, and defend the choice.

### Challenge 29: Changes to pay and bank details
Use `employee_changes`, the employee master and payroll lines together. Find details that were changed and changed back, changes with no reason, changes by people who should not have been making them, and changes that left no history. Build a dated sequence for each case.

### Challenge 30: Cut-off and period-end journals
Test posting dates against the close calendar. Then look for large manual entries just before a period end that disappear just after it. Quantify the effect on reported revenue for each period.

### Challenge 31: Is the reconciliation real?
Management calls the bank reconciliation clean. Test matched amounts, items matched more than once, unmatched lines, overrides and who performed them.

---

## Level 4: platform, detection and recovery

### Challenge 13: Can anyone see a payroll read?
Run a controlled login and a payroll query. Establish what appears in the error, general, slow and binary logs, in Performance Schema and in the application log. State exactly which source can and can't prove that a `SELECT` happened and who ran it.

### Challenge 13B: Server configuration
Compare the running server with `09_approved_settings.csv` and with the CIS benchmark for MySQL 8.4 Community. Some settings are deviations and some are fine. Explain the practical risk of each deviation, and note where CIS and NIST SP 800-63B differ.

### Challenge 14: Encryption and key custody **[changes data]**
Use `PLATFORM_EXTENSIONS.md` to inventory table, redo, undo, binary-log and backup encryption. Prove that encrypted data can be restored when the key is supplied, and explain what happens if the keyring is lost.

### Challenge 15: Recovery under pressure **[changes data]**
Take a base backup, make controlled changes, preserve and hash the binary log, and recover to a point before a bad transaction on a separate target. Record the RPO and RTO you achieved. Prove row counts and financial totals, and test that restored views, triggers and routines work.

### Challenge 16: Replica security
Build a second MySQL 8.4 instance and replicate to it with a dedicated identity. Test TLS, account scope, `read_only` and `super_read_only`, lag alerts and consistency. Separately, audit the replication accounts that already exist.

### Challenge 17: Schema drift
Compare what exists with the approved model in `DATA_MODEL.md` and with the change register. List every unapproved object and what it holds. Explain how you would prove who created it, given that table metadata does not record that.

### Challenge 32: Where did that setting come from?
For each setting that differs from the option file or the approved list, find its source, when it was set and by whom. Say which would survive a restart and which a rebuild would lose.

### Challenge 33: Log analysis
Analyse the application access log. Test continuity, working hours, failure runs, source addresses and accounts that should be inactive. Then ask whether anything in the database is able to delete this evidence.

### Challenge 34: Backup evidence
Test the statement that backups never fail, using `10_backup_job_log.csv`. Look at missing runs, sizes, durations and scope. Compare what is backed up with what the business would need to recover.

---

## Level 5: judgement and reporting

### Challenge 35: Reconstruct an incident
Two sequences in the data cross several sources: access log, extract log, HR changes, tables and accounts. Build a timeline for each, with source and confidence for every line. Mark the gaps and write down at least one innocent explanation you could not rule out.

### Challenge 36: Follow up last year
Retest every prior finding, including those reported as closed. For repeat findings, look for the cause behind them.

### Challenge 37: Test what management told you
Mark each interview statement as supported, contradicted or not verifiable, with evidence. Several are true, and the report should say so.

### Challenge 38: Sampling
Pick one control you tested in full. Redo it with a random sample of 25 and then 60 items, using a recorded seed. Compare the results with the true exception rate and write two sentences on when a sample would have misled you.

---

## Capstone: the audit report

Write a report of no more than eight pages plus appendices:

- opinion, scope and limitations
- the controls that work
- ranked findings, each with criteria, condition, cause, consequence and recommendation
- instances grouped by root cause, so ten symptoms of one failure are one finding
- population and exception figures
- facts kept apart from indicators and open questions
- an action plan with owners, dates and retest criteria

Score yourself before you open the answer key:

| Area | Points |
|---|---:|
| Every finding cites a criterion and evidence that can be re-run | 20 |
| At least two instances found for each weakness type | 20 |
| No approved item reported as a finding | 10 |
| Severity reflects what can happen under the current configuration | 15 |
| Findings grouped by cause, with practical recommendations | 15 |
| Limits stated, and no claim beyond the evidence | 10 |
| A non-technical reader could act on the summary | 10 |

The best report isn't the one with the most queries. It explains what the evidence means, what it doesn't prove, and what management should do next.
