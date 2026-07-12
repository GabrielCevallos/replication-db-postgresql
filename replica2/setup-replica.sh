#!/bin/bash
set -e
echo "[RÉPLICA] Limpiando datos..."
rm -rf /var/lib/postgresql/data/*

echo "[RÉPLICA] Clonando datos del maestro (pg_basebackup)..."
PGPASSWORD=replica_pass pg_basebackup \
    -h pg_master -U replicator \
    -D /var/lib/postgresql/data \
    -Fp -Xs -P -R

echo "[RÉPLICA] Creando standby.signal..."
touch /var/lib/postgresql/data/standby.signal

MYHOST=$(hostname)
cat >> /var/lib/postgresql/data/postgresql.auto.conf << EOF
primary_conninfo = 'host=pg_master port=5432 user=replicator password=replica_pass application_name=${MYHOST}'
EOF

chown -R postgres:postgres /var/lib/postgresql/data
chmod 700 /var/lib/postgresql/data
echo "[RÉPLICA] Iniciando PostgreSQL en modo standby..."
exec gosu postgres postgres -c config_file=/etc/postgresql/postgresql.conf
