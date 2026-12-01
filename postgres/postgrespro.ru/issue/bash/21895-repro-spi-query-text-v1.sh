#!/bin/bash

# =============================================================================
# PGPRO-21895 «Сохранять текст запроса в случае _SPI_* вызова».
# Воспроизведение из эпика задачи (описание под задачей). v1
#
# Эпик (описание PGPRO-21895): plpgsql-функции test_func_1/test_func_2
# (вложенный _SPI_* вызов: test_func_2() -> PERFORM test_func_1()),
# SET pg_stat_statements.track = 'all', pg_stat_statements_reset(0, 0, 0),
# повторный SELECT test_func_2(), SELECT query, calls FROM pg_stat_statements
# ORDER BY 1.
#
# Баг: в pgpro_stat_statements тексты запросов вложенных _SPI_* вызовов
# после reset ПУСТЫЕ (calls=1, query=''): кэшированные plpgsql-планы заново
# не проходят post_parse_analyze -> jstate не сохраняется в queryEnv ->
# нормализация невозможна, а pgpro_stat_statements хранит только
# нормализованные тексты (комментарий s.derevyanko). Vanilla
# pg_stat_statements сохраняет тексты.
#
# Прогон 1 — БЕЗ фикса: 39197a76e3f0e3d130f0dafddf151218b888e3e7
#     (родитель коммита фикса):  прогноз — 2 строки с пустым query;
# Прогон 2 — С фиксом: e5a71b702a0485d82ff216c4c793ec220b4e3c3e
#     («[PGPRO-21895] Allow saving query and plan texts without
#     normalization», ветка 21895-std-19):  прогноз — пустых строк нет.
#
# Ветки задачи 20727-{std,ent}-19.1-21-QPS-engine-merge ждут мержа, в них
# больше ничего не вливаем — фикс на их основе (комментарий m.litsarev).
#
# ent на собственном порту 50543 (чужие CI-постмастера на 5432), socket
# в /tmp. Конфиг как у модуля: shared_preload_libraries =
# 'pgpro_stat_statements', compute_query_id = 'regress'.
#
# Запуск:
#   bash ~/sandbox/slonik/21895/21895-repro-spi-query-text-v1.sh \
#     2>&1 | tee ~/sandbox/slonik/21895/21895-repro-v1-run.log
# =============================================================================

port_verify() {
  # $1 = port; проверяет, что слушающий сокет на порту принадлежит
  # постмастеру, зарегистрированному pg_ctl status для ${data}.
  local sock_pid ctl_pid
  ctl_pid=$(${install}/bin/pg_ctl status -D ${data} 2>/dev/null | sed -n 's/.*PID: \([0-9]*\).*/\1/p')
  sock_pid=$(ss -xlp 2>/dev/null | grep ".s.PGSQL.${1}" | sed -n 's/.*pid=\([0-9]*\).*/\1/p' | head -1)
  if [ -n "${ctl_pid}" ] && [ "${ctl_pid}" = "${sock_pid}" ]; then
    echo "port verify OK: our postmaster pid=${ctl_pid} on port ${1}"
    return 0
  fi
  echo "FAIL: port ${1} postmaster mismatch (ctl=${ctl_pid}, sock=${sock_pid}) — foreign server?"
  return 1
}

# --- ppg: в вашей сессии экспортируется из ~/.bashrc; на случай автономного
# --- запуска (nohup) — явный fallback и проверка.
ppg=${ppg:-${HOME}/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru}
[ -f "${ppg}/bash/func-pg.sh" ] || { echo "FAIL: не найден ${ppg}/bash/func-pg.sh — задайте переменную ppg"; exit 1; }

nofix_empty=
fix_empty=

{
  begin_time=$(date +'%Y-%m-%d %H:%M:%S')
  token_time=$(date +%s.%6N)
  tokens=(
    'Aborted'
    'Segmentation'
    'buffer overflow detected'
    'VALGRINDERROR'
    'could not read from file'
  )
}

# ---------------------------------------------------------------------------
# 0. Окружение: func-pg.sh, чистка ЧУЖИХ постмастеров, ccache, SQL эпика.
# ---------------------------------------------------------------------------
{
  source ${ppg}/bash/func-pg.sh
}
{
  killall postgres
  sleep 2
  killall postgres 2>/dev/null
}
{
  ccache --clear --zero-stats
  wait
  ccache -s
}

{
  # SQL эпика — один файл: SET track='all' и кэш plpgsql живут в одном
  # сеансе psql. Последовательность запросов — как в описании задачи:
  # первый SELECT test_func_2() наполняет кэш, reset, повторный вызов
  # гоняет вложенный _SPI_* по кэшу.
  cat > /tmp/21895-epic-test.sql <<'EOF'
CREATE OR REPLACE FUNCTION test_func_1() RETURNS void AS
$$
  BEGIN
      PERFORM 1;
  END
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION test_func_2() RETURNS void AS
$$
  BEGIN
    PERFORM test_func_1();
  END
$$ LANGUAGE plpgsql;

SELECT test_func_2();

SET pg_stat_statements.track = 'all';
SELECT pg_stat_statements_reset(0, 0, 0) IS NOT NULL AS t;

SELECT test_func_2();

SELECT query, calls FROM pg_stat_statements ORDER BY 1;
EOF
}

# ---------------------------------------------------------------------------
# 1. Прогон БЕЗ фикса — 39197a76e3f (родитель e5a71b70).
# ---------------------------------------------------------------------------
{
  echo "============================================================"
  echo "=== Прогон 1: БЕЗ фикса (39197a76e3f) — ожидаем 2 пустых query"
  echo "============================================================"

  kill-pg
  env-pg ~/issues/21895/ent
  git-pg 39197a76e3f
  install-pg

  # install-pg только СОБИРАЕТ модуль pgpro_stat_statements; ставим
  # extension (.control/.sql/.so) в ${install}.
  goto build; ( make -sj$(nproc) -C src/test/modules/pgpro_stat_statements install ) || echo "FAIL: install pgpro_stat_statements"
  goto home

  [ -x "${install}/bin/postgres" ] || { echo "FAIL: сборка не удалась"; exit 1; }

  # Свежий кластер: ${data} = ${install}/data — тестовый каталог,
  # создаётся этим скриптом, поэтому пересоздаём для чистого прогона.
  rm -rf ${data}
  init-pg
  {
    # echo "port = 50543" >> ${data}/postgresql.conf
    # echo "unix_socket_directories = '/tmp'" >> ${data}/postgresql.conf
    echo "shared_preload_libraries = 'pgpro_stat_statements'" >> ${data}/postgresql.conf
    echo "compute_query_id = 'regress'" >> ${data}/postgresql.conf
  }
  start-pg
  # port_verify 50543 || exit 1

  cd ${install} && (
    ./bin/psql --pset=pager=off -d postgres \
      -c "CREATE EXTENSION pgpro_stat_statements;"
  )
  ./bin/psql --pset=pager=off -d postgres -v ON_ERROR_STOP=1 \
    -f /tmp/21895-epic-test.sql || echo "FAIL: SQL эпика упал (прогон 1)"

  nofix_empty=$(./bin/psql --pset=pager=off -t -A -d postgres \
    -c "SELECT count(*) FROM pg_stat_statements WHERE query = '' or query is null;")
  echo "ПУСТЫХ текстов (без фикса): ${nofix_empty} (ожидаем 2)"

  stop-pg
  # --- страховка: если сервер не остановился, убиваем; лог сохраняется.
  { sleep 2; pgrep -x postgres >/dev/null 2>&1 && (killall -9 postgres; sleep 3; echo "forced killall -9 postgres"); } || true
  log-token-pg
}

# ---------------------------------------------------------------------------
# 2. Прогон С фиксом — e5a71b70 (ветка 21895-std-19).
# ---------------------------------------------------------------------------
{
  echo "============================================================"
  echo "=== Прогон 2: С фиксом (e5a71b70) — ожидаем 0 пустых query"
  echo "============================================================"

  kill-pg
  env-pg ~/issues/21895/ent
  git-pg e5a71b70
  install-pg

  goto build; ( make -sj$(nproc) -C src/test/modules/pgpro_stat_statements install ) || echo "FAIL: install pgpro_stat_statements"
  goto home

  [ -x "${install}/bin/postgres" ] || { echo "FAIL: сборка не удалась"; exit 1; }

  rm -rf ${data}
  init-pg
  {
    # echo "port = 50543" >> ${data}/postgresql.conf
    # echo "unix_socket_directories = '/tmp'" >> ${data}/postgresql.conf
    echo "shared_preload_libraries = 'pgpro_stat_statements'" >> ${data}/postgresql.conf
    echo "compute_query_id = 'regress'" >> ${data}/postgresql.conf
  }
  start-pg
  # port_verify 50543 || exit 1

  cd ${install} && (
    ./bin/psql --pset=pager=off -d postgres \
      -c "CREATE EXTENSION pgpro_stat_statements;"
  )
  ./bin/psql --pset=pager=off -d postgres -v ON_ERROR_STOP=1 \
    -f /tmp/21895-epic-test.sql || echo "FAIL: SQL эпика упал (прогон 2)"

  fix_empty=$(./bin/psql --pset=pager=off -t -A -d postgres \
    -c "SELECT count(*) FROM pg_stat_statements WHERE query = '' or query is null;")
  echo "ПУСТЫХ текстов (с фиксом): ${fix_empty} (ожидаем 0)"

  stop-pg
  { sleep 2; pgrep -x postgres >/dev/null 2>&1 && (killall -9 postgres; sleep 3; echo "forced killall -9 postgres"); } || true
  log-token-pg

  since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
  echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
  coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1
}

# ---------------------------------------------------------------------------
# Итог: сравнение двух прогонов.
# ---------------------------------------------------------------------------
{
  echo "============================================================"
  echo "=== ИТОГ ==="
  echo "пустых query без фикса (39197a76e3f): ${nofix_empty:-N/A}"
  echo "пустых query с фиксом  (e5a71b70):    ${fix_empty:-N/A}"

  if [ -n "${nofix_empty}" ] && [ "${nofix_empty}" -gt 0 ]; then
    if [ -n "${fix_empty}" ] && [ "${fix_empty}" -eq 0 ]; then
      echo "REPRO OK: баг PGPRO-21895 воспроизведён — пустые тексты _SPI_*"
      echo "          после reset, фикс e5a71b70 их сохраняет."
    else
      echo "REPRO PARTIAL: баг воспроизведён, но фикс НЕ спасает (${fix_empty})."
    fi
  elif [ -n "${nofix_empty}" ] && [ "${nofix_empty}" -eq 0 ]; then
    echo "REPRO FAIL: на коммите без фикса пустых текстов нет — не воспроизвёлся."
  else
    echo "REPRO FAIL: счётчики пустые — прогоны не дошли до проверки."
  fi
  echo "log: ${log}"
}

cd ${home}
