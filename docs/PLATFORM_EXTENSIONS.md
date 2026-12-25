# Platform Extensions — OS, Encryption, Logging, Backup and Replication

The SQL dataset creates database-level evidence. The following extensions let you test controls that cannot be represented by inserting rows into a schema. Sections marked **container** work in the Docker lab as shipped. Sections marked **VM** need a separate disposable Linux host or a second instance. Reset the container between major changes with `docker compose down -v && docker compose up -d --build --wait`.

## A. Baseline and service exposure (container, then VM)

Capture:

```sql
SELECT @@version, @@version_comment, @@hostname, @@port, @@datadir;
SHOW VARIABLES WHERE Variable_name IN
('bind_address','port','mysqlx_port','mysqlx_bind_address',
 'require_secure_transport','tls_version','secure_file_priv','local_infile',
 'event_scheduler','log_bin','binlog_format','binlog_row_image',
 'binlog_expire_logs_seconds','general_log','slow_query_log',
 'log_error','log_error_verbosity','performance_schema');
```

In the container lab, look at the host's published port with `docker port meridian_audit_lab` and at the listening sockets from the workstation container (`docker compose --profile workstation run --rm workstation`, then `ss -tlnp`).

On an Ubuntu VM install:

```bash
sudo ss -tulpen | grep -E 'mysqld|3306|33060'
sudo systemctl status mysql --no-pager
sudo systemctl cat mysql
sudo aa-status
sudo ufw status verbose
sudo stat -c '%a %U:%G %n' /var/lib/mysql /var/lib/mysql-files /var/log/mysql /etc/mysql/mysql.conf.d
sudo find /etc/mysql -maxdepth 3 -type f -printf '%m %u:%g %p\n'
```

Do not conclude that a service is unreachable solely from `bind_address`; check IPv4/IPv6 sockets, firewall rules, port forwarding, proxies and application topology.

## B. Authentication and account attributes (container)

```sql
SELECT user, host, plugin, account_locked, password_expired,
       password_lifetime, password_reuse_history, password_reuse_time, ssl_type,
       User_attributes->>'$.Password_locking.failed_login_attempts'   AS failed_login_attempts,
       User_attributes->>'$.Password_locking.password_lock_time_days' AS lock_days,
       User_attributes->>'$.metadata.comment'                         AS account_comment
FROM mysql.user
ORDER BY user, host;

SELECT user, host, attribute
FROM information_schema.user_attributes
WHERE user NOT IN ('mysql.infoschema','mysql.session','mysql.sys');
```

Lockout settings and comments have no columns of their own in `mysql.user`: they are in the `User_attributes` JSON. A NULL lockout value means the control is not set. Confirm columns and JSON structure against the exact server release before writing a compliance conclusion.

## C. Data-at-rest encryption (container)

MySQL 8.4 Community supports the `component_keyring_file` component; Enterprise Edition has additional key-management integrations. A file-based keyring is useful for a lab but is not the same as a centrally managed KMS/HSM solution.

Inventory:

```sql
SELECT SPACE, NAME, SPACE_TYPE, ENCRYPTION
FROM information_schema.INNODB_TABLESPACES;
SHOW VARIABLES LIKE 'innodb_redo_log_encrypt';
SHOW VARIABLES LIKE 'innodb_undo_log_encrypt';
SHOW VARIABLES LIKE 'binlog_encryption';
SELECT * FROM performance_schema.keyring_component_status;
```

The keyring must be available early during server startup. Back up the keyring safely and test recovery before encrypting important tablespaces. Losing the master key can make encrypted data unrecoverable. Do not experiment on your only database copy.

Official guidance: [MySQL 8.4 data-at-rest encryption](https://dev.mysql.com/doc/refman/8.4/en/innodb-data-encryption.html) and [keyring component installation](https://dev.mysql.com/doc/refman/8.4/en/keyring-component-installation.html).

## D. Binary logging and forensic limits (container)

Binary logging is already on in this lab, as it is by default in MySQL 8.4. Capture the effective settings first. On another server you could set them explicitly:

```ini
[mysqld]
server_id=101
log_bin=mysql-bin
binlog_format=ROW
binlog_row_image=FULL
binlog_expire_logs_seconds=2592000
```

Generate a known test transaction in a dedicated test table, rotate logs if appropriate, then inspect with:

```bash
docker compose --profile workstation run --rm workstation
# then, inside it (list the files first, the numbering depends on restarts):
ls -l /var/lib/mysql/binlog.*
mysqlbinlog --no-defaults -vv --base64-output=DECODE-ROWS /var/lib/mysql/binlog.000002 | less
```

The official MySQL image does not include `mysqlbinlog`, which is why the workstation container exists. Without it, `SHOW BINARY LOGS` and `SHOW BINLOG EVENTS` still work from an account with replication-client or replication-slave rights.

Remember: binary logs are primarily replication/recovery records. They do not provide a complete record of successful `SELECT` reads or reliable human-user attribution for every statement. Pair them with appropriate audit logging, application logs, authentication logs and a SIEM.

## E. General/error/slow logs and detection engineering (container)

Test controlled events, not real attacks:

1. Failed login to an intentionally incorrect lab account.
2. Successful login after the failures.
3. Privilege grant/revoke in the lab.
4. Create/alter a view or routine.
5. Update a synthetic employee salary so the trigger activates.
6. Read the synthetic payroll view using the developer account.

In the container the error log goes to `docker compose logs meridian-db`.

Correlate MySQL error logs, general/slow logs if enabled, OS logs and synthetic application events. Document which events are absent. Do not assume the MySQL Enterprise Audit plugin is included in Community Server; select a supported external or third-party audit solution for a Community deployment.

## F. Backup, restore and PITR (container plus a second target)

A basic logical backup exercise (use a protected destination directory and a credential file/secure login path rather than putting passwords in shell history):

```bash
umask 077
mkdir -p "$HOME/meridian-backups"
chmod 700 "$HOME/meridian-backups"
docker exec meridian_audit_lab sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysqldump -uroot \
  --single-transaction --routines --triggers --events --source-data=2 \
  --databases m_people m_core_fin m_logistics' \
  > "$HOME/meridian-backups/meridian-base.sql"
chmod 600 "$HOME/meridian-backups/meridian-base.sql"
```

This command copies the client's own backup scope. Decide whether that scope is right before you rely on it.

Use a separate target instance or database to restore, validate row counts and financial totals, then practise applying binary logs to a timestamp before a synthetic erroneous transaction. Do not assume a dump is usable because the command exited zero: verify its contents, coordinate, permissions, encryption, and an actual restore.

## G. Replication extension (second instance)

For a true replication audit, use a second MySQL 8.4 VM or container. Give each instance a unique `server_id`, enable binary logging on the source, create a dedicated replication account with only the privileges required for the configured replication method, and use TLS for remote replication. Do not reuse `m_noc_shared`.

On the replica, inspect:

```sql
SHOW REPLICA STATUS\G
SHOW VARIABLES LIKE 'server_id';
SHOW VARIABLES LIKE 'read_only';
SHOW VARIABLES LIKE 'super_read_only';
SHOW VARIABLES LIKE 'gtid_mode';
SHOW VARIABLES LIKE 'enforce_gtid_consistency';
```

Test that application/reporting users cannot write to the replica, credentials are not exposed in scripts, relay logs are protected, and lag/failure alerts work. Compare source and replica data and document filters or excluded schemas. GTID is an architecture/recovery choice; `gtid_mode=OFF` is not automatically a security finding.

## H. OS file / credential leakage (container, then VM)

Inspect carefully, without copying secrets into your audit report. In the container, drop `sudo`, open a shell with `docker exec -it meridian_audit_lab bash`, and use the workstation container for `ps`. `/var/log/mysql` exists only on a VM install.

```bash
sudo find /var/lib/mysql -maxdepth 1 -type f -printf '%m %u:%g %p\n'
sudo find /var/log/mysql -maxdepth 1 -type f -printf '%m %u:%g %p\n'
find "$HOME" -maxdepth 2 \( -name '.mysql_history' -o -name '.my.cnf' -o -name '.mylogin.cnf' \) -ls
sudo find /root -maxdepth 2 \( -name '.mysql_history' -o -name '.my.cnf' -o -name '.mylogin.cnf' \) -ls
ps eww -C mysqld
```

Also inspect systemd environment files, deployment configuration, shell scripts, application secrets and sudo permissions. Redact any credentials discovered and do not place them in evidence screenshots.
