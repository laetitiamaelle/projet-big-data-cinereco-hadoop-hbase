# Cluster Hadoop en réseau – Windows (WSL2 + Docker)

Chaque PC Windows fait tourner **Ubuntu dans WSL2**, avec Docker installé **dans Ubuntu**
(pas Docker Desktop). Le réseau WSL est en mode "mirrored" : Ubuntu partage l'adresse IP du PC,
donc les autres machines du groupe le voient.

## Rôles
| Rôle | Machine | Fichier à lancer | Contient |
|---|---|---|---|
| master  | 1 PC puissant et stable (nom `master`) | `compose.master.yml` | NameNode, ResourceManager, HistoryServer, client |
| worker  | les autres PC du cluster (`worker1`, `worker2`, …) | `compose.worker.yml` | DataNode, NodeManager |
| code    | ceux qui codent | aucun | clonent le dépôt, codent, poussent |

Le fichier `compose.worker.yml` est le même pour tous les workers : il ne contient aucun nom ni aucun nombre.
Le nom d'un worker est simplement le nom de sa machine Ubuntu.

## 1. Installation (une seule fois par PC du cluster)

### A. Dans PowerShell, en administrateur
```powershell
wsl --install -d Ubuntu-24.04
wsl --update
```
Redémarrer si demandé, ouvrir Ubuntu et créer un utilisateur.

Créer le fichier `C:\Users\<vous>\.wslconfig` (`notepad $env:USERPROFILE\.wslconfig`) :
```
[wsl2]
networkingMode=mirrored
memory=5GB
```
(`memory` : 5GB pour un worker, 6GB pour le master. PC à 8 Go de RAM : 4GB, et mettre
`yarn.nodemanager.resource.memory-mb` à 2048 dans `config/yarn-site.xml`.)

Pare-feu (toujours en administrateur) :
```powershell
Set-NetFirewallHyperVVMSetting -Name '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}' -DefaultInboundAction Allow
New-NetFirewallRule -DisplayName "Hadoop-cluster" -Direction Inbound -Action Allow -Protocol TCP -RemoteAddress LocalSubnet
```
Le réseau Wi-Fi/Ethernet doit être en profil « Privé » (Paramètres > Réseau).
Fermer Docker Desktop s'il est installé (il ne doit pas servir pour ce projet).

### B. Dans Ubuntu : nom de la machine
```bash
sudo nano /etc/wsl.conf
```
Contenu (remplacer `master` par `worker1`, `worker2`… selon le PC) :
```
[boot]
systemd=true
[network]
hostname=master
generateHosts=false
```
Puis dans PowerShell : `wsl --shutdown`, et rouvrir Ubuntu. Vérifier : `hostname` affiche le bon nom.

### C. Dans Ubuntu : annuaire des machines
```bash
sudo nano /etc/hosts
```
Mettre le contenu de `hosts.example` avec les vraies IP, et **supprimer toute ligne `127.0.1.1 ...`**.
Test : `ping master`, `ping worker1`… doivent répondre.

### D. Dans Ubuntu : Docker et le dépôt
```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
```
Fermer et rouvrir Ubuntu, puis :
```bash
sudo service docker start          # si Docker n'est pas déjà démarré
git clone https://github.com/<groupe>/cinereco-hadoop-hbase.git
cd cinereco-hadoop-hbase/cluster
```
(Travailler dans le dossier personnel d'Ubuntu, pas dans /mnt/c : beaucoup plus rapide.)

## 2. Démarrage (dans cet ordre)
- **master** : `docker compose -f compose.master.yml up -d`
- **chaque worker** : `docker compose -f compose.worker.yml up -d`
- **master** : `chmod +x scripts/verify.sh && ./scripts/verify.sh` → 3 DataNodes « live » et 3 NodeManagers RUNNING.

Poste de commandes (sur le master) : `docker exec -it client bash`, puis par exemple
`hdfs dfs -mkdir /test` et `hdfs dfs -ls /`.

## 3. Interfaces web (navigateur Windows, avec l'IP du master)
NameNode `http://IP_MASTER:9870` · ResourceManager `http://IP_MASTER:8088` · HistoryServer `http://IP_MASTER:19888`
(Pour utiliser les noms `master`/`worker1` dans le navigateur, ajouter aussi les 4 lignes dans
`C:\Windows\System32\drivers\etc\hosts`, ouvert en administrateur.)

## 4. Test de panne
Sur un worker : `docker stop datanode` (ou `docker stop nodemanager`). Les fichiers HDFS restent lisibles
(réplication 2). Au bout d'environ 1 min 30 le NameNode déclare le nœud « dead ».
Pour le remettre : `docker start datanode`.

## 5. Pièges fréquents
- Rien ne se connecte : vérifier `ping`, le profil réseau « Privé », les règles de pare-feu, et que le
  Wi-Fi n'isole pas les appareils (sinon utiliser le partage de connexion d'un téléphone).
- Les IP ont changé (nouveau réseau, nouveau jour) : mettre à jour `/etc/hosts` sur toutes les machines.
- « Incompatible clusterIDs » : on a reformaté le NameNode. Sur chaque worker :
  `docker compose -f compose.worker.yml down -v` puis relancer.
- Après un redémarrage de Windows : rouvrir Ubuntu et relancer `sudo service docker start`
  (les conteneurs repartent seuls).

## 6. Internet
Seulement pour l'installation (Ubuntu, Docker, image Hadoop ≈ 1 Go, et les données sur le master).
Une fois tout téléchargé, le cluster fonctionne sur le réseau local, sans internet.
Partager l'image sans la retélécharger : `docker save apache/hadoop:3.4.1 -o hadoop.tar`
chez celui qui l'a, puis `docker load -i hadoop.tar` chez les autres (clé USB).
