#!/usr/bin/env bash
# À lancer sur MASTER uniquement.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! docker image inspect hbase:2.6.3 >/dev/null 2>&1; then
  echo "Image hbase:2.6.3 absente. Charge-la d'abord :"
  echo "  bash scripts/load-hbase-image.sh ~/hbase-2.6.3-image.tar"
  exit 1
fi

if ! docker ps --format '{{.Names}}' | grep -qx namenode; then
  echo "Le conteneur namenode n'est pas démarré. Lance d'abord compose.master.yml."
  exit 1
fi

echo "Préparation du dossier HDFS /hbase ..."
docker exec namenode hdfs dfs -mkdir -p /hbase
docker exec namenode hdfs dfs -chmod 777 /hbase

echo "Démarrage de ZooKeeper + HMaster ..."
docker compose -f compose.hbase.master.yml up -d
echo
echo "Attends environ 10 secondes puis vérifie :"
echo "  docker logs -f hbase-master"
echo "  bash scripts/verify-hbase.sh"
