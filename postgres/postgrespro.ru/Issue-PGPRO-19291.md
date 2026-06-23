
Поиск будем проводить на ВМ.

```bash
sshpass -p 'packer' ssh packer@10.5.56.57
```

```bash
# Копирование файла pgpro-build.sh с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/pgvm.sh packer@10.5.56.57:~/upload
sshpass -p 'packer' scp ${notes}/bash/func-pg.sh packer@10.5.56.57:~/upload

#sshpass -p 'packer' scp ${notes}/patch/task/16751-v-force_rehash.patch packer@10.5.56.57:~/upload
#sshpass -p 'packer' scp ${notes}/patch/task/16751-v-fix.patch packer@10.5.56.57:~/upload

# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/pgvm.sh; chmod +x ~/upload/func-pg.sh; ls -la ~/upload;"
```


```bash
# Новая сессия:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```

```bash
sudo apt-get install gcc-multilib g++-multilib libc6-dev-i386 -y

    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix=${install} --with-pgport=${port}
```


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 54321
kill-pg 5432

{
  export repo1=~/upd/pg-old;
  export repo2=~/upd/pg-new;
  # export branch1= origin/REL_10_STABLE;
  # export branch1= origin/REL9_6_STABLE;
  # export branch1= origin/1c-9.6;
  # export branch1=origin/std-9.6.8;
  export branch1=origin/ent-9.6.8;
  
  # export branch2=5d301a9959c4916de9be2eb3a6622e6a0c7d95ef;
  # export branch2=origin/19291-ent-master;
  export branch2=origin/19291-ent-18;
}

env-pg ${repo1}
git-pg ${branch1}
ins-old-pg 54321
cd ${home}
```

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 54321
kill-pg 5432

{
  export repo1=~/upd/pg-old;
  export repo2=~/upd/pg-new;
  # export branch1= origin/REL_10_STABLE;
  # export branch1= origin/REL9_6_STABLE;
  # export branch1= origin/1c-9.6;
  # export branch1=origin/std-9.6.8;
  export branch1=origin/ent-9.6.8;
  
  # export branch2=5d301a9959c4916de9be2eb3a6622e6a0c7d95ef;
  # export branch2=origin/19291-ent-master;
  export branch2=origin/19291-ent-18;
}

env-pg ${repo1}
git-pg ${branch1}
ins-old-pg 54321
init-pg
start-pg
sleep 10
# T1
# psql-c "set test.rows = 200;
#         create table test(id int);
#         insert into test select q from generate_series(1, current_setting('test.rows', true)::int) q;
#        "
# T2
psql-f ${notes}/case-by-qa/python/create_table_all.sql
# psql-f ${notes}/case-by-qa/python/create_table_random.sql

export b1=${install}/bin d1=${data} l1=${log} m1=${build}

env-pg ${repo2}
git-pg ${branch2}
ins-pg
init-pg
start-pg
export b2=${install}/bin d2=${data} l2=${log}

{
  # ${b2}/pg_upgrade -B ${b2} -b ${b1} -D ${d2} -d ${d1};
  rm ~/upd/dump-old.sql ~/upd/dump-new.sql
  echo "pg_dump by old --------------------------------"
  ${b1}/pg_dump -h localhost -p 54321 -d postgres -f ~/upd/dump-old.sql
  echo "pg_dump by new --------------------------------"
  ${b2}/pg_dump -h localhost -p 54321 -d postgres -f ~/upd/dump-new.sql
#  echo "pg_dump by old, up dump-old.sql ---------------" 
#  ${b1}/psql --pset=pager=off -d postgres -c "drop table if exists test;" 
#  ${b1}/psql --pset=pager=off -d postgres -f ~/upd/dump-old.sql
#  ${b1}/psql --pset=pager=off -d postgres -c "select count(*) from test;" 
#  echo "pg_dump by old, up dump-new.sql ---------------"   
#  ${b1}/psql --pset=pager=off -d postgres -c "drop table if exists test;" 
#  ${b1}/psql --pset=pager=off -d postgres -f ~/upd/dump-new.sql
#  ${b1}/psql --pset=pager=off -d postgres -c "select count(*) from test;" 
#  echo "pg_dump by new, up dump-old.sql ---------------"   
#  ${b2}/psql --pset=pager=off -d postgres -c "drop table if exists test;" 
#  ${b2}/psql --pset=pager=off -d postgres -f ~/upd/dump-old.sql
#  ${b2}/psql --pset=pager=off -d postgres -c "select count(*) from test;" 
#  echo "pg_dump by new, up dump-new.sql ---------------"   
#  ${b2}/psql --pset=pager=off -d postgres -c "drop table if exists test;" 
#  ${b2}/psql --pset=pager=off -d postgres -f ~/upd/dump-new.sql
#  ${b2}/psql --pset=pager=off -d postgres -c "select count(*) from test;" 
}

cd ${home}
coredumpctl --no-pager --since="2 minutes ago"

```