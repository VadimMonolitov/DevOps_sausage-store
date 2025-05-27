#!/bin/bash
show_help() {
  echo "Использование: script.sh [опции]"
  echo "Опции:"
  echo "  --host                Показать информацию о хосте"
  echo "  --user                Показать информацию о пользователях"
  echo "  -h, --help            Показать help"
}

show_network_interfaces() {
  echo -e "\nСетевые интерфейсы:\n"

  interfaces=$(ls /sys/class/net)

  for iface in $interfaces; do
    echo "Интерфейс: $iface"

    # Статус (operstate)
    state=$(cat /sys/class/net/"$iface"/operstate)
    echo "  Статус: $state"

    # IPv4 адрес
    ip4=$(ip -4 addr show "$iface" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -n1)
    [[ -z "$ip4" ]] && ip4="отсутствует"
    echo "  IPv4: $ip4"

    # IPv6 адрес
    ip6=$(ip -6 addr show "$iface" 2>/dev/null | grep -oP '(?<=inet6\s)[0-9a-f:]+(?=/)' | head -n1)
    [[ -z "$ip6" ]] && ip6="отсутствует"
    echo "  IPv6: $ip6"

    # Статистика пакетов и ошибок
    rx_packets=$(cat /sys/class/net/"$iface"/statistics/rx_packets)
    tx_packets=$(cat /sys/class/net/"$iface"/statistics/tx_packets)
    rx_errors=$(cat /sys/class/net/"$iface"/statistics/rx_errors)
    tx_errors=$(cat /sys/class/net/"$iface"/statistics/tx_errors)

    echo "  Получено пакетов: $rx_packets"
    echo "  Отправлено пакетов: $tx_packets"
    echo "  Ошибок при приёме: $rx_errors"
    echo "  Ошибок при отправке: $tx_errors"

    echo "--------------------------------------"
  done
}

OPTIONS=$(getopt -o "h" -l "help,host,user" -- "$@")

if [[ $# -eq 0 ]]; then
        show_help
        exit 0
fi

eval set -- "$OPTIONS"

while true; do
        case "$1" in
                -h|--help)
                        echo "Показать справку"
                        show_help
                        exit 0 ;;
                --host)
                        echo "Обработка --host"
                        echo "количество ядер CPU: $(nproc)"
                        echo -e "\nОбъём оперативной памяти:"
                        free -h
                        echo -e "\nИнформация о дисках:"
                        lsblk
                        echo -e "\nСредняя загрузка системы: $(cat /proc/loadavg)"
                        echo -e "\nТекущее время в системе: $(date)"
                        echo -e "\nВремя работы системы: $(uptime -p)"
                        echo -e "\nСетевые интерфейсы:"
                        show_network_interfaces
                        echo -e "\nСписок прослушиваемых портов: "
                        netstat -tuln
                        exit 0 ;;
                --user)
                        echo -e "Список пользователей в системе:\n$(cut -d: -f1 /etc/passwd | nl)"
                        echo -e "\nСписок root пользователей: "
                        awk -F: '$3 == 0 { print $1 }' /etc/passwd
                        echo -e "\nКто запускает скрипт? - $(who)"
                        exit 0 ;;
                --)
                        shift
                        break ;;
                *)
                        echo "Неправильный аргумент"
                        exit 1 ;;
        esac
done