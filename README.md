# Ansible Webstand

Учебный проект: автоматизация развёртывания и Disaster Recovery web-стенда на Ansible.

## Архитектура

| Роль | IP | Сервисы |
|---|---|---|
| admin | (local) | Ansible control node, Semaphore UI |
| front | 192.168.100.88 | nginx, WordPress, self-signed TLS |
| backend1 | 192.168.100.89 | MariaDB master |
| backend2 | 192.168.100.90 | MariaDB slave |
| monitor | 192.168.100.91 | Prometheus, Grafana, Loki, Alertmanager, бэкап БД |

## Как поднять с нуля

1. Создать 4 ВМ Ubuntu 24.04 в VirtualBox (Bridged Adapter).
2. DHCP-резервации по MAC на роутере → фиксированные IP.
3. SSH-ключ с admin на все ВМ.
4. `ansible-playbook site.yml` (будет добавлен).

## Структура ролей

(заполняется)
