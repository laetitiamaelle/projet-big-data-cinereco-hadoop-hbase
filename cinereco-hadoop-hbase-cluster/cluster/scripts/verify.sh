#!/usr/bin/env bash
# À lancer sur le master : vérifie que le cluster est complet.
echo "== DataNodes HDFS =="
docker exec namenode hdfs dfsadmin -report | grep -E "Live datanodes|^Name:|Hostname:"
echo "== NodeManagers YARN =="
docker exec resourcemanager yarn node -list
