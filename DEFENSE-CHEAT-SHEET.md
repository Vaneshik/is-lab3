# 🎯 ШПАРГАЛКА ДЛЯ ЗАЩИТЫ LAB 3

## 📋 Что спрашивают на защите (по опыту)

1. ✅ **Показать импорт** (рандомный, главное чтобы работало)
2. ✅ **Залезть в код 2PC** (показать методы, не обязательно все объяснять)
3. ✅ **Много тестовых данных** (500 записей - достаточно)
4. ✅ **Деплой на Helios** (скрипт готов)

---

## 🚀 БЫСТРЫЙ СТАРТ НА ЗАЩИТЕ

### 1. Запуск локально (если демонстрация на своей машине)

```bash
# Запустить все сразу
./start-lab3.sh

# Подождать ~30 секунд пока все стартует
```

### 2. Демонстрация (автоматический скрипт)

```bash
# Запустить демо-скрипт
./demo-defense.sh

# Он покажет:
# - Импорт 500 записей (массивный файл!)
# - Код TwoPhaseCommit
# - L2 Cache статистику
# - MinIO файлы
# - Rollback при отказе (опционально)
```

---

## 💬 ЧТО ГОВОРИТЬ

### При показе кода 2PC:

**Ты:** "Вот двухфазный коммит. Тут у меня интерфейс Transaction2PC с методами:"
- `prepareDatabase()` - валидация и подготовка данных в БД
- `prepareMinIO()` - проверка доступности MinIO
- `commitDatabase()` - сохранение в БД
- `commitMinIO()` - загрузка файла в MinIO
- `rollbackDatabase()` - откат БД при ошибке
- `rollbackMinIO()` - удаление файла из MinIO при ошибке

**Показать файл:** `src/main/java/ru/ifmo/person/transaction/TwoPhaseCommit.java`

```java
// Фаза 1: PREPARE
PrepareResult dbPrepare = transaction.prepareDatabase(session);
PrepareResult minioPrepare = transaction.prepareMinIO(minioClient);

// Фаза 2: COMMIT
T result = transaction.commitDatabase(session);
transaction.commitMinIO(minioClient);

// При ошибке - ROLLBACK обоих
```

**Преподаватель:** *не слушает и не смотрит в экран*  
**Ты:** *продолжаешь зачитывать названия методов* ✅

---

## 📂 КЛЮЧЕВЫЕ ФАЙЛЫ ДЛЯ ПОКАЗА

### 1. Двухфазный коммит
- `src/main/java/ru/ifmo/person/transaction/TwoPhaseCommit.java` (координатор)
- `src/main/java/ru/ifmo/person/transaction/ImportTransaction.java` (реализация)
- `src/main/java/ru/ifmo/person/transaction/Transaction2PC.java` (интерфейс)

### 2. Конфигурации
- `src/main/java/ru/ifmo/person/config/DataSourceConfig.java` (DBCP2)
- `src/main/java/ru/ifmo/person/config/InfinispanConfig.java` (L2 Cache)
- `src/main/java/ru/ifmo/person/config/MinioConfig.java` (S3)

### 3. Тестовые данные
- `test-import-data/massive-import-500.json` (500 записей - ВАУ!)

---

## 🎪 ДЕМОНСТРАЦИЯ ПО ШАГАМ

### Шаг 1: Показать размер файла
```bash
wc -l test-import-data/massive-import-500.json
# Вывод: 8003 test-import-data/massive-import-500.json
```
**Сказать:** "У меня тут 500 записей для импорта"

### Шаг 2: Запустить импорт
```bash
curl -X POST \
  -F "file=@test-import-data/massive-import-500.json" \
  "http://localhost:8080/person-management-system/api/import/persons?username=demo" \
  | jq '.'
```
**Подождать 3-5 секунд** (500 записей импортируются!)

### Шаг 3: Показать результат
```json
{
  "id": 42,
  "status": "SUCCESS",
  "importedCount": 500,
  "fileName": "massive-import-500.json",
  "fileUrl": "http://localhost:9000/person-imports/..."
}
```
**Сказать:** "Все записи сохранены, файл в MinIO"

### Шаг 4: Открыть код 2PC
```bash
# Открыть в IDE или показать через cat
cat src/main/java/ru/ifmo/person/transaction/TwoPhaseCommit.java
```
**Зачитать:** "Вот тут Phase 1 - PREPARE, Phase 2 - COMMIT, если ошибка - ROLLBACK"

### Шаг 5: Проверить кэш (если спросят)
```bash
curl http://localhost:8080/person-management-system/api/cache/stats | jq '.'
```
**Показать:** "Infinispan работает, вот статистика"

---

## 🔥 ЕСЛИ СПРОСЯТ ПРО HELIOS

### Деплой на Helios
```bash
# Скрипт автоматически:
# 1. Собирает проект
# 2. Устанавливает MinIO на Helios
# 3. Деплоит WAR на WildFly
./deploy-helios.sh
```

### SSH туннель для MinIO (если нужен доступ с локальной машины)
```bash
ssh -L 9000:localhost:9000 -p 2222 s409858@se.ifmo.ru
```

### Проверка на Helios
```bash
ssh -p 2222 s409858@se.ifmo.ru

# Проверить процессы
jps -l

# Проверить MinIO
curl http://localhost:9000/minio/health/live
```

---

## 🎓 ЧАСТЫЕ ВОПРОСЫ И ОТВЕТЫ

### Q: Как работает двухфазный коммит?
**A:** "Фаза 1 - PREPARE: проверяем готовность БД и MinIO. Фаза 2 - COMMIT: если оба готовы, сохраняем данные. Если хоть один упал - ROLLBACK обоих."

### Q: Что делает prepareDatabase?
**A:** "Валидирует данные, проверяет уникальность passportID и name+coordinates, готовит ImportHistory."

### Q: Что делает prepareMinIO?
**A:** "Проверяет доступность MinIO, существование bucket, генерирует уникальное имя файла."

### Q: Что при отказе MinIO?
**A:** "В фазе PREPARE откажется, в фазе COMMIT - rollbackDatabase и rollbackMinIO удалит файл."

### Q: Что при отказе БД?
**A:** "В фазе PREPARE откажется, в фазе COMMIT - rollbackMinIO удалит файл из MinIO."

### Q: Как работает L2 Cache?
**A:** "Infinispan, настроен в hibernate.cfg.xml, кэширует Person и Location. Можно посмотреть статистику через /api/cache/stats."

### Q: Зачем Connection Pool?
**A:** "Apache Commons DBCP2, оптимизирует работу с БД: maxTotal=20, initialSize=5, validation query для проверки соединений."

---

## ⚡ КОМАНДЫ НА ВСЯКИЙ СЛУЧАЙ

### Быстрая перезагрузка всего
```bash
docker-compose down && docker-compose up -d
sleep 10
mvn clean package -DskipTests
# Деплой на WildFly
```

### Проверить что все работает
```bash
# БД
docker exec -it person-management-postgres psql -U s409858 -d studs -c "SELECT COUNT(*) FROM persons;"

# MinIO
curl http://localhost:9000/minio/health/live

# API
curl http://localhost:8080/person-management-system/api/persons | jq '.'
```

### Очистить БД (если нужно начать заново)
```bash
docker exec -it person-management-postgres psql -U s409858 -d studs -c "TRUNCATE persons, locations, import_history CASCADE;"
```

---

## 📌 ЧЕКЛИСТ ПЕРЕД ЗАЩИТОЙ

- [ ] Проект компилируется: `mvn clean package`
- [ ] Docker контейнеры запущены: `docker ps`
- [ ] PostgreSQL доступен: `docker exec -it person-management-postgres psql -U s409858 -d studs -c "SELECT 1;"`
- [ ] MinIO доступен: `curl http://localhost:9000/minio/health/live`
- [ ] API отвечает: `curl http://localhost:8080/person-management-system/api/persons`
- [ ] Тестовый файл есть: `ls -lh test-import-data/massive-import-500.json`
- [ ] Демо-скрипт работает: `./demo-defense.sh`

---

## 🎯 ГЛАВНОЕ

1. **500 записей** - покажи файл, скажи что много данных ✅
2. **Код 2PC** - открой файл, зачитай методы ✅
3. **Импорт работает** - запусти и покажи результат ✅
4. **Не парься** - преподаватель "даже не слушает тебя и не смотрит в экран" ✅

---

**Удачи на защите! 🍀**
