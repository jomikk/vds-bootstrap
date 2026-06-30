#!/usr/bin/env bash
set -euo pipefail

# target="atx_reindex_probe_k_idx"
target="atx_reindex_probe_pkey"

psql=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)

run_amcheck_or_stop() {
  echo "amcheck $1: select bt_index_check('${target}', true)"
  set +e
  ${psql[@]} -c "select bt_index_check('${target}'::regclass, true);"
  local rc=$?
  set -e
  if [[ "$rc" -ne 0 ]]; then
    echo "AMCHECK FAILED during $1."
    touch /tmp/stop
    sleep 1
    rm /tmp/stop
    exit 1
  fi
}

echo "Preparing schema."
${psql[@]} <<'SQL'
create extension if not exists amcheck;

do $$
    begin
        begin autonomous
        perform 1;
        end;
    end;
$$ language plpgsql;

drop table if exists atx_reindex_probe cascade;
create table atx_reindex_probe (i serial primary key, k integer not null default 0) with (fillfactor = 30);

insert into atx_reindex_probe(k)
--select gs::int from generate_series(1, 200) as gs;
select (gs % 1000)::int from generate_series(1, 200) as gs;

create index atx_reindex_probe_k_idx on atx_reindex_probe(k);

create or replace function atx_probe_insert()
    returns void
    language plpgsql
as $$
begin
    begin autonomous
      insert into atx_reindex_probe(k)
      values ((random() * 1000)::int);
    end;
end;
$$;
SQL

(
 while true; do
   ${psql[@]} -c "begin; select atx_probe_insert(); select pg_sleep(5/1000.0); rollback;";
   test -f /tmp/stop && exit 0;
 done;
) &>/dev/null &

for item in $(seq 1 1000); do
  run_amcheck_or_stop "before_reindex_${item}"
  echo "Item ${item}:"
  ${psql[@]} -c "reindex index concurrently ${target};"
  run_amcheck_or_stop "after_reindex_${item}"
done

echo "No error after all REINDEX runs. Stopping writers."
touch /tmp/stop
sleep 1
rm /tmp/stop
exit 0
