#!/bin/bash
set -xe

# Скачивание архива
curl -v -u "${NEXUS_REPO_USER}:${NEXUS_REPO_PASS}" \
  -o "sausage-store-${VERSION}.tar.gz" \
  "${NEXUS_REPO_URL}/repository/${NEXUS_REPO_FRONTEND_NAME}/${VERSION}/sausage-store-${VERSION}.tar.gz"

sudo tar -xzf "sausage-store-${VERSION}.tar.gz"
sudo rm -rf /var/www-data/dist/frontend/*
sudo mv frontend/* /var/www-data/dist/frontend/
sudo rm -f "sausage-store-${VERSION}.tar.gz"
sudo rm -rf frontend/
