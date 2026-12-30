#!/usr/bin/env bash
# Construit l'image hbase:2.6.3 localement à partir du tarball HBase.
# Utilise l'image apache/hadoop:3.4.1 déjà présente sur chaque machine du cluster.
# Usage : bash scripts/build-hbase-image.sh [chemin/vers/hbase-2.6.3-hadoop3-bin.tar.gz]
set -euo pipefail

TAR="${1:-$HOME/hbase-2.6.3-hadoop3-bin.tar.gz}"

if docker image inspect hbase:2.6.3 >/dev/null 2>&1; then
  echo "L'image hbase:2.6.3 existe déjà."
else
  if [ ! -f "$TAR" ]; then
    echo "Tarball introuvable : $TAR"
    echo "Copie hbase-2.6.3-hadoop3-bin.tar.gz depuis worker1 (HTTP/USB), puis relance :"
    echo "  bash scripts/build-hbase-image.sh /chemin/vers/hbase-2.6.3-hadoop3-bin.tar.gz"
    exit 1
  fi
  if ! docker image inspect apache/hadoop:3.4.1 >/dev/null 2>&1; then
    echo "Image de base apache/hadoop:3.4.1 absente."
    echo "Lance d'abord Hadoop (compose.master.yml / compose.worker.yml) ou docker pull apache/hadoop:3.4.1."
    exit 1
  fi

  BUILD_DIR="$HOME/hbase-docker"
  mkdir -p "$BUILD_DIR"
  ln -f "$TAR" "$BUILD_DIR/hbase-2.6.3-hadoop3-bin.tar.gz" 2>/dev/null || \
    cp -f "$TAR" "$BUILD_DIR/hbase-2.6.3-hadoop3-bin.tar.gz"

  cat > "$BUILD_DIR/Dockerfile" <<'EOF'
FROM apache/hadoop:3.4.1
USER root
ADD hbase-2.6.3-hadoop3-bin.tar.gz /opt/
RUN ln -s /opt/hbase-2.6.3-hadoop3 /opt/hbase
ENV HBASE_HOME=/opt/hbase
ENV PATH=/opt/hbase/bin:${PATH}
WORKDIR /opt/hbase
ENTRYPOINT []
CMD ["/bin/bash"]
EOF

  echo "Construction de l'image hbase:2.6.3 (environ 30 à 60 secondes)..."
  docker build -t hbase:2.6.3 "$BUILD_DIR"
fi

if docker image inspect harisekhon/hbase:latest >/dev/null 2>&1; then
  echo "Suppression de l'ancienne image harisekhon/hbase:latest..."
  docker rmi harisekhon/hbase:latest || true
fi

docker run --rm hbase:2.6.3 hbase version | head -n 3
docker images | grep hbase
