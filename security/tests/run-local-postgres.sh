#!/usr/bin/env bash
# Disposable synthetic database only. No inherited Cloud connection variables are used.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
work="$(mktemp -d /tmp/shehara-security-pg.XXXXXX)"
runner=()
if [ "$(id -u)" = 0 ]; then chown nobody:nogroup "$work"; runner=(runuser -u nobody --); fi
finish() { "${runner[@]}" pg_ctl -D "$work/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$work"; }
trap finish EXIT
"${runner[@]}" initdb -D "$work/data" -A trust -U phase1_test >/dev/null
"${runner[@]}" pg_ctl -D "$work/data" -l "$work/server.log" -o "-F -k $work -h '' -p 55439" -w start >/dev/null
args=(-X -v ON_ERROR_STOP=1 -h "$work" -p 55439 -U phase1_test -d postgres)
psql "${args[@]}" -f "$root/security/tests/fixtures/schema.sql" >/dev/null
psql "${args[@]}" -f "$root/security/tests/fixtures/baseline-functions.sql" >/dev/null
psql "${args[@]}" -f "$root/security/migrations/20270102_01_account_boundaries.sql" >/dev/null
psql "${args[@]}" -f "$root/security/tests/fixtures/auth-lifecycle.sql" >/dev/null
psql "${args[@]}" -f "$root/security/tests/account-boundaries.sql"

# Lifecycle insertion uses a distinct trusted connection, not SET ROLE from a user.
psql -X -v ON_ERROR_STOP=1 -h "$work" -p 55439 -U supabase_auth_admin -d postgres \
  -c "INSERT INTO public.test_auth_lifecycle(id) VALUES ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee');" >/dev/null
echo 'PASS: trusted auth lifecycle profile insertion'
