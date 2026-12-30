# Cluster HBase sur Hadoop (Docker + WSL2)

Architecture :

| Machine | Rôle | Conteneurs |
|---|---|---|
| master | NameNode, ResourceManager, HMaster, ZooKeeper | `namenode`, `resourcemanager`, `historyserver`, `client`, `hbase-master` |
| worker1, worker2, worker3… | DataNode, NodeManager, RegionServer HBase | `datanode`, `nodemanager`, `hbase-regionserver` |

HBase stocke ses données dans HDFS : `hdfs://master:9000/hbase`.

Image utilisée partout : **`hbase:2.6.3`** (HBase 2.6.3-hadoop3, construite depuis
`hbase-2.6.3-hadoop3-bin.tar.gz`). Ne pas utiliser `harisekhon/hbase` ni `apache/hbase`
(images absentes ou trop anciennes).

## 0. Image HBase sur toutes les machines

L'archive `hbase-2.6.3-image.tar` (~1,5 Go) est à charger sur chaque machine :

```bash
docker load -i ~/hbase-2.6.3-image.tar
docker images | grep hbase
```

Vérifier la version :

```bash
docker run --rm hbase:2.6.3 hbase version
# HBase 2.6.3-hadoop3
```

Supprimer l'ancienne image si elle existe :

```bash
docker rmi harisekhon/hbase:latest
```

Pour récupérer l'archive depuis worker1-maelle :

```bash
# sur worker1-maelle
cd ~
python3 -m http.server 8000

# sur master / les autres workers (remplacer l'IP de worker1)
wget http://192.168.1.130:8000/hbase-2.6.3-image.tar
```

### Alternative plus légère : construire l'image sur chaque machine

Inutile de transférer l'image de 1,5 Go si chaque machine a déjà `apache/hadoop:3.4.1`.
Il suffit de récupérer le tarball HBase (380 Mo) puis de lancer le script :

```bash
# sur worker1-maelle (sert le tarball en HTTP)
cd ~/hbase-docker
python3 -m http.server 8000

# sur master / chaque worker
cd ~/projet-big-data-cinereco-hadoop-hbase/cinereco-hadoop-hbase-cluster/cluster
wget http://192.168.1.130:8000/hbase-2.6.3-hadoop3-bin.tar.gz -O ~/hbase-2.6.3-hadoop3-bin.tar.gz
bash scripts/build-hbase-image.sh
```

Le script construit `hbase:2.6.3` en ~30 secondes et supprime `harisekhon/hbase`.

## 1. Prérequis réseau et Hadoop

Sur CHAQUE machine :

- les noms `master`, `worker1-maelle`… sont dans `/etc/hosts` avec les **vraies IP actuelles** ;
- `ping master` fonctionne depuis chaque worker et inversement.

Si les IP ont changé, mettre à jour `/etc/hosts` puis recréer les conteneurs Hadoop
**sans `-v`** pour ne pas perdre les données :

```bash
# sur master
docker compose -f compose.master.yml down
docker compose -f compose.master.yml up -d

# sur chaque worker
docker compose -f compose.worker.yml down
docker compose -f compose.worker.yml up -d
```

Vérifier depuis master :

```bash
chmod +x scripts/verify.sh
./scripts/verify.sh
```

Il faut voir les DataNodes `Live` et les NodeManagers `RUNNING` avant de continuer.

## 2. Démarrer HBase

### Sur master

```bash
cd ~/projet-big-data-cinereco-hadoop-hbase/cinereco-hadoop-hbase-cluster/cluster
bash scripts/load-hbase-image.sh ~/hbase-2.6.3-image.tar
bash scripts/start-hbase-master.sh
```

### Sur chaque worker

```bash
cd ~/projet-big-data-cinereco-hadoop-hbase/cinereco-hadoop-hbase-cluster/cluster
# si l'image n'est pas encore chargée :
bash scripts/load-hbase-image.sh ~/hbase-2.6.3-image.tar

bash scripts/start-hbase-worker.sh
```

## 3. Vérifier

Sur master :

```bash
bash scripts/verify-hbase.sh
```

On doit voir `1 active master` et autant de RegionServers que de workers.

Interfaces web :

- HMaster : `http://master:16010`
- RegionServer : `http://worker1-maelle:16030`

## 4. Tester HBase

Sur master :

```bash
docker exec -it hbase-master /opt/hbase/bin/hbase shell
```

Dans le shell HBase :

```ruby
status
create 'test', 'cf'
put 'test', 'ligne1', 'cf:nom', 'laeti'
scan 'test'
```

Puis vérifier dans HDFS :

```bash
docker exec namenode hdfs dfs -ls /hbase
```

## 5. Dépannage rapide

- Voir les logs : `docker logs -f hbase-master` ou `docker logs -f hbase-regionserver`.
- HBase reste bloqué : vérifier d'abord que HDFS répond (`./scripts/verify.sh`).
- Un RegionServer n'apparaît pas : vérifier que `hostname` du worker est bien résolu
  depuis master (`getent hosts worker1-maelle`).
- Après un changement d'IP : recréer les conteneurs Hadoop/HBase
  (`docker compose -f ... down` puis `up -d`, sans `-v`), car `/etc/hosts` est copié
  dans les conteneurs au moment de leur création.
