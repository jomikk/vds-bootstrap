
## Info

Testing approach - everything on VM. Write the script versions here.


## VM

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'packer' ssh packer@10.5.56.57
```


```bash
# Копирование файла с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/issue-19063.sh packer@10.5.56.57:~/upload
```
```bash
# Копирование файла с хоста на ВМ
sshpass -p 'packer' scp ${notes}/patch/task/test_setup.patch packer@10.5.56.57:~/upload
```

```bash
# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/issue-19063.sh; ls -la ~/upload;"
```


```bash
# Копирование файла с ВМ на хост
sshpass -p 'packer' scp packer@10.5.56.57:/tmp/ent/build/install/data/postgresql.log ~
```
```bash
# Копирование файла с ВМ на хост
sshpass -p 'packer' scp packer@10.5.56.57:/home/packer/ent-old/build/src/test/regress/regression.diffs ~
```


```bash
# Создать новую сессию:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Создать новое окно (консоль) 
# Внутри tmux: Ctrl+b c
# Из командной строки:
tmux new-window -t jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>

# Отключиться  от сессии ( [ctrl] + [b],[d] ):
tmux detach
```

## Utility

```bash
watch -n 1 "ps aux | grep [p]ostgres:"
```

```bash
# Дата и время запуска по pid
date -d @$(stat -c %Y /proc/74766/cmdline) +%Y-%m-%d\T%T.%6N
```

```bash
grep VALGRINDERROR 
```

## Tests

```bash
{
  # Issue : 19063
  export repo=~/task/19063/ent;
  export branch=origin/19063-ent-master; # f701550fa6a444d83fb8c0b7313391f68b9d3bee # origin/19063-ent-master;
  export patch=~/upload/empty.patch
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
  mkdir -p ${repo};
}

set-git() {
  # $1 - Create a branch by cloning over SSH with the location set to .
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"

  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f $1
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
}

kill-pg() {
  pid=$(ss -xlp | grep .s.PGSQL.$1 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

cd ${repo} && (
  kill-pg 5432
  set-git ${branch}
  mkdir -p ${build}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."  
  echo "realpath --relative-to=\$(pwd) \${repo} : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} \
    --quiet
 
  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C contrib/postgres_fdw
  make -sj$(nproc) install -C src/test/modules/injection_points 
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
 
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid(), version();
                  select * from pg_extension;"
)
  
#cd ${build} && (
#  echo "build : $(pwd)"
#  make -s -C src/test/cfs installcheck
#)  
  
cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
)
#  
cd ${build} && (
  echo "build : $(pwd)"
  make -C src/test/regress installcheck 
  
   make -sj$(nproc) install -C contrib/postgres_fdw installcheck
 
)
  
cd ${build}/src/test/regress && (
  while true; do
  ./pg_regress \
    --inputdir=${repo}/src/test/regress \
    --dlpath=${build}/src/test/regress \
    --bindir=${install}/bin \
    --max-concurrent-tests=20 \
    test_setup create_view create_index | tee /dev/tty | grep -q "not ok 3" && exit 0;
  done 
)

cd ${home}

```






