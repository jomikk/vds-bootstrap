#!/usr/bin/env bash
set -euo pipefail

BIN="${BIN:-${install}/bin}"
DATA="${HOME}/sandbox/slonik/19494/data"
PORT=55435

#rm -rf "${DATA}"
#"${BIN}/initdb" -D "${DATA}" -U postgres --no-sync >/dev/null
#"${BIN}/pg_ctl" -D "${DATA}" \
#  -o "-p ${PORT} -k /tmp -c shared_buffers=8MB -c fsync=off" \
#  -l "${DATA}/pg.log" -w start >/dev/null
#
#cleanup() {
#  jobs -p | xargs -r kill -9 2>/dev/null || true
#  "${BIN}/pg_ctl" -D "${DATA}" -m immediate stop >/dev/null 2>&1 || true
#}
#trap cleanup EXIT
#
#PIPE_IN=$(mktemp -u /tmp/psql_proof_in.XXXXXX)
#mkfifo "${PIPE_IN}"
#"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -XqAt < "${PIPE_IN}" > /tmp/psql_proof_out.log 2>&1 &
#exec 3>"${PIPE_IN}"
#
#echo "SELECT pg_backend_pid();" >&3
#sleep 0.5
#BACKEND_PID=$(tail -n 1 /tmp/psql_proof_out.log | tr -d '[:space:]')
#echo "[Info] Backend PID: ${BACKEND_PID}"
#
## 1. Заполняем 8MB shared_buffers грязными страницами и ждем до 'READY'
#cat <<'SQL' >&3
#CREATE TABLE filler (id int, pad text) WITH (autovacuum_enabled = false);
#INSERT INTO filler SELECT g, repeat('X', 1000) FROM generate_series(1, 15000) g;
#CREATE TABLE target_bulk (id int, payload text) WITH (autovacuum_enabled = false);
#INSERT INTO target_bulk VALUES (0, 'init');
#SELECT 'READY';
#SQL
#
#until grep -q '^READY$' /tmp/psql_proof_out.log 2>/dev/null; do
#  sleep 0.2
#done
#
## 2. Подключаем gdb к свободному процессу
#timeout 30 gdb -p "${BACKEND_PID}" --batch \
#  -iex "set debuginfod enabled off" \
#  -ex "b GetVictimBuffer if BuildInHTRefCountEntry == 1" \
#  -ex "c" \
#  -ex "p BuildInHTRefCountEntry" \
#  -ex "b AbortTransaction" \
#  -ex "call (void) siglongjmp(PG_exception_stack, 1)" \
#  -ex "p BuildInHTRefCountEntry" > /tmp/gdb_proof.log 2>&1 &
#GDB_PID=$!
#
#sleep 1
#
## 3. Запускаем массовую вставку — теперь она походит и упирается в Breakpoint 1
#echo "[Info] Sending bulk INSERT..."
#echo "INSERT INTO target_bulk SELECT g, repeat('A', 900) FROM generate_series(1, 5000) g;" >&3
#
#wait "${GDB_PID}" || true
#cat /tmp/gdb_proof.log
#
#exec 3>&-
#rm -f "${PIPE_IN}" /tmp/gdb_proof.log /tmp/psql_proof_out.log
#
#configure ...
#install ...
#initdb: --icu-locale not specified, using lc_collate
#initdb: warning: enabling "trust" authentication for local connections
#initdb: hint: You can change this by editing pg_hba.conf or using the option -A, or --auth-local and --auth-host, the next time you run initdb.
#[Info] Backend PID: 366323
#[Info] Sending bulk INSERT...
#[Thread debugging using libthread_db enabled]
#Using host libthread_db library "/lib64/libthread_db.so.1".
#0x00007f619347656e in __internal_syscall_cancel () from /lib64/libc.so.6
#Breakpoint 1 at 0xa446b0: file /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c, line 2781.
#
#Breakpoint 1, GetVictimBuffer (strategy=0x0, io_context=IOCONTEXT_NORMAL) at /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c:2781
#2781            if (!BuildInHTRefCountEntry)
#$1 = true
#Breakpoint 2 at 0x511cb5: file /home/jomikk/issues/20249/ent/build/../src/backend/access/transam/xact.c, line 3204.
#
#Breakpoint 2, AbortTransaction () at /home/jomikk/issues/20249/ent/build/../src/backend/access/transam/xact.c:3204
#3204            TransactionState s = CurrentTransactionState;
#The program being debugged stopped while in a function called from GDB.
#Evaluation of the expression containing the function
#(siglongjmp) will be abandoned.
#When the function is done executing, GDB will silently stop.
#$2 = true
#[Inferior 1 (process 366323) detached]
#No coredumps found.





rm -rf "${DATA}"
"${BIN}/initdb" -D "${DATA}" -U postgres --no-sync >/dev/null
"${BIN}/pg_ctl" -D "${DATA}" \
  -o "-p ${PORT} -k /tmp -c shared_buffers=8MB -c fsync=off" \
  -l "${DATA}/pg.log" -w start >/dev/null

cleanup() {
  jobs -p | xargs -r kill -9 2>/dev/null || true
  "${BIN}/pg_ctl" -D "${DATA}" -m immediate stop >/dev/null 2>&1 || true
}
trap cleanup EXIT

PIPE_IN=$(mktemp -u /tmp/psql_proof_in.XXXXXX)
mkfifo "${PIPE_IN}"
"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -XqAt < "${PIPE_IN}" > /tmp/psql_proof_out.log 2>&1 &
exec 3>"${PIPE_IN}"

echo "SELECT pg_backend_pid();" >&3
sleep 0.5
BACKEND_PID=$(tail -n 1 /tmp/psql_proof_out.log | tr -d '[:space:]')
echo "[Info] Backend PID: ${BACKEND_PID}"

cat <<'SQL' >&3
CREATE TABLE filler (id int, pad text) WITH (autovacuum_enabled = false);
INSERT INTO filler SELECT g, repeat('X', 1000) FROM generate_series(1, 15000) g;
CREATE TABLE target_bulk (id int, payload text) WITH (autovacuum_enabled = false);
INSERT INTO target_bulk VALUES (0, 'init');
SELECT 'READY';
SQL

until grep -q '^READY$' /tmp/psql_proof_out.log 2>/dev/null; do
  sleep 0.2
done

# Запускаем gdb:
# 1) Ловим GetVictimBuffer из ExtendBufferedRelShared -> печатаем ($1 = true)
# 2) Выбрасываем ERROR через siglongjmp -> ловим AbortTransaction -> печатаем ($2 = true)
# 3) Отключаем Breakpoint 2 и ставим Breakpoint 3 на возврат (finish) следующего GetVictimBuffer
# 4) Продолжаем выполнение -> на следующем запросе входим в GetVictimBuffer (видим $3 = true на входе)
#    и выходим из него (видим $4 = false на выходе)
timeout 30 gdb -p "${BACKEND_PID}" --batch \
  -iex "set debuginfod enabled off" \
  -ex "b GetVictimBuffer if BuildInHTRefCountEntry == 1" \
  -ex "c" \
  -ex "printf \"[1] Inside GetVictimBuffer (bulk extend): BuildInHTRefCountEntry = %d\n\", BuildInHTRefCountEntry" \
  -ex "delete 1" \
  -ex "b AbortTransaction" \
  -ex "call (void) siglongjmp(PG_exception_stack, 1)" \
  -ex "printf \"[2] Inside AbortTransaction (after ERROR): BuildInHTRefCountEntry = %d\n\", BuildInHTRefCountEntry" \
  -ex "delete 2" \
  -ex "b GetVictimBuffer" \
  -ex "c" \
  -ex "printf \"[3] Entry of NEXT GetVictimBuffer (normal read): BuildInHTRefCountEntry = %d\n\", BuildInHTRefCountEntry" \
  -ex "finish" \
  -ex "printf \"[4] Exit of NEXT GetVictimBuffer (after reset): BuildInHTRefCountEntry = %d\n\", BuildInHTRefCountEntry" > /tmp/gdb_proof.log 2>&1 &
GDB_PID=$!

sleep 1

echo "[Info] Step 1: Sending bulk INSERT (will abort inside GetVictimBuffer)..."
echo "INSERT INTO target_bulk SELECT g, repeat('A', 900) FROM generate_series(1, 5000) g;" >&3
sleep 1

echo "[Info] Step 2: Sending normal SELECT in the SAME session (triggers next eviction)..."
echo "SELECT count(*) FROM filler;" >&3

wait "${GDB_PID}" || true
cat /tmp/gdb_proof.log

exec 3>&-
rm -f "${PIPE_IN}" /tmp/gdb_proof.log /tmp/psql_proof_out.log

# [Info] Backend PID: 402604
# [Info] Step 1: Sending bulk INSERT (will abort inside GetVictimBuffer)...
# [Info] Step 2: Sending normal SELECT in the SAME session (triggers next eviction)...
# [Thread debugging using libthread_db enabled]
# Using host libthread_db library "/lib64/libthread_db.so.1".
# 0x00007f2938c7656e in __internal_syscall_cancel () from /lib64/libc.so.6
# Breakpoint 1 at 0xa446b0: file /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c, line 2781.
#
# Breakpoint 1, GetVictimBuffer (strategy=0x0, io_context=IOCONTEXT_NORMAL) at /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c:2781
# 2781            if (!BuildInHTRefCountEntry)
# [1] Inside GetVictimBuffer (bulk extend): BuildInHTRefCountEntry = 1
# Breakpoint 2 at 0x511cb5: file /home/jomikk/issues/20249/ent/build/../src/backend/access/transam/xact.c, line 3204.
#
# Breakpoint 2, AbortTransaction () at /home/jomikk/issues/20249/ent/build/../src/backend/access/transam/xact.c:3204
# 3204            TransactionState s = CurrentTransactionState;
# The program being debugged stopped while in a function called from GDB.
# Evaluation of the expression containing the function
# (siglongjmp) will be abandoned.
# When the function is done executing, GDB will silently stop.
# [2] Inside AbortTransaction (after ERROR): BuildInHTRefCountEntry = 1
# Breakpoint 3 at 0xa446b0: file /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c, line 2781.
#
# Breakpoint 3, GetVictimBuffer (strategy=0x0, io_context=IOCONTEXT_NORMAL) at /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c:2781
# 2781            if (!BuildInHTRefCountEntry)
# [3] Entry of NEXT GetVictimBuffer (normal read): BuildInHTRefCountEntry = 1
# 0x0000000000a440b2 in BufferAlloc (smgr=0x2be318b0, relpersistence=112 'p', forkNum=MAIN_FORKNUM, blockNum=3, strategy=0x0, onlyInMemory=false, foundPtr=0x7ffec4c08d5b, io_context=IOCONTEXT_NORMAL) at /home/jomikk/issues/20249/ent/build/../src/backend/storage/buffer/bufmgr.c:2481
# 2481            victim_buffer = GetVictimBuffer(strategy, io_context);
# Value returned is $1 = 296
# [4] Exit of NEXT GetVictimBuffer (after reset): BuildInHTRefCountEntry = 0
# [Inferior 1 (process 402604) detached]

# [1] Inside GetVictimBuffer (bulk extend): BuildInHTRefCountEntry = 1 — массовое расширение (ExtendBufferedRelShared) взвело флаг в true.
# [2] Inside AbortTransaction (after ERROR): BuildInHTRefCountEntry = 1 — при выбросе исключения внутри GetVictimBuffer() транзакция откатилась, но флаг не сбросился и остался равным true.
# [3] Entry of NEXT GetVictimBuffer (normal read): BuildInHTRefCountEntry = 1 — на следующем обычном запросе SELECT (через BufferAlloc(), который вообще не связан с массовым расширением) процесс вошёл в GetVictimBuffer() с ложно установленным флагом 1 и пропустил вызов ReservePrivateRefCountEntry().
# [4] Exit of NEXT GetVictimBuffer (after reset): BuildInHTRefCountEntry = 0 — флаг сбросился в 0 только после штатного завершения этого следующего вытеснения.


