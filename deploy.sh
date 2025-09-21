#!/bin/bash

export BLUE_CONTAINER="sausage-store-backend-blue"
export GREEN_CONTAINER="sausage-store-backend-green"
export IMAGE_NAME="${CI_REGISTRY_IMAGE}/sausage-backend"
export NEW_VERSION_TAG="${CI_COMMIT_SHA}"

# Проверяем, запущен ли контейнер
is_container_running() {
    local container_name=$1
    docker ps --filter "name=${container_name}" --filter "status=running" | grep ${container_name} > /dev/null
}

# Получаем статус healthcheck контейнера
get_container_health() {
    local container_name=$1
    docker inspect --format='{{.State.Health.Status}}' ${container_name} 2>/dev/null || echo "none"
}

# Определяем активный контейнер (который запущен)
get_active_container() {
    if is_container_running ${BLUE_CONTAINER}; then
        echo "blue"
    elif is_container_running ${GREEN_CONTAINER}; then
        echo "green"
    else
        echo "none"
    fi
}

# Останавливаем и удаляем green контейнер (если запущен)
stop_green_container() {
    if is_container_running ${GREEN_CONTAINER}; then
        echo "Останавливаем зеленый контейнер..."
        docker stop ${GREEN_CONTAINER}
        docker rm ${GREEN_CONTAINER}
    fi
}

# Запускаем green контейнер с новой версией
start_green_container() {
    docker run -d --name ${GREEN_CONTAINER} -e SPRING_DATASOURCE_URL=${POSTGRES_DATASOURCE_URL} \
        -e SPRING_DATASOURCE_USERNAME=${POSTGRES_DATASOURCE_USERNAME} -e SPRING_DATASOURCE_PASSWORD=${POSTGRES_DATASOURCE_PASSWORD} \
        -e SPRING_DATA_MONGODB_URI=${SPRING_DATA_MONGODB_URI} -p 8080:8080 ${IMAGE_NAME}:${NEW_VERSION_TAG}
}


wait_for_healthy() {
    local container_name=$1
    local retries=12
    local count=0
    while [ $count -lt $retries ]; do
        status=$(get_container_health ${container_name})
        echo "Статус healthcheck у ${container_name}: $status"
        if [ "$status" == "healthy" ]; then
            return 0
        elif [ "$status" == "unhealthy" ]; then
            echo "Контейнер ${container_name} unhealthy, прерываем деплой."
            return 1
        fi
        sleep 5
        ((count++))
    done
    echo "Timeout ожидания healthy у ${container_name}"
    return 1
}

# Останавливаем blue контейнер
stop_blue_container() {
    if is_container_running ${BLUE_CONTAINER}; then
        echo "Останавливаем синий контейнер..."
        docker stop ${BLUE_CONTAINER}
        docker rm ${BLUE_CONTAINER}
    fi
}

# Главная логика деплоя
main() {
    active=$(get_active_container)
    echo "Активный контейнер: ${active}"

    if [ "$active" == "blue" ]; then
        echo "Останавливаем зеленый контейнер перед запуском новой версии..."
        stop_green_container

        echo "Загружаем новый образ ${IMAGE_NAME}:${NEW_VERSION_TAG}"
        docker pull ${IMAGE_NAME}:${NEW_VERSION_TAG}

        echo "Запускаем зеленый контейнер с новой версией..."
        start_green_container

        if wait_for_healthy ${GREEN_CONTAINER}; then
            echo "Зеленый контейнер готов. Останавливаем синий..."
            stop_blue_container
            echo "Деплой завершен. Работает зеленый контейнер."
        else
            echo "Ошибка при запуске зеленого контейнера. Абортируем."
            stop_green_container
            exit 1
        fi
    else
        echo "Активный контейнер - зеленый (green). Обновляем синий (blue)..."

        # Останавливаем и удаляем blue, если запущен
        if is_container_running ${BLUE_CONTAINER}; then
            echo "Останавливаем синий контейнер ${BLUE_CONTAINER}..."
            docker stop ${BLUE_CONTAINER}
            docker rm ${BLUE_CONTAINER}
        fi

        echo "Загружаем новый образ ${IMAGE_NAME}:${NEW_VERSION_TAG}"
        docker pull ${IMAGE_NAME}:${NEW_VERSION_TAG}

        echo "Запускаем обновленный синий контейнер..."
        docker run -d --name ${BLUE_CONTAINER} -e SPRING_DATASOURCE_URL=${POSTGRES_DATASOURCE_URL} \
            -e SPRING_DATASOURCE_USERNAME=${POSTGRES_DATASOURCE_USERNAME} -e SPRING_DATASOURCE_PASSWORD=${POSTGRES_DATASOURCE_PASSWORD} \
            -e SPRING_DATA_MONGODB_URI=${SPRING_DATA_MONGODB_URI} -p 8080:8080 ${IMAGE_NAME}:${NEW_VERSION_TAG}

        if wait_for_healthy ${BLUE_CONTAINER}; then
            echo "Синий контейнер готов. Останавливаем зеленый..."
            docker stop ${GREEN_CONTAINER}
            docker rm ${GREEN_CONTAINER}
            echo "Деплой завершен. Работает синий контейнер."
        else
            echo "Ошибка при запуске синего контейнера."
            docker rm ${BLUE_CONTAINER}
            exit 1
        fi
fi

}

main
