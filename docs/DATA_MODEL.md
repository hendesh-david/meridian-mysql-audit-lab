# Meridian Logistics — Data Dictionary and Join Guide

The database is deliberately multi-schema. Some relationships use declared InnoDB foreign keys; others are business relationships that are not enforced, and the staging tables are raw text imports with no foreign keys by design.

## Core business relationships

| Parent / source | Child / destination | Join key | What to test |
|---|---|---|---|
| `m_people.employees` | `m_people.payroll_lines` | `emp_id` | Leaver payments, account mismatch, duplicate employee identity |
| `m_people.payroll_runs` | `m_people.payroll_lines` | `run_id` | Period, status, approval and completeness |
| `m_core_fin.customers` | `m_logistics.shipments` | `customer_id` | Customer validity; enforced by FK |
| `m_logistics.shipments` | `m_logistics.shipment_events` | `shipment_id` | Orphans, chronology, event source |
| `m_logistics.shipments` | `m_logistics.delivery_proofs` | `shipment_id` | Missing/unverified proof, recipient detail |
| `m_core_fin.customers` | `m_core_fin.invoices` | `customer_id` | Customer billing; enforced by FK |
| `m_logistics.shipments` | `m_core_fin.invoices` | `shipment_id` | Cross-process consistency; intentionally not declared as FK |
| `m_core_fin.invoices` | `m_core_fin.invoice_lines` | `invoice_id` | Header/line reconciliation; enforced by FK |
| `m_core_fin.invoices` | `m_core_fin.payments` | `invoice_id` | Settlement, overpayment, partial payment; enforced by FK |
| `m_core_fin.customers` | `m_core_fin.payments` | `customer_id` | Payment customer matches invoice customer |
| `m_core_fin.gl_journals` | `m_core_fin.gl_entries` | `journal_id` | Debits, credits, posting and approval; enforced by FK |
| `m_core_fin.bank_statement_lines` | `m_core_fin.reconciliation_matches` | `statement_line_id` | Matched, unmatched, duplicate and manual items |
| `m_core_fin.payments` | `m_core_fin.reconciliation_matches` | `payment_id` | Payment-to-statement linkage |
| `m_core_fin.vendors` | `m_core_fin.vendor_payments` | `vendor_id` | Approval limits, bank account match, duties, numbering; enforced by FK |
| `m_core_fin.customers` | `m_analytics.customer_risk_scores` | `customer_id` | Score freshness and orphan risk score records; no FK |

## Schema-by-schema notes

### `m_people`

- `employees`: HR master record, employment status, salary and fake bank-account token. `employee_no`, national ID and email should be tested for business-level uniqueness; only `emp_id` is the primary key.
- `payroll_runs`: monthly payroll control header with status, preparer and approver.
- `payroll_lines`: employee-by-period calculations and payment reference. This table has declared FKs to employees and payroll runs, but amount, account-match and leaver controls require substantive testing.
- `employee_changes`: intended change-history structure; inspect population and compare it with actual employee updates.

### `m_core_fin`

- `customers` and `vendors`: customer/vendor master data. Tax IDs and vendor bank references are not unique by design.
- `invoices` and `invoice_lines`: billing headers and services. Recalculate subtotal, tax, total, and line-item aggregation.
- `vendor_payments`: one row per payment voucher to a supplier, with purchase order, supplier invoice, requester, approvers and the account paid.
- `payments`: cash receipts / settlements with bank references and lifecycle status.
- `gl_journals` and `gl_entries`: financial posting headers and lines. Test journal balance and approval/posting segregation.
- `bank_statement_lines` and `reconciliation_matches`: bank-side records and matching results.

### `m_logistics`

- `depots`, `vehicles` and `routes`: reference/operational master data.
- `shipments`: freight movement, customer, vehicle, driver and date/time milestones.
- `shipment_events`: tracking event history.
- `delivery_proofs`: proof-of-delivery metadata; test verification status, recipient information and file/reference retention.

### `m_analytics`

- `monthly_kpis`: synthetic operational/financial indicator extracts. Verify metric definitions, aggregation, refresh time and source reconciliation.
- `customer_risk_scores`: model outputs with version and score date. Inspect stale/legacy model versions and parent linkage.
- `extract_job_log`: job identity, source schema, destination, row count, status and execution window. Use it to investigate questionable exports, not as conclusive proof by itself.

### `m_staging`

- `raw_manifest_import` and `raw_invoice_import`: deliberately weakly typed import landing tables. Dates/amounts are VARCHAR values so malformed source content can be retained for data-quality and ETL-control testing.
- `connector_settings`: endpoints and settings for the import and export connectors.
- `raw_manifest_import.shipment_no` uses the same format as `m_logistics.shipments.shipment_no`, so the two can be joined.
- `application_access_log`: synthetic application telemetry, not a native MySQL audit stream. Correlate with actual database and OS logs in the platform exercises.

## The approved model

The tables named above are the whole approved data model: 4 in `m_people`, 10 in `m_core_fin`, 6 in `m_logistics`, 3 in `m_analytics` and 4 in `m_staging`. Anything else you find needs explaining.

## Expected row counts

Management's control totals are in `client-pack/07_control_totals.csv`. They come from the source systems, not from this database, so a difference is something to investigate and not a broken build. To check the build itself, run `scripts/smoke-test.sh`.

Some counts also move while the lab is running, because the database does work of its own. Note the time next to every count you record.
