#!/usr/bin/env bash
# Kredi bütünlüğü regresyon testleri.
#
# Migration zincirini boş bir veritabanına uygular ve para mantığını doğrular.
# Docker/Supabase yığınına ihtiyaç duymaz — yalnız yerel bir Postgres yeter.
#
#   ./supabase/tests/run.sh
#
# Kapsam: ücretli soru kilitlenmesi, ödüllü reklam günlük sınırı (Europe/Istanbul),
# takılan fal kurtarma + idempotency, ledger sebep kısıtı.
set -euo pipefail

DB="${FALCIM_TEST_DB:-falcim_test}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"

if ! pg_isready -q; then
  echo "Postgres çalışmıyor. (brew services start postgresql@16)" >&2
  exit 1
fi

echo "▸ $DB yeniden oluşturuluyor"
psql -d postgres -q -c "drop database if exists $DB;" -c "create database $DB;"

echo "▸ Supabase şema stub'ları"
# wal_level uyarısı beklenen (logical replication testte gereksiz), hata değil.
psql -d "$DB" -q -v ON_ERROR_STOP=1 -f "$HERE/00_stub.sql" 2>&1 \
  | grep -vE "wal_level|^HINT:" || true


echo "▸ migration'lar"
for m in "$ROOT"/supabase/migrations/*.sql; do
  psql -d "$DB" -q -v ON_ERROR_STOP=1 -f "$m"
  echo "  ✓ $(basename "$m")"
done

echo "▸ testler"
psql -d "$DB" -q -v ON_ERROR_STOP=1 -f "$HERE/01_credit_integrity.sql"
