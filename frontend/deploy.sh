#!/bin/bash
set -xe

until [ "$(curl -s -o /dev/null -w '%{http_code}' http://std-ext-020-14.praktikum-services.tech:8080)" != "000" ]; do
  echo "Waiting for backend to respond..."
  sleep 5
done

echo "Backend is responding, continue deploy."

sudo docker login -u ${CI_REGISTRY_USER} -p ${CI_REGISTRY_PASSWORD} ${CI_REGISTRY}
sudo docker network create -d bridge sausage_network || true
sudo docker rm -f sausage-frontend || true
sudo docker run -d --name sausage-frontend \
     --env SPRING_DATASOURCE_URL="${POSTGRES_DATASOURCE_URL}" \
     --env SPRING_DATASOURCE_USERNAME="${POSTGRES_DATASOURCE_USERNAME}" \
     --env SPRING_DATASOURCE_PASSWORD="${POSTGRES_DATASOURCE_PASSWORD}" \
     --env SPRING_DATA_MONGODB_URI="${SPRING_DATA_MONGODB_URI}" \
     --network=sausage_network \
     --restart=always  \
     -p 80:80 \
     -v /home/${DEV_USER}/${CI_PROJECT_DIR}/frontend/default.conf:/etc/nginx/conf.d/default.conf:ro \
     "${CI_REGISTRY_IMAGE}"/sausage-frontend:${VERSION}
