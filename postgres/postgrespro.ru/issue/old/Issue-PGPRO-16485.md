

```bash
git cherry -v origin/13962-ent-master origin/PGPRO-16751-ent-master | grep 16751
# + b37b3272ee024860aef64820bca6cc72fefe25c2 [PGPRO-16751] Recalculate lHashIndex after rehash in SearchCatCacheList.
# можно утверждать, нет предполагаемого решения из PGPRO-16751 лечения в ветке origin/13962-ent-master,
# потому PGPRO-16751 может быть таблеткой от плохого самочувствия теста.
```

```bash
git format-patch origin/13962-ent-master origin/PGPRO-16751-ent-master
```


Поиск будем проводить на ВМ.

```bash
sshpass -p 'packer' ssh packer@10.5.56.57
```

```bash
# Копирование файла pgpro-build.sh с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/pgvm.sh packer@10.5.56.57:~/upload
sshpass -p 'packer' scp ${notes}/bash/func-pg.sh packer@10.5.56.57:~/upload

sshpass -p 'packer' scp ${notes}/patch/task/16751-v-force_rehash.patch packer@10.5.56.57:~/upload
sshpass -p 'packer' scp ${notes}/patch/task/16751-v-fix.patch packer@10.5.56.57:~/upload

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

https://git.postgresql.org/gitweb/?p=postgresql.git;a=commitdiff;h=cd87b6f8a5084c070c3e56b07794be8fea33647d
https://git.postgresql.org/gitweb/?p=postgresql.git;a=commitdiff;h=ab355e3a88de745607f6dd4c21f0119b5c68f2ad



--
regards
Yura Sokolov aka funny-falcon


```bash
cd ~/pgpro/
export patch=${notes}/patch/task/16751-v-force_rehash.patch
export branch=origin/13962-ent-master;
source ${notes}/bash/func-pg.sh
env-pg .
git-pg ${branch} ${patch} 0
```


```bash
# Переходим на ветку с которой будем делать патч
git checkout -f origin/PGPRO-16751-ent-master

# Забираем патч от последнего коммита, если надо от двух последних -2
git format-patch -1 --stdout > ${notes}/patch/task/16751-v-fix.patch
```


```bash
# старый подход. 
# ---------------------------------------------------------
{
  export hub='e';
  export repo=~/issue/16485/ent-master;
  export branch=origin/ent-master;
  export patch=${notes}/patch/task/16750-v-check.patch

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export hba=${data}/pg_hba.conf;
  
  export port=5432;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${repo} && (
  echo "repo : $(pwd)"
  # Killing 
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    echo "Socket : $(ss -xlp | grep ${pid})"
    kill -9 ${pid} && echo "Kill -9 ${pid}"
  )
  # Clone
  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  # Git
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."  
  echo "--relative-to : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C src/test/modules/injection_points 
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
)

cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/pg_ctl stop -D ${data}  
)

cd ${home}
ss -xlp | grep .s.PGSQL.
```


git cherry -v origin/13962-ent-master origin/PGPRO-16751-ent-master | grep 16751

> git cherry -v origin/18335-std-18 origin/REL_18_STABLE | grep OldestMemberMXactId
> ничего не показывает значит + подливать из ваниллы его не надо, ищем коммит:
> $ git log origin/18335-std-18 --oneline --grep="OldestMemberMXactId"
> 0a50ef09438 Fix OldestMemberMXactId and OldestVisibleMXactId array usage
> $ git log origin/std-18 --oneline --grep="OldestMemberMXactId"
> 0a50ef09438 Fix OldestMemberMXactId and OldestVisibleMXactId array usage
> коммит ванилы есть https://github.com/postgres/postgres/commit/0a50ef0943824d9eca83a5dd454cb18349069814 из
> https://jira.postgrespro.ru/browse/PGPRO-17346

Будем искать падение prepared_xacts на ent-18

```bash
# Копирование файла pgpro-build.sh с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/pgvm.sh packer@10.5.56.57:~/upload
sshpass -p 'packer' scp ${notes}/bash/func-pg.sh packer@10.5.56.57:~/upload

# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/pgvm.sh; chmod +x ~/upload/func-pg.sh; ls -la ~/upload;"
```


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/16485/std;
  export branch=origin/18335-std-18;
}

env-pg ${repo}
git-pg ${branch}
ins-pg 5432

init-pg
start-pg

# T1
# psql-f ${notes}/sql-by-tasks/19108-c.sql


cd ${home}

sed -n '/not ok/p' 027_stream_regress_primary_std.log

```



