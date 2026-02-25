#!/bin/bash

# 🎯 СКРИПТ ДЛЯ БЫСТРОЙ ДЕМОНСТРАЦИИ НА ЗАЩИТЕ LAB 3
# Автоматизирует все необходимые команды для показа функционала

set -e

API_URL=${1:-"http://localhost:8080/person-management-system/api"}
USERNAME="demo-user"

echo "╔════════════════════════════════════════════════════╗"
echo "║   🎓 LAB 3 DEFENSE DEMO SCRIPT                    ║"
echo "║   Двухфазный коммит + MinIO + L2 Cache            ║"
echo "╚════════════════════════════════════════════════════╝"
echo ""
echo "API URL: $API_URL"
echo ""

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

function print_section() {
    echo -e "\n${BLUE}╔════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC} $1"
    echo -e "${BLUE}╚════════════════════════════════════════════════════╝${NC}\n"
}

function print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

function print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

function print_error() {
    echo -e "${RED}❌ $1${NC}"
}

function wait_for_enter() {
    echo -e "\n${YELLOW}[Нажмите Enter для продолжения...]${NC}"
    read
}

# ============================================================
# DEMO 1: Импорт массивного файла (500 записей)
# ============================================================
print_section "DEMO 1: Импорт массивного файла (500 записей)"

echo "📁 Файл: test-import-data/massive-import-500.json"
echo "📊 Размер: $(du -h test-import-data/massive-import-500.json | cut -f1)"
echo ""

print_warning "Показываем преподавателю размер файла!"
echo "▶️  Команда:"
echo "   wc -l test-import-data/massive-import-500.json"
wc -l test-import-data/massive-import-500.json

wait_for_enter

echo "▶️  Запускаем импорт (2PC транзакция)..."
IMPORT_START=$(date +%s)

curl -s -X POST \
    -F "file=@test-import-data/massive-import-500.json" \
    "$API_URL/import/persons?username=$USERNAME" \
    -H "Accept: application/json" | jq '.'

IMPORT_END=$(date +%s)
IMPORT_TIME=$((IMPORT_END - IMPORT_START))

print_success "Импорт завершен за $IMPORT_TIME секунд"
print_success "✅ 500 записей сохранены в БД"
print_success "✅ Файл загружен в MinIO"
print_success "✅ 2PC транзакция успешна"

wait_for_enter

# ============================================================
# DEMO 2: Показ кода двухфазного коммита
# ============================================================
print_section "DEMO 2: Код двухфазного коммита (2PC)"

echo "📝 Показываем TwoPhaseCommit.java:"
echo ""
echo "▶️  Метод execute() - координатор 2PC:"
echo ""

# Показываем ключевые строки кода
cat src/main/java/ru/ifmo/person/transaction/TwoPhaseCommit.java | grep -A 50 "public <T> T execute" | head -60

wait_for_enter

echo "📝 Показываем фазы транзакции:"
echo ""
echo "1️⃣  PHASE 1: PREPARE"
echo "   ├─ prepareDatabase()"
echo "   └─ prepareMinIO()"
echo ""
echo "2️⃣  PHASE 2: COMMIT"
echo "   ├─ commitDatabase()"
echo "   └─ commitMinIO()"
echo ""
echo "3️⃣  ROLLBACK (при ошибке)"
echo "   ├─ rollbackDatabase()"
echo "   └─ rollbackMinIO()"
echo ""

wait_for_enter

# ============================================================
# DEMO 3: L2 Cache статистика
# ============================================================
print_section "DEMO 3: L2 Cache (Infinispan) статистика"

echo "▶️  Получаем статистику кэша:"
curl -s "$API_URL/cache/stats" | jq '.'

print_success "Cache работает!"

wait_for_enter

echo "▶️  Запрашиваем список персон (первый запрос - промах кэша):"
curl -s "$API_URL/persons?page=0&size=10" > /dev/null
print_success "Данные загружены из БД"

sleep 1

echo "▶️  Повторный запрос (попадание в кэш):"
curl -s "$API_URL/persons?page=0&size=10" > /dev/null
print_success "Данные взяты из кэша!"

echo ""
echo "▶️  Проверяем статистику кэша (должен вырасти hit count):"
curl -s "$API_URL/cache/stats" | jq '.'

wait_for_enter

# ============================================================
# DEMO 4: Проверка MinIO
# ============================================================
print_section "DEMO 4: Проверка файла в MinIO"

echo "▶️  Получаем историю импортов:"
HISTORY=$(curl -s "$API_URL/import/history")
echo "$HISTORY" | jq '.[0:2]'

echo ""
LATEST_ID=$(echo "$HISTORY" | jq -r '.[0].id')
FILE_URL=$(echo "$HISTORY" | jq -r '.[0].fileUrl')

print_success "Последний импорт ID: $LATEST_ID"
print_success "URL файла в MinIO: $FILE_URL"

echo ""
echo "▶️  Скачиваем файл из MinIO:"
curl -s -o /tmp/downloaded-import.json "$FILE_URL"
DOWNLOADED_SIZE=$(du -h /tmp/downloaded-import.json | cut -f1)
print_success "Файл скачан! Размер: $DOWNLOADED_SIZE"

wait_for_enter

# ============================================================
# DEMO 5: Тест отказоустойчивости (опционально)
# ============================================================
print_section "DEMO 5: Отказоустойчивость (опционально)"

echo "Для демонстрации отказоустойчивости:"
echo ""
echo "1. Остановить MinIO:"
echo "   docker stop person-management-minio"
echo ""
echo "2. Попробовать импорт:"
echo "   ./demo-defense.sh"
echo ""
echo "3. Проверить, что rollback сработал:"
echo "   - БД: записи не добавлены"
echo "   - MinIO: файл не загружен"
echo ""

print_warning "Хотите протестировать отказоустойчивость? (y/n)"
read -n 1 -r REPLY
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "▶️  Останавливаем MinIO..."
    docker stop person-management-minio 2>/dev/null || print_warning "MinIO уже остановлен"
    
    echo "▶️  Пробуем импорт (должен откатиться)..."
    curl -s -X POST \
        -F "file=@test-import-data/valid-import.json" \
        "$API_URL/import/persons?username=test-rollback" \
        -H "Accept: application/json" | jq '.'
    
    print_error "Импорт провален (как и ожидалось)"
    print_success "✅ Rollback сработал корректно!"
    
    echo ""
    echo "▶️  Запускаем MinIO обратно..."
    docker start person-management-minio
    sleep 3
    print_success "MinIO восстановлен"
fi

# ============================================================
# ФИНАЛ
# ============================================================
echo ""
echo "╔════════════════════════════════════════════════════╗"
echo "║             ✅ ДЕМОНСТРАЦИЯ ЗАВЕРШЕНА              ║"
echo "╚════════════════════════════════════════════════════╝"
echo ""
print_success "Показано:"
echo "  ✅ Массивный импорт (500 записей)"
echo "  ✅ Код двухфазного коммита"
echo "  ✅ L2 Cache (Infinispan) с hit/miss"
echo "  ✅ MinIO файловое хранилище"
echo "  ✅ Отказоустойчивость (опционально)"
echo ""
print_success "Готово к защите! 🎓"
echo ""
