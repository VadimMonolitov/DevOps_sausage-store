#!/bin/bash
set -xe
sudo cp -rf sausage-store-backend.service /etc/systemd/system/sausage-store-backend.service
sudo rm -f /opt/sausage-store/bin/sausage-store-0.0.1-SNAPSHOT.jar||true
#скачиваем артефакт
curl -u ${NEXUS_REPO_USER}:${NEXUS_REPO_PASS} -o sausage-store-${VERSION}.jar ${NEXUS_REPO_URL}/repository/${NEXUS_REPO_BACKEND_NAME}/com/yandex/practicum/devops/sausage-store/${VERSION}/sausage-store-${VERSION}.jar
sudo cp ./sausage-store-${VERSION}.jar /opt/sausage-store/bin/sausage-store-0.0.1-SNAPSHOT.jar||true
#запускаем java-приложение в фоне
sudo systemctl daemon-reload
sudo systemctl restart sausage-store-backend 