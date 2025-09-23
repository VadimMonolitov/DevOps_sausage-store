#!/bin/bash
set -e 

export BLUE_CONTAINER="sausage-store-backend-blue"
export GREEN_CONTAINER="sausage-store-backend-green"
export IMAGE_NAME="${CI_REGISTRY_IMAGE}/sausage-backend"
export NEW_VERSION_TAG="${VERSION}"

# Проверяем, запущен ли контейнер
is_container_running() {
    local container_name=$1
    docker ps --filter "name=${container_name}" --filter "status=running" | grep -q ${container_name}
}

# Получаем статус healthcheck контейнера
get_container_health() {
    local container_name=$1
    docker inspect --format='{{.State.Health.Status}}' ${container_name} 2>/dev/null || echo "none"
}

# Определяем активный контейнер
get_active_container() {
    if is_container_running ${BLUE_CONTAINER}; then
        echo "blue"
    elif is_container_running ${GREEN_CONTAINER}; then
        echo "green"
    else
        echo "none"
    fi
}

# Останавливаем и удаляем контейнер
stop_container() {
    local container_name=$1
    if is_container_running ${container_name}; then
        echo "Останавливаем контейнер ${container_name}..."
        docker stop ${container_name} || true
        docker rm ${container_name} || true
    fi
}

# Запускаем контейнер с новой версией и переменной ACTIVE_BACKEND
start_container() {
    local container_name=$1
    local active_backend=$2  # "blue" или "green"
    
    echo "Запускаем ${container_name} как активный бэкенд (ACTIVE_BACKEND=${active_backend})..."
    
    docker run -d \
        --name ${container_name} \
        -e SPRING_DATASOURCE_URL=${POSTGRES_DATASOURCE_URL} \
        -e SPRING_DATASOURCE_USERNAME=${POSTGRES_DATASOURCE_USERNAME} \
        -e SPRING_DATASOURCE_PASSWORD=${POSTGRES_DATASOURCE_PASSWORD} \
        -e SPRING_DATA_MONGODB_URI=${SPRING_DATA_MONGODB_URI} \
        -e ACTIVE_BACKEND=${active_backend} \
        -e VIRTUAL_HOST=backend \
        -e VIRTUAL_PORT=8080 \
        --network sausage_network \
        ${IMAGE_NAME}:${NEW_VERSION_TAG}
}

wait_for_healthy() {
    local container_name=$1
    local retries=20 
    local count=0
    
    echo "Ожидаем готовности контейнера ${container_name}..."
    
    while [ $count -lt $retries ]; do
        status=$(get_container_health ${container_name})
        echo "Попытка $((count+1))/$retries: статус healthcheck - $status"
        
        if [ "$status" == "healthy" ]; then
            echo "✓ Контейнер ${container_name} готов!"
            return 0
        elif [ "$status" == "unhealthy" ]; then
            echo "✗ Контейнер ${container_name} unhealthy"
            return 1
        fi
        sleep 5
        ((count++))
    done
    
    echo "✗ Timeout ожидания healthy у ${container_name}"
    return 1
}

check_image_exists() {
    local image_tag=$1
    if ! docker manifest inspect "$image_tag" >/dev/null 2>&1; then
        echo "❌ Образ $image_tag не найден в registry"
        echo "💡 Возможно, сборка backend не выполнена"
        exit 1
    fi
}

# Главная логика деплоя
main() {
    echo "=== Начало blue-green деплоя ==="
    local full_image="${IMAGE_NAME}:${NEW_VERSION_TAG}"
    echo "Версия: ${NEW_VERSION_TAG}"
    echo "Образ: ${IMAGE_NAME}:${NEW_VERSION_TAG}"
    # Логинимся в registry
    docker login -u ${CI_REGISTRY_USER} -p ${CI_REGISTRY_PASSWORD} ${CI_REGISTRY}
    

    echo "Проверяем существование образа: $full_image"
    check_image_exists "$full_image"
    
    # Загружаем новый образ
    echo "Загружаем образ ${IMAGE_NAME}:${NEW_VERSION_TAG}"
    docker pull ${IMAGE_NAME}:${NEW_VERSION_TAG}
    
    active=$(get_active_container)
    echo "Текущий активный контейнер: ${active}"

    if [ "$active" == "blue" ]; then
        echo "Деплоим в green окружение..."
        
        # Останавливаем старый green контейнер
        stop_container ${GREEN_CONTAINER}
        
        # Запускаем новый green контейнер как активный
        start_container ${GREEN_CONTAINER} "green"
        
        # Ждем готовности
        if wait_for_healthy ${GREEN_CONTAINER}; then
            echo "✓ Green контейнер готов. Docker-gen автоматически переключит трафик!"
            
            # Даем время docker-gen на обнаружение и переключение
            echo "Ждем переключения трафика docker-gen..."
            sleep 15
            
            # Останавливаем старый blue контейнер
            stop_container ${BLUE_CONTAINER}
            
            echo "✓ Деплой завершен. Работает green контейнер."
        else
            echo "✗ Ошибка при запуске green контейнера. Откатываемся..."
            stop_container ${GREEN_CONTAINER}
            exit 1
        fi
        
    elif [ "$active" == "green" ]; then
        echo "Деплоим в blue окружение..."
        
        # Останавливаем старый blue контейнер
        stop_container ${BLUE_CONTAINER}
        
        # Запускаем новый blue контейнер как активный
        start_container ${BLUE_CONTAINER} "blue"
        
        # Ждем готовности
        if wait_for_healthy ${BLUE_CONTAINER}; then
            echo " Blue контейнер готов."
            
            sleep 15
            
            # Останавливаем старый green контейнер
            stop_container ${GREEN_CONTAINER}
            
            echo "Деплой завершен. Работает blue контейнер."
        else
            echo "Ошибка при запуске blue контейнера. Откатываемся..."
            stop_container ${BLUE_CONTAINER}
            exit 1
        fi
        
    else
        echo "Нет активных контейнеров. Запускаем blue как активный..."
        start_container ${BLUE_CONTAINER} "blue"
        
        if wait_for_healthy ${BLUE_CONTAINER}; then
            echo "Blue контейнер успешно запущен."
        else
            echo "Ошибка при запуске blue контейнера."
            exit 1
        fi
    fi
}

main "$@"