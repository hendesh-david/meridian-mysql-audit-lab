FROM oraclelinux:9-slim
RUN rpm -U https://repo.mysql.com/mysql84-community-release-el9-3.noarch.rpm \
 && microdnf install -y mysql-community-client procps-ng iproute findutils less \
 && microdnf clean all \
 && mysqlbinlog --version
CMD ["bash"]
