#!/usr/bin/env bash
# À lancer sur MASTER : vérifie HDFS + HBase.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== Conteneurs HBase =="
docker ps --filter "name=^hbase-" --format "table {{.Names}}\t{{.Status}}"

echo
echo "== Statut HBase (doit afficher 1 active master et les RegionServers) =="
docker exec -i hbase-master /opt/hbase/bin/hbase shell -n <<'HBASE' || true
status
exit
HBASE

echo
echo "== Dossier HBase dans HDFS =="
docker exec namenode hdfs dfs -ls /hbase || true
