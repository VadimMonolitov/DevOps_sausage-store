#!/bin/bash
sudo docker login -u ${CI_REGISTRY_USER} -p ${CI_REGISTRY_PASSWORD} ${CI_REGISTRY}
sudo docker network create -d bridge sausage_network || true
sudo docker rm -f sausage-backend || true
sudo docker run -d --name sausage-backend \
     --env SPRING_CLOUD_VAULT_TOKEN=${SPRING_CLOUD_VAULT_TOKEN} \
     --env SPRING_DATASOURCE_URL="${POSTGRES_DATASOURCE_URL}" \
     --env SPRING_DATASOURCE_USERNAME="${POSTGRES_DATASOURCE_USERNAME}" \
     --env SPRING_DATASOURCE_PASSWORD="${POSTGRES_DATASOURCE_PASSWORD}" \
     --env SPRING_DATA_MONGODB_URI="${SPRING_DATA_MONGODB_URI}" \
     --network=sausage_network \
     --restart=always  \
     "${CI_REGISTRY_IMAGE}"/sausage-backend:${VERSION} 
