#!/usr/bin/env bash
# À lancer sur CHAQUE WORKER.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! docker image inspect hbase:2.6.3 >/dev/null 2>&1; then
  echo "Image hbase:2.6.3 absente. Charge-la d'abord :"
  echo "  bash scripts/load-hbase-image.sh ~/hbase-2.6.3-image.tar"
  exit 1
fi

echo "Démarrage du RegionServer HBase ..."
docker compose -f compose.hbase.worker.yml up -d
echo
echo "Vérifie les logs : docker logs -f hbase-regionserver"
