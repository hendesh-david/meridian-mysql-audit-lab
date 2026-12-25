# Meridian Logistics: a MySQL 8.4 database audit lab

A deliberately misconfigured database for a fictional Tanzanian freight company, with the paperwork a real client would give you. You audit access, stored code, payroll, vendor payments, the ledger, logging and recovery, all from a terminal.

> **Warning: insecure on purpose.** Run it only on a machine you control. The port is published on 127.0.0.1 only; keep it that way, because Docker can bypass host firewalls such as ufw. Don't reuse the passwords, and don't load real data. All people, accounts and transactions are synthetic, and addresses use `example.invalid`.

## Start

You need Docker with Compose v2, about 2 GB of free memory and 3 GB of disk.

```bash
git clone https://github.com/hendesh-david/meridian-mysql-audit-lab.git meridian-mysql-audit-lab
cd meridian-mysql-audit-lab
docker compose up -d --build --wait
./scripts/smoke-test.sh
```

The first start loads the data and usually takes a minute or two. `--wait` returns when the build is finished. If it fails, read `docker compose logs meridian-db`, then reset; don't just start it again, because MySQL would come up on a half-loaded database.

On Windows, run the scripts from WSL or Git Bash.

## Connect

From inside the container, which works for every lab account limited to `localhost`:

```bash
docker exec -it meridian_audit_lab mysql -u m_auditor -p
```

From your own machine, for accounts allowed from any host:

```bash
mysql -h 127.0.0.1 -P 3307 -u m_auditor -p
```

The server doesn't resolve host names, so an account defined for `localhost` works only through the container's socket. Use the first form for those.

| Account | Password | Use |
|---|---|---|
| `m_auditor` | `LabOnly-Auditor-ChangeMe!` | Start here |
| `m_lead_auditor` | `LabOnly-LeadAudit-ChangeMe!` | Wider read access for completeness tests |
| `m_dev_sam` | `LabOnly-Developer-ChangeMe!` | Controlled tests as the developer |
| `m_fin_zara` | `LabOnly-FinZara-ChangeMe!` | Controlled tests as a finance user |
| `etl_service` | `LabOnly-ETL-ChangeMe!` | Controlled tests as a service |
| `m_noc_shared` | `LabOnly-NOC-ChangeMe!` | Controlled tests as the support team |

`root` belongs to the client's DBA. When your accounts can't see something, ask the DBA:

```bash
./scripts/dba-extract.sh server_time "SELECT NOW()"
```

It runs one read-only statement and saves the query, the output and a hash in `evidence/`, which git ignores.

## Work through it

1. Read `client-pack/README.md` and the engagement brief.
2. Follow `docs/AUDIT_PLAYBOOK.md` for method and `docs/CHALLENGES.md` for tasks.
3. Keep your workpapers in `workpapers/`, which git also ignores.
4. Write the report. Only then open the answer key.

There are 40 challenges and a capstone report. Every planted weakness type has at least two instances, and some things that look wrong are fine.

## Spoilers

These give answers away:

- `setup/*.sql.gz`, and the same files inside the container
- the `instructor` branch, which holds the readable SQL, the answer key and the instructor checks

The SQL is compressed on this branch only so that you don't read it by accident in an editor or a GitHub search. To review exactly what runs before you build, use the `instructor` branch or `zcat setup/<file>`.

## Stop, resume, reset

```bash
docker compose stop            # pause and keep your progress
docker compose start           # resume
docker compose down -v         # delete the database for good
docker compose up -d --build --wait
```

Scheduled jobs run while the lab is up, so some row counts change over time. Reset before you compare figures with the answer key.

## Files

| Path | Contents |
|---|---|
| `client-pack/` | Policy, registers, control totals and interview notes |
| `docs/AUDIT_PLAYBOOK.md` | Method, by mission |
| `docs/CHALLENGES.md` | Tasks and scoring |
| `docs/DATA_MODEL.md` | Tables, joins and the approved model |
| `docs/CONTROL_MATRIX.csv` | Controls mapped to tests |
| `docs/PLATFORM_EXTENSIONS.md` | Encryption, logging, backup and replication exercises |
| `scripts/` | Smoke test and DBA request helper |
| `workstation/` | Optional container with `mysqlbinlog`, `ps` and `ss` |

## Limits

- Everything is loaded in one batch, so creation times and binary logs show the build and not two years of activity.
- `application_access_log` is synthetic application data, not a MySQL audit log. MySQL Enterprise Audit is not part of Community Server.
- Host hardening, a second instance for replication and a separate restore target are outside the container. See `docs/PLATFORM_EXTENSIONS.md`.

## Use responsibly

Use what you learn only on systems you are authorised to test.
