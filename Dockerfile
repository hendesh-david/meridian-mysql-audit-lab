# Track the 8.4 LTS line; for a tagged release of the lab, pin a patch version or digest.
ARG MYSQL_TAG=8.4
FROM mysql:${MYSQL_TAG}

LABEL org.opencontainers.image.title="Meridian Logistics MySQL audit lab" \
      org.opencontainers.image.description="Deliberately misconfigured training database. Synthetic data. Never deploy." 

# --chmod matters: mysqld ignores a world-writable option file, and checkouts on
# Windows often arrive as 0777.
COPY --chmod=644 setup/my.cnf /etc/mysql/conf.d/99-meridian-audit-lab.cnf
COPY --chmod=644 setup/*.sql.gz /docker-entrypoint-initdb.d/
COPY --chmod=755 setup/99_finish.sh /docker-entrypoint-initdb.d/99_finish.sh
