

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19108/ent;
  export branch=origin/19108-ent-18;
  # export branch=d7629b25e7ade33545bc158ca9e6eda9bba52cd7;
  export patch=${notes}/patch/task/19108-v-syntax-check.patch;
  export script=${notes}/bash/19108-v1-test.sh
}

env-pg ${repo}
git-pg ${branch} ${patch}
ins-pg 5432

init-pg
start-pg

# T1
# psql-f ${notes}/sql-by-tasks/19108-c.sql

# T2
{
  chmod +x ${script}
  ${script}
}

cd ${home}
```


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19108/ent;
  export branch=origin/19108-ent-18;
  # export branch=d7629b25e7ade33545bc158ca9e6eda9bba52cd7;
  # export patch=${notes}/patch/task/19108-v-syntax-check.patch
}

env-pg ${repo}
git-pg ${branch}
ins-v-pg 5432

init-pg
start-pg
valg-pg
#
## T1
psql-f ${notes}/sql-by-tasks/19108-c.sql
log-pg

cd ${build} && (
  make -sj$(nproc) installcheck -C contrib/pgpro_gbtree
)


cd ${build} && (
  make -sj$(nproc) installcheck -C src/test/regress
)
  
cd ${home}
```




cd ${build}/src/test/regress && (
item=0
while true; do
item=$((item + 1))
./pg_regress \
--inputdir=${repo}/src/test/regress \
--dlpath=${build}/src/test/regress \
--bindir=${install}/bin \
--max-concurrent-tests=20 \
test_setup create_view create_index | tee /dev/tty | grep -q "not ok 3" && (
cp ${build}/src/test/regress/regression.diffs ~/upload/diff_without_valg_2/${item}.diffs
)
done
)




```bash
${install}/bin/postgres --syntax <<SQL
create table orders (
                        order_id int2s22,
                        order_date date,
                        constraint orders_pk primary key (order_date)
) partition by range (order_date);
SQL

export p19108=/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/case-by-qa/python/issue-19108.py
echo "$(python ${p19108})" | ${install}/bin/postgres --syntax

# Создаём канал
mkfifo /tmp/query_pipe

# Запускаем postgres --syntax, читающий из канала
${install}/bin/postgres --syntax < /tmp/query_pipe &
# Запускаем postgres в фоне с игнорированием ошибок
(${install}/bin/postgres --syntax < /tmp/query_pipe || true) &

# Пишем из Python в канал
python3 script.py > /tmp/query_pipe


# v.2
python ${p19108} | while read -r line; do
    echo "--- Проверка: $line"
    echo "$line" | ${install}/bin/postgres --syntax 2>&1
done

# v.3
sudo find / -type p 2>/dev/null

[[ -p /tmp/query_pipe ]] && echo "exists" || echo "not exists"
# 1. Создаём именованный канал
mkfifo /tmp/query_pipe

# 2. Запускаем читающую сторону в фоне
(
    # Читаем построчно из FIFO
    while IFS= read -r line; do
        # Пропускаем пустые строки, если нужно
        [[ -z "$line" ]] && continue
        echo "--- Проверка: $line"
        # Передаём строку в postgres --syntax
        echo "$line" | ${install}/bin/postgres --syntax 2>&1
    done < /tmp/query_pipe
) &

# 3. Запускаем пишущую сторону (перенаправляем stdout в FIFO)
python ${p19108} > /tmp/query_pipe

# 4. Ждём завершения фонового процесса
wait

# 5. Удаляем канал
rm -f /tmp/query_pipe


```

```bash
echo -e '#include <fcntl.h>\n#include <unistd.h>\n int main(){int fd=open("/tmp/query_pipe",O_WRONLY);close(fd);return 0;}' | gcc -x c - -o /tmp/write_pipe && ls -l /tmp/write_pipe

```

n





```sql
CREATE EXTENSION IF NOT EXISTS pgpro_gbtree;

CREATE TABLE orders (
  order_id int,
  order_date date,
  CONSTRAINT orders_pk PRIMARY KEY (order_date)
) PARTITION BY RANGE (order_date);

CREATE TABLE q1 PARTITION OF orders FOR VALUES FROM ('2026-01-01') TO ('2026-07-01');

CREATE UNIQUE INDEX orders_gidx ON orders USING gbtree (order_id);

CREATE TABLE order_items (
  order_id bigint,
  product_id int,
  CONSTRAINT order_items_fk FOREIGN KEY (order_id) REFERENCES orders (order_id)
) PARTITION BY REFERENCE (order_items_fk);

SELECT * FROM order_items WHERE order_id = 103;
```





## 18666

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/18666/ent;
  # export branch=origin/19108-ent-18;
  export branch=5d301a9959c4916de9be2eb3a6622e6a0c7d95ef; # 18666-ent-master;
}

env-pg ${repo}
git-pg ${branch}
ins-pg 5432

init-pg
start-pg

# T1
# psql-f ${notes}/sql-by-tasks/19108-c.sql

  declare -A gucs=(
    [val1]="superuser:event_triggers:on" 
    [val2]="superuser:event_triggers:off"
    
    [val3]="superuser:enable_large_mem_buffers:on"
    [val4]="superuser:enable_large_mem_buffers:off" 
    
    [val5]="superuser:enable_part_by_ref:on" 
    [val6]="superuser:enable_part_by_ref:off"

    [val7]="superuser:enable_btree_bulk_extension:on"
    [val8]="superuser:enable_btree_bulk_extension:off"    

    [val9]="superuser:enable_append_optimized:on"
    [val10]="superuser:enable_append_optimized:off"

    [val11]="superuser:enable_atx:on"
    [val12]="superuser:enable_atx:off"
    
    [val13]="superuser:log_lock_waits:on"
    [val14]="superuser:log_lock_waits:off"

    [val15]="user:enable_fk_scalability:on"
    [val16]="user:enable_fk_scalability:off"
    
    [val17]="superuser:wal_recycle:on"
    [val18]="superuser:wal_recycle:off"
    
    [val20]="superuser:update_process_title:on"
    [val19]="superuser:update_process_title:off"
    [val21]="superuser:update_process_title:-4424"
    
    [val22]="superuser:ignore_checksum_failure:on"
    [val23]="superuser:ignore_checksum_failure:off"
    [val24]="superuser:ignore_checksum_failure:-4424"


  )

for test in $(seq 1 24); do
{
  # echo "Default value.";
  # get-guc "${gucs[val${test}]}";
  set-guc "${gucs[val${test}]}";
  get-guc "${gucs[val${test}]}";
}
done;

#cd ${build} && (
#  make -sj$(nproc) -C src/test/regress installcheck
#)
  
#set-guc "${gucs[off4]}"
#get-guc "${gucs[off4]}"
#
#set-guc "${gucs[on5]}" 
#get-guc "${gucs[on5]}"
#
##cd ${build} && (
##  make -sj$(nproc) -C src/test/regress installcheck
##)
#  
#set-guc "${gucs[off5]}"
#get-guc "${gucs[off5]}"
#
#
#
#set-guc "${gucs[on6]}" 
#get-guc "${gucs[on6]}"
#
##cd ${build} && (
##  make -sj$(nproc) -C src/test/regress installcheck
##)
#  
#set-guc "${gucs[off6]}"
#get-guc "${gucs[off6]}"
#
##cd ${build} && (
##  make -sj$(nproc) -C src/test/regress installcheck
##)

cd ${home}
```


```sql
select context, category, count(*),
       (select string_agg(t.name,',')
        from pg_settings t
        where (t.context, t.category) = (tt.context, tt.category)
          and t.name in ('enable_atx', 'enable_append_optimized', 'enable_part_by_ref'))
from pg_settings tt
group by context, category
order by context, category;
```


```text
53.8. pg_file_settings #
В представлении pg_file_settings показывается сводное содержимое файлов конфигурации сервера.
setting could not be applied (Настройка не может быть применена)
для context - superuser

$ set-guc "${gucs[off4]}"
Try set guc : enable_atx with value : off
[12:06:27.137] jomikk@fedora:build$ get-guc "${gucs[off4]}"
Get guc (by /home/jomikk/issue/18666/ent/build/install/data/postgresql.conf)
991
enable_atx = off
stmt :
     method      |    name    | value 
-----------------+------------+-------
 current_setting | enable_atx | on
(1 row)

      method      |    name    | value | applied | error 
------------------+------------+-------+---------+-------
 pg_file_settings | enable_atx | off   | t       | 
(1 row)

$ set-guc "${gucs[on6]}" 
Try set guc : enable_large_mem_buffers with value : on
[12:06:27.225] jomikk@fedora:build$ get-guc "${gucs[on6]}"
Get guc (by /home/jomikk/issue/18666/ent/build/install/data/postgresql.conf)
993
enable_large_mem_buffers = on
stmt :
     method      |           name           | value 
-----------------+--------------------------+-------
 current_setting | enable_large_mem_buffers | off
(1 row)

      method      |           name           | value | applied |            error             
------------------+--------------------------+-------+---------+------------------------------
 pg_file_settings | enable_large_mem_buffers | on    | f       | setting could not be applied
(1 row)



```


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/18666/ent;
  export branch=origin/19293-ent-master;
}

env-pg ${repo}
git-pg ${branch}
ins-pg 5432

init-pg
start-pg

psql-c "SELECT sf_write(...);" 2>&1

cd ${home}
```
