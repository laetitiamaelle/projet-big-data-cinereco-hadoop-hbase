#!/usr/bin/env bash
# Charge l'image HBase 2.6.3 sur une machine et supprime l'ancienne image harisekhon.
# Usage : bash scripts/load-hbase-image.sh ~/hbase-2.6.3-image.tar
set -euo pipefail

IMAGE_TAR="${1:-$HOME/hbase-2.6.3-image.tar}"

if docker image inspect hbase:2.6.3 >/dev/null 2>&1; then
  echo "L'image hbase:2.6.3 est déjà présente."
else
  if [ ! -f "$IMAGE_TAR" ]; then
    echo "Fichier introuvable : $IMAGE_TAR"
    echo "Usage : bash scripts/load-hbase-image.sh /chemin/vers/hbase-2.6.3-image.tar"
    exit 1
  fi
  echo "Chargement de l'image depuis $IMAGE_TAR ..."
  docker load -i "$IMAGE_TAR"
fi

if docker image inspect harisekhon/hbase:latest >/dev/null 2>&1; then
  echo "Suppression de l'ancienne image harisekhon/hbase:latest ..."
  docker rmi harisekhon/hbase:latest
fi

docker run --rm hbase:2.6.3 hbase version | head -n 3
docker images | grep hbase
