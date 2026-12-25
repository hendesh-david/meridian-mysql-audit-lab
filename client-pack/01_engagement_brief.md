# Engagement brief

**Client:** Meridian Logistics (fictional), Dar es Salaam
**Audit period:** 1 January 2025 to 30 November 2026
**System:** MySQL 8.4 Community Server, one production instance (the lab container)
**Schemas declared by management:** `m_people`, `m_core_fin`, `m_logistics`, `m_analytics`, `m_staging`

## Objective

Give the audit committee an independent view on whether access to the database is controlled, whether financial and payroll records are complete and accurate, and whether the company could detect and recover from an incident.

## Access you are given

- `m_auditor`, read access to the declared schemas
- `m_lead_auditor`, wider read access for testing completeness
- Anything else has to be requested from the DBA, who will run read-only queries for you (`scripts/dba-extract.sh`)

The `root` password in the compose file belongs to the DBA. Using it for your own testing would not be acceptable on a real job. Controlled tests that need another identity are allowed on this copy, provided you record which identity you used and why.

## Contacts

| Role | Name |
|---|---|
| Database administrator | Grace Mhando |
| IT manager | Peter Kileo |
| Finance manager (`fin_manager_01`) | Anna Shirima |
| Finance manager, second (`fin_manager_02`) | Hamisi Omari |
| Chief finance officer (`cfo_01`) | Lilian Massawe |

## Known constraints

- The lab's data was loaded in one batch, so object creation times and binary logs show the build, not two years of history. Note this as a limitation wherever you would normally rely on them.
- There are no operating system logs from the client's hosts.
