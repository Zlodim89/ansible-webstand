# Ansible Webstand

Учебный проект: Автоматизированное восстановление работы web-стенда с использованием Ansible

Схема стенда

<img width="958" height="1649" alt="ansible-webstand2" src="https://github.com/user-attachments/assets/1f5c218c-33a1-4c81-a874-4dc33153d61d" />



## Архитектура

| Роль | IP | Сервисы |
|---|---|---|
| Admin | 192.168.100.87 | Ansible control node, Semaphore UI (порт 3000) |
| Front | 192.168.100.88 | nginx, WordPress, self-signed TLS, PHP-FPM |
| Backend1 | 192.168.100.89 | MariaDB master (binlog, репликация) |
| Backend2 | 192.168.100.90 | MariaDB slave (read_only, репликация с master) |
| Monitor | 192.168.100.91 | Prometheus, Grafana (3001), Loki (3100), Alertmanager (9093), Promtail, node_exporter, бэкап БД |

Сеть: `192.168.100.0/24` (Bridged Adapter, DHCP-резервации по MAC). SSH на всех ВМ — только из этой подсети.

## Стек

- **Ansible** (control node — Admin VM)
- **Semaphore UI** (веб-интерфейс запуска плейбуков, Docker)
- **nginx** + **PHP 8.3-FPM** + **WordPress** (wp-cli)
- **MariaDB** (master/slave репликация)
- **Prometheus** + **Grafana** + **Loki** + **Promtail** + **Alertmanager** (email-алерты через Яндекс SMTP)
- **mysqldump** → VirtualBox Shared Folder (`db_backups`)

## Структура репозитория

```
ansible-webstand/
├── ansible.cfg                 # настройки Ansible (пути, become)
├── inventory/
│   └── hosts.ini               # инвентарь (статический, INI)
├── group_vars/
│   ├── backends.yml            # общие переменные для backend1/2
│   └── monitor.yml             # email для Alertmanager
├── roles/
│   ├── common/                 # базовые пакеты, timezone, chrony (все ВМ)
│   ├── node_exporter/          # метрики Prometheus (все ВМ)
│   ├── mariadb_master/         # master БД (backend1)
│   ├── mariadb_slave/          # slave БД (backend2)
│   ├── wordpress/              # nginx + TLS + PHP + WordPress (front)
│   └── monitoring/             # Prometheus, Grafana, Loki, Alertmanager, бэкап (monitor)
├── site.yml                    # ЕДИНЫЙ плейбук: все роли по порядку
├── ping.yml                    # проверка связности
└── README.md
```

## Порядок в `site.yml`

1. `common` — на **все** ВМ (базовые пакеты, timezone, chrony).
2. `mariadb_master` — на `backend_master`.
3. `mariadb_slave` — на `backend_slave`.
4. `wordpress` — на `front`.
5. `node_exporter` — на **все** ВМ.
6. `monitoring` — на `monitor`.

> Порядок важен: `mariadb_slave` настраивает репликацию, читая `master_log_file`/`master_log_pos` из фактов `vm_backend1`, поэтому master должен быть настроен раньше. Роль `wordpress` генерирует приватный ключ **до** CSR (иначе на чистой ВМ падает `No such file`).

## Как поднять с нуля (первый запуск)

1. **VirtualBox**: 5 ВМ Ubuntu 24.04 (Admin + 4 целевые), Bridged Adapter.
2. **DHCP-резервации** на роутере по MAC → фиксированные IP из списка выше.
3. **Admin VM**: установить Ansible, Docker, Semaphore UI (`/root/semaphore/docker-compose.yml`).
4. **SSH-ключ**: на Admin `ssh-keygen -t ed25519 -f /root/.ssh/ansible_key -N ""`; скопировать публичный ключ на все ВМ (`ssh-copy-id`).
5. **sudo без пароля**: на каждой ВМ добавить `/etc/sudoers.d/ansible-nopasswd` с `ansible ALL=(ALL) NOPASSWD:ALL`.
6. **Коллекции Ansible**:
   ```bash
   ansible-galaxy collection install community.general community.crypto community.mysql ansible.posix -p ./collections

Запуск:
cd /root/ansible-webstand
ansible-playbook site.yml

Проверка: https://192.168.100.88 (WordPress), http://192.168.100.91:3001 (Grafana), http://192.168.100.87:3000 (Semaphore).

Процедура восстановления (пример: front):
Удалить ВМ front в VirtualBox.
Создать новую ВМ Ubuntu 24.04 с тем же MAC (чтобы DHCP выдал 192.168.100.88), автоустановка с обновлённым user-data.
C Admin VM запустить: ansible-playbook site.yml

Проверить https://192.168.100.88 — WordPress работает, данные читаются с backend1 (БД не пострадала).

