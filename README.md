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


flowchart TB
    subgraph WIN["Windows Хост (VirtualBox 7)"]
        direction TB
        
        subgraph NET["Bridged Adapter — подсеть 192.168.100.0/24, интернет через роутер"]
            direction TB
            
            subgraph ADMIN["Admin VM — 192.168.100.87"]
                A1["Ansible (control node)"]
                A2["Semaphore UI (:3000)"]
            end

            subgraph FRONT["Front VM — 192.168.100.88"]
                F1["nginx + PHP-FPM"]
                F2["WordPress (self-signed TLS)"]
                F3["UFW: 80/443 всем, 22 — подсеть"]
            end

            subgraph B1["Backend1 — 192.168.100.89"]
                B1a["MariaDB Master"]
                B1b["binlog"]
            end

            subgraph B2["Backend2 — 192.168.100.90"]
                B2a["MariaDB Slave (read_only)"]
                B2b["relay log"]
            end

            subgraph MON["Monitor VM — 192.168.100.91"]
                M1["Prometheus"]
                M2["Grafana (:3001)"]
                M3["Loki + Promtail"]
                M4["Alertmanager"]
                M5["backup-db.sh (cron 2:00)"]
            end
        end
        
        subgraph STORAGE["Shared Folder (Windows)"]
            S1["db_backups (mysqldump .sql.gz)"]
        end
    end

    MAIL["Яндекс.Почта (SMTP 465)"]
    USER["Пользователь Windows / Браузер"]

    %% Связи
    A1 -->|SSH| FRONT
    A1 -->|SSH| B1
    A1 -->|SSH| B2
    A1 -->|SSH| MON

    F2 -->|MySQL TCP 3306| B1a
    B1b -->|репликация| B2b

    M1 -->|scrape :9100| FRONT
    M1 -->|scrape :9100| B1
    M1 -->|scrape :9100| B2
    M1 -->|scrape :9100| MON
    M1 -->|scrape :9100| ADMIN

    M4 -->|SMTP 465| MAIL

    M5 -->|mysqldump :3306| B1a
    M5 -->|запись| S1

    USER -->|HTTPS 443| F1
