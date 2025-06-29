#!/bin/bash
set -xe

# Скачивание архива
curl -v -u "${NEXUS_REPO_USER}:${NEXUS_REPO_PASS}" \
  -o "sausage-store-${VERSION}.tar.gz" \
  "${NEXUS_REPO_URL}/repository/${NEXUS_REPO_FRONTEND_NAME}/${VERSION}/sausage-store-${VERSION}.tar.gz"

# Копирование на сервер
scp "sausage-store-${VERSION}.tar.gz" "${DEV_USER}@${DEV_HOST}:/tmp/"

# Выполнение на удаленном сервере
ssh "${DEV_USER}@${DEV_HOST}" << 'REMOTE_EOF'
set -xe
cd /tmp
tar -xzf "sausage-store-${VERSION}.tar.gz"
sudo rm -rf /var/www-data/dist/frontend/*
sudo mv dist/* /var/www-data/dist/frontend/
rm -f "sausage-store-${VERSION}.tar.gz"
rm -rf dist
REMOTE_EOF