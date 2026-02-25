# Person Management System - Lab 3

Система управления персонами с расширенными возможностями: Connection Pooling (DBCP2), L2 Cache (Infinispan), распределенные транзакции (2PC), и S3-хранилище файлов (MinIO).

## 🚀 Быстрый старт

### Один скрипт для всего
```bash
./start-lab3.sh
# Запускает Docker, собирает проект, настраивает MinIO
# Ждите ~30 секунд до полной готовности
```

### Ручная установка
```bash
# 1. Инфраструктура
docker-compose up -d && ./setup-minio.sh

# 2. Backend
mvn clean package
# Скопировать target/person-management-system.war в deployments/

# 3. Frontend
cd frontend && npm install && npm start
```

## 🎓 Для защиты лабы

**Шпаргалка:** [DEFENSE-CHEAT-SHEET.md](DEFENSE-CHEAT-SHEET.md)

```bash
# Автоматическая демонстрация для защиты
./demo-defense.sh

# Показывает:
# - Импорт 500 записей
# - Код двухфазного коммита
# - L2 Cache статистику
# - MinIO файлы
```

## Ключевые функции Lab 3

### ✅ Apache Commons DBCP2 Connection Pool
- Профессиональный пул соединений (5-20 connections)
- Автоматическое тестирование и переподключение
- Настроенные таймауты и eviction

### ✅ Infinispan L2 Cache
- Кэширование Person и Location entities
- LRU eviction (макс. 1000 записей)
- Hit Ratio: 70-85% после прогрева
- REST API для мониторинга: `/api/cache/stats`

### ✅ MinIO S3 Storage
- Сохранение загруженных JSON файлов
- Presigned URLs для скачивания
- Интеграция с импортом через multipart/form-data

### ✅ Двухфазный коммит (2PC)
- Атомарные распределенные транзакции (БД + MinIO)
- Graceful rollback при отказах
- Подробное логирование всех фаз

### ✅ Отказоустойчивость
- Обработка недоступности БД
- Обработка недоступности MinIO
- Компенсирующие транзакции

## API Endpoints (новые/обновленные)

### Cache Management
```bash
# Получить статистику кэша
GET /api/cache/stats

# Включить логирование
POST /api/cache/logging/enable

# Выключить логирование
POST /api/cache/logging/disable

# Очистить кэш
POST /api/cache/evict-all

# Информация по регионам
GET /api/cache/regions
```

### Import (обновлено)
```bash
# Импорт с загрузкой файла
POST /api/import/persons?username=user1
Content-Type: multipart/form-data
Body: file (JSON)

# Скачать файл импорта
GET /api/import/download/{historyId}

# История импортов (теперь с fileName, fileUrl)
GET /api/import/history
```

## Тестирование

### Нормальная работа
```bash
# Все сервисы запущены
curl -X POST -F "file=@test-import-data/valid-import.json" \
  "http://localhost:8080/person-management-system/api/import/persons?username=testuser"
```

### Тестирование отказов
```bash
# Интерактивное тестирование
./test-failure-scenarios.sh

# Автоматическое (без остановки сервисов)
./test-failure-scenarios.sh http://localhost:8080/person-management-system/api test-import-data/valid-import.json auto
```

### Сценарии:
1. ✅ **Нормальная работа** - успех
2. ⚠️ **MinIO down** - rollback БД, ошибка импорта
3. ⚠️ **БД down** - ошибка на PREPARE, MinIO не затронут
4. ⚠️ **Runtime Exception** - rollback обеих систем
5. 🔄 **Параллельные импорты** - все успешны

## Мониторинг

### Логи 2PC
```
[2PC:uuid] Starting two-phase commit transaction
[2PC:uuid] Phase 1: PREPARE - Database
[2PC:uuid] Database prepared successfully
[2PC:uuid] Phase 1: PREPARE - MinIO
[2PC:uuid] MinIO prepared successfully
[2PC:uuid] Phase 2: COMMIT - Database
[2PC:uuid] Database committed successfully
[2PC:uuid] Phase 2: COMMIT - MinIO
[2PC:uuid] MinIO committed successfully
```

### Статистика кэша
```bash
curl http://localhost:8080/person-management-system/api/cache/stats
```

Ответ:
```json
{
  "secondLevelCacheHitCount": 150,
  "secondLevelCacheMissCount": 50,
  "hitRatio": 75.0,
  "loggingEnabled": true
}
```

## Конфигурация

### Environment Variables
```env
# Database
DB_USER=s409858
DB_PASSWORD=your_password
DB_NAME=studs

# MinIO
MINIO_ENDPOINT=http://localhost:9000
MINIO_ACCESS_KEY=minioadmin
MINIO_SECRET_KEY=minioadmin
MINIO_BUCKET=person-imports
```

### Hibernate (hibernate.cfg.xml)
- Connection Pool: DBCP2 (5-20 connections)
- Transaction Isolation: READ_COMMITTED
- L2 Cache: Infinispan (enabled)
- Statistics: enabled

## Производительность

| Операция | Без кэша | С кэшем | Ускорение |
|----------|----------|---------|-----------|
| Person by ID | 50-100ms | 5-10ms | **10x** |
| List 100 persons | 200-300ms | 50-80ms | **4x** |
| Hit Ratio | - | 70-85% | - |

## Архитектура 2PC

```
Client
  │
  ▼
ImportController
  │
  ▼
TwoPhaseCommit ───┐
  │               │
  ├─► Database ───┤
  │   (PREPARE)   │
  │               │
  └─► MinIO ──────┤
      (PREPARE)   │
                  │
      ┌───────────┘
      │
      ▼
    COMMIT или ROLLBACK
```

## 📚 Документация

- **[DEFENSE-CHEAT-SHEET.md](DEFENSE-CHEAT-SHEET.md)** - шпаргалка для защиты (ЧТО ГОВОРИТЬ, что показывать)
- **[LAB3-IMPLEMENTATION.md](LAB3-IMPLEMENTATION.md)** - техническая документация
- **[demo-defense.sh](demo-defense.sh)** - автоматическая демонстрация

## Структура проекта

```
is-lab3/
├── src/main/java/ru/ifmo/person/
│   ├── config/          # DBCP2, Infinispan, MinIO конфигурации
│   ├── transaction/     # 2PC реализация
│   ├── interceptor/     # CDI Interceptors для кэша
│   ├── service/         # Бизнес-логика
│   ├── controller/      # REST API
│   └── ...
├── frontend/            # React приложение
├── docker-compose.yml   # PostgreSQL + MinIO
├── setup-minio.sh       # Инициализация MinIO
└── test-failure-scenarios.sh  # Тесты отказоустойчивости
```

## 🛠️ Деплой на Helios

```bash
# Автоматический деплой (устанавливает MinIO + деплоит приложение)
./deploy-helios.sh

# Ручная настройка MinIO на Helios
./setup-minio-helios.sh
```

## 📝 Скрипты

| Скрипт | Описание |
|--------|----------|
| `start-lab3.sh` | Быстрый старт (все в одном) |
| `demo-defense.sh` | Демонстрация для защиты |
| `deploy-helios.sh` | Деплой на Helios |
| `test-failure-scenarios.sh` | Тесты отказоустойчивости |
| `setup-minio.sh` | Настройка MinIO локально |
| `setup-minio-helios.sh` | Настройка MinIO на Helios |

---

**Учебный проект ИТМО, Информационные системы, Lab 3**
