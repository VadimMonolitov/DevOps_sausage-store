#!/bin/bash

# Имя контейнеров
BLUE_CONTAINER="sausage-store-backend-green"
GREEN_CONTAINER="sausage-store-backend-blue"
IMAGE_NAME="${CI_REGISTRY_IMAGE}/sausage-backend"   
NEW_VERSION_TAG="${CI_COMMIT_SHA}"

# Проверяем, запущен ли blue контейнер
is_blue_running() {
    docker ps --filter "name=${BLUE_CONTAINER}" --filter "status=running" | grep ${BLUE_CONTAINER} > /dev/null
}

# Проверяем, запущен ли green контейнер
is_green_running() {
    docker ps --filter "name=${GREEN_CONTAINER}" --filter "status=running" | grep ${GREEN_CONTAINER} > /dev/null
}

# Останавливаем green контейнер если он запущен
stop_green_container() {
    if is_green_running; then
        echo "Останавливаем зеленый контейнер..."
        docker stop ${GREEN_CONTAINER}
        docker rm ${GREEN_CONTAINER}
    fi
}

# Запуск green контейнер с новой версией
start_green_container() {
    docker run -d --name ${GREEN_CONTAINER} -e SPRING_DATASOURCE_URL=${POSTGRES_DATASOURCE_URL} \
        -e SPRING_DATASOURCE_USERNAME=${POSTGRES_DATASOURCE_USERNAME} -e SPRING_DATASOURCE_PASSWORD=${POSTGRES_DATASOURCE_PASSWORD} \
        -e SPRING_DATA_MONGODB_URI=${SPRING_DATA_MONGODB_URI} -p 8080:8080 ${IMAGE_NAME}:${NEW_VERSION_TAG}
}

# Ждем пока green контейнер станет healthy
wait_for_green_healthy() {
    echo "Ждем пока зеленый контейнер станет healthy..."
    until [ "$(docker inspect --format='{{.State.Health.Status}}' ${GREEN_CONTAINER})" == "healthy" ]; do
        echo "Ожидание..."
        sleep 5
    done
}

# Останавливаем blue контейнер
stop_blue_container() {
    if is_blue_running; then
        echo "Останавливаем синий контейнер..."
        docker stop ${BLUE_CONTAINER}
        docker rm ${BLUE_CONTAINER}
    fi
}

# Главный процесс деплоя
if is_blue_running; then
    echo "Синий контейнер запущен"
    stop_green_container
    docker pull ${IMAGE_NAME}:${NEW_VERSION_TAG}
    start_green_container
    wait_for_green_healthy
    stop_blue_container
    echo "Обновление завершено. Работает зеленый контейнер."
else
    echo "Синий контейнер не запущен. Проверить состояние manually."
fi
