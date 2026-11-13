#!/usr/bin/env bash
set -euo pipefail

# target="atx_reindex_probe_k_idx"
target="atx_reindex_probe_pkey"

psql=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)

run_amcheck_or_stop() {
  echo "amcheck $1: select bt_index_check('${target}', true)"
  set +e

  # Test 1
  # ${psql[@]} -c "select pg_sleep(10); select bt_index_check('${target}'::regclass, true);"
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
  # ---------------------------------------------------------------------------

  # Test 2
  # PGAPPNAME="test1234" \
  # ${psql[@]} -c "select pg_sleep(10); select bt_index_check('${target}'::regclass, true);" &
  #
  # PSQL_PID=$!
  # echo "psql PID: $PSQL_PID"
  #
  # # Ждём, пока бэкенд создастся
  # sleep 2
  #
  # # Находим PID бэкенда по application_name
  # BACKEND_PID=$(${psql[@]} -t -c "
  #   SELECT pid FROM pg_stat_activity WHERE application_name = 'test1234' AND pid <> pg_backend_pid();
  # " | xargs)
  #
  # echo "Backend PID: $BACKEND_PID"
  #
  # timeout --foreground --kill-after=5 15 \
  #   gdb -p "$BACKEND_PID" \
  #       -ex "set confirm off" \
  #       -ex "add-symbol-file ${install}/lib/postgresql/amcheck.so" \
  #       -ex "directory ${repo}/contrib/amcheck" \
  #       -ex "break verify_nbtree.c:2809" \
  #       -ex "continue" \
  #       -ex "gcore ${repo}/../amcheck_core.dump" \
  #       -ex "thread apply all bt full" \
  #       -ex "quit || echo 'GDB exit by timeout...'"
  #
  # wait $PSQL_PID
  # PSQL_EXIT_CODE=$?
  #
  # set -e
  # if [[ $PSQL_EXIT_CODE -ne 0 ]]; then
  #   echo "AMCHECK FAILED during $1."
  #   touch /tmp/stop
  #   sleep 1
  #   rm /tmp/stop
  #   exit 1
  # fi
  # ---------------------------------------------------------------------------
}

echo "Preparing schema."
${psql[@]} <<'SQL'
create extension if not exists amcheck;

drop table if exists atx_reindex_probe cascade;
create table atx_reindex_probe (i serial primary key, k integer);
create index atx_reindex_probe_k_idx on atx_reindex_probe(k);

create or replace function atx_probe_insert()
    returns void
    language plpgsql
as $$
begin
    begin autonomous
      insert into atx_reindex_probe(k) values (1);
      begin autonomous
            insert into atx_reindex_probe(k) values (2);
      end;
    end;
end;
$$;
SQL

(
 while true; do
   # Increasing the pause slows down the fall
   ${psql[@]} -c "select atx_probe_insert(); -- select pg_sleep(500/1000.0);";
   test -f /tmp/stop && exit 0;
 done;
) &>/dev/null &

for item in $(seq 1 1000); do
  run_amcheck_or_stop "before_reindex_${item}"
    echo "Item ${item}:"
    # ${psql[@]} -c "reindex index concurrently ${target};"

    # Err ${psql[@]} -c "reindex index concurrently ${target}; reindex table concurrently atx_reindex_probe;"
    ${psql[@]} -c "reindex table atx_reindex_probe; reindex index concurrently ${target}; "

    #${psql[@]} -c "reindex index concurrently ${target};"
    #${psql[@]} -c "reindex table atx_reindex_probe;"
  run_amcheck_or_stop "after_reindex_${item}"
done

echo "No error after all REINDEX runs. Stopping writers."
touch /tmp/stop
sleep 1
rm /tmp/stop
exit 0



#create extension if not exists amcheck;
#
#drop table if exists atx_reindex_probe cascade;
#create table atx_reindex_probe (i serial primary key, k integer);
#create index atx_reindex_probe_k_idx on atx_reindex_probe(k);
#
#create or replace function atx_probe_insert()
#    returns void
#    language plpgsql
#as $$
#begin
#    begin autonomous
#      -- insert into atx_reindex_probe(k) OVERRIDING USER VALUE SELECT k FROM atx_reindex_probe;
#      insert into atx_reindex_probe(k) values (1);
#      update atx_reindex_probe set k = 3 where k = 1;
#      begin autonomous
#        insert into atx_reindex_probe(k) values (2);
#        begin autonomous
#          update atx_reindex_probe set k = 3 where k = 2;
#        end;
#        delete from atx_reindex_probe where k = 3;
#        insert into atx_reindex_probe(k) values (2);
#                begin autonomous
#                  update atx_reindex_probe set k = 3 where k = 1;
#                  insert into atx_reindex_probe(k) values (2);
#                                  begin autonomous
#                                    update atx_reindex_probe set k = 3 where k = 2;
#                                  end;
#                                  begin autonomous
#                                          insert into atx_reindex_probe(k) values (2);
#                                          begin autonomous
#                                            update atx_reindex_probe set k = 3 where k = 2;
#                                          end;
#                                          delete from atx_reindex_probe where k = 3;
#                                          insert into atx_reindex_probe(k) values (2);
#                                                  begin autonomous
#                                                    update atx_reindex_probe set k = 3 where k = 1;
#                                                    insert into atx_reindex_probe(k) values (2);
#                                                                    begin autonomous
#                                                                      update atx_reindex_probe set k = 3 where k = 2;
#                                                                    end;
#                                                                    update atx_reindex_probe set k = 3 where k = 1;
#
#                                  begin autonomous
#                                          insert into atx_reindex_probe(k) values (2);
#                                          begin autonomous
#                                            update atx_reindex_probe set k = 3 where k = 2;
#                                          end;
#                                          delete from atx_reindex_probe where k = 3;
#                                          insert into atx_reindex_probe(k) values (2);
#                                                  begin autonomous
#                                                    update atx_reindex_probe set k = 3 where k = 1;
#                                                    insert into atx_reindex_probe(k) values (2);
#                                                                    begin autonomous
#                                                                      update atx_reindex_probe set k = 3 where k = 2;
#                                                                    end;
#                                                                    update atx_reindex_probe set k = 3 where k = 1;
#                                                                    delete from atx_reindex_probe where k = 2;
#                                                                    insert into atx_reindex_probe(k) values (2);
#                                                                                    begin autonomous
#                                                                                      update atx_reindex_probe set k = 3 where k = 1;
#                                                                                    end;
#                                                                                    delete from atx_reindex_probe where k = 2;
#                                                                                    update atx_reindex_probe set k = 3 where k = 1;
#                                                                                    insert into atx_reindex_probe(k) values (2);
#                                                                                                    begin autonomous
#                                                                                                      update atx_reindex_probe set k = 3 where k = 2;
#                                                                                                    end;
#                                                                                                    delete from atx_reindex_probe where k = 2;
#                                                                                                    insert into atx_reindex_probe(k) values (2);
#                                                                                                                    begin autonomous
#                                                                                                                      update atx_reindex_probe set k = 3 where k = 2;
#                                                                                                                    end;
#                                                                                                                    delete from atx_reindex_probe where k = 2;
#                                                  end;
#                                                  delete from atx_reindex_probe where k = 2;
#                                        end;                                  delete from atx_reindex_probe where k = 2;
#                                                                    insert into atx_reindex_probe(k) values (2);
#                                                                                    begin autonomous
#                                                                                      update atx_reindex_probe set k = 3 where k = 1;
#                                                                                    end;
#                                                                                    delete from atx_reindex_probe where k = 2;
#                                                                                    update atx_reindex_probe set k = 3 where k = 1;
#                                                                                    insert into atx_reindex_probe(k) values (2);
#                                                                                                    begin autonomous
#                                                                                                      update atx_reindex_probe set k = 3 where k = 2;
#                                                                                                    end;
#                                                                                                    delete from atx_reindex_probe where k = 2;
#                                                                                                    insert into atx_reindex_probe(k) values (2);
#                                                                                                                    begin autonomous
#                                                                                                                      update atx_reindex_probe set k = 3 where k = 2;
#                                                                                                                    end;
#                                                                                                                    delete from atx_reindex_probe where k = 2;
#                                                  end;
#                                                  delete from atx_reindex_probe where k = 2;
#                                        end;
#                                  update atx_reindex_probe set k = 3 where k = 1;
#                                  delete from atx_reindex_probe where k = 2;
#                                  insert into atx_reindex_probe(k) values (2);
#                                                  begin autonomous
#                                                    update atx_reindex_probe set k = 3 where k = 1;
#                                                  end;
#                                                  delete from atx_reindex_probe where k = 2;
#                                                  update atx_reindex_probe set k = 3 where k = 1;
#                                                  insert into atx_reindex_probe(k) values (2);
#                                                                  begin autonomous
#                                                                    update atx_reindex_probe set k = 3 where k = 2;
#                                                                  end;
#                                                                  delete from atx_reindex_probe where k = 2;
#                                                                  insert into atx_reindex_probe(k) values (2);
#                                                                                  begin autonomous
#                                                                                    update atx_reindex_probe set k = 3 where k = 2;
#                                                                                  end;
#                                                                                  delete from atx_reindex_probe where k = 2;
#                end;
#                delete from atx_reindex_probe where k = 2;
#      end;
#    end;
#end;