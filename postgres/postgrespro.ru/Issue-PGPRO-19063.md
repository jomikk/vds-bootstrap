

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  # export branch=origin/19063-ent-master;
  export branch=origin/ent-master;
  
  export commit=$(git -C ${repo} rev-parse ${branch}~0);
}

env-pg ${repo}
git-pg ${branch} -cr
install-valgrind
install-contrib 'postgres_fdw'
init-pg
start-pg
restart-valgrind

psql-c "select * from pg_config;"

#cd ${build} && (
#  echo "build : $(pwd)"
#
#  make installcheck -sj$(nproc) -C contrib/postgres_fdw
#
#  # echo "installcheck : src/test/regress ... "
#  # make -sj$(nproc) -C src/test/regress installcheck
#  #
#  # echo "installcheck : src/test/recovery ... "
#  # make -sj$(nproc) -C src/test/recovery installcheck
#  
#  # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
#  # echo "installcheck : src/test/* ... "
#  # make -sj$(nproc) -C src/test/ installcheck
#  
#  # Получаем выполнение тестов в один поток
#  # echo "installcheck : src/test/* ... "
#  # make -s -C src/test/ installcheck
#)
tokens=(
    'VALGRINDERROR'
);
  
log-pg2
tail ${log}

#restart-valgrind
cd ${build} && (
  echo "build : $(pwd)"
  make installcheck -sj$(nproc) -C contrib/postgres_fdw
)

log-pg2
tail ${log}

cd ${repo}
```


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export commit_branch=origin/ent-master;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  export result=~/result.log
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
git -C ${repo} rev-list ${commit_branch} > ${commits}

: > ${result}
for n in {1..10000}; do
  commit_hash=$(sed -n "${n}p" ${commits})
  git-pg ${commit_hash} -cr
  install-valgrind
  init-pg
  start-pg
  restart-valgrind
  psql-c "select * from pg_config;"
  {
    echo "[INFO] ======================================================================="
    stop-pg;  
    echo "item : ${n}"  
    [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] && (
      echo "This is good commit : "
      git-log 1
      # break
    ) || (
           echo "This is bad commit : "
           git-log 1
    );
  } >> ${result}
done

cd ${home}
```



```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export commit_branch=origin/ent-master;
  # export branch=origin/19063-ent-master;
}
env-pg ${repo}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
git -C ${repo} rev-list ${commit_branch} > ${commits}

git-bisect ${commits} 1184 
# Потом руками
```

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export commit_branch=origin/ent-master;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export test=$(mktemp)
chmod +x ${test}

cat > ${test}<<BISECT
source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/19063/ent;
  export branch=origin/ent-master;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
}
env-pg ${repo} ${valgrind}
git-log
install-valgrind
init-pg
start-pg
restart-valgrind
psql-c "select * from pg_config;"
stop-pg
echo "============================================================="
if [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] then
  echo "good"
  true   # good
else
  echo "bad"
  false  # bad
fi
BISECT

cd ${repo} && (
  git bisect start
  git bisect bad HEAD
  git bisect good '58f9c4ee72de44ab8ff8cae6230c75b4f6cbc069'
  git bisect run ${test}
)
```

bb049a79d3447e97c0d4fa220600c423c4474bf9
--> commit date: 2025-08-02 21:59:46 -0400, author date: 2025-08-02 18:26:19 -0400
--> Tom Lane: Improve our support for Valgrind's leak tracking.

12efa48978c6dba5eca1b95758127181783fb217
--> commit date: 2025-08-03 10:49:03 +0900, author date: 2025-08-03 10:49:03 +0900
--> Fujii Masao: Fix assertion failure in pgbench when handling multiple pipeline sync messages.


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  
  export commit_branch=origin/ent-master;
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
{
  echo '9e9190154ef204a4e814dcc99f763398f7094667';
  echo 'bb049a79d3447e97c0d4fa220600c423c4474bf9';
  echo '12efa48978c6dba5eca1b95758127181783fb217';
  echo '6a46089e458f2d700dd3b8c3f6fc782de933529a';
  echo '2106fe25a1c025a75effb7fefcbd47c68d4b9914';
  echo '37e774458542f2fc34ce3610c5fe39cf7b1d4818';  
} > ${commits}

git-bisect ${commits} 1 
git-bisect ${commits} 2 
git-bisect ${commits} 3 
git-bisect ${commits} 4 
# Потом руками

cd ${home}
```



```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  
  export commit_branch=origin/ent-master;
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
{
  echo '99b2aa8d3ce142c4d79250d22ceae04189d68b64';
  echo '33a85b65fc22ed7b28e522f6ce6f468c3be6c463';
  echo 'cd6e823eab9623bf9b0308e9f88e6571e47b1376';
  echo '521fd69f3674e929228bf5959574ff2db5fcd1cf';
  echo 'c2beb9230fe6bd1f4ae099e73ecda18412aef74c';
  echo '64b0e195afaa83470c5bca741e25be760d7662b6';
  echo 'ce8a4749f6fc3a457e2b3ed33ac5b78643315195';
  echo '565d9b0e624829f3f457ea7c44bc5cd449838386';
} > ${commits}

for i in {1..8}; do git-bisect ${commits} ${i}; done

cd ${home}
```





Найти детей коммита
$ git -C ${repo} rev-list --all --parents | grep ' bb049a79'
9e9190154ef204a4e814dcc99f763398f7094667 bb049a79d3447e97c0d4fa220600c423c4474bf9



git -C ${repo} rev-list ${commit_branch} | grep 'bb049a79d3447e97c0d4fa220600c423c4474bf9'


git bisect start
git bisect bad HEAD
git bisect good a65c7af07b8287b3e7fb7728fc5d5fc7b5d40525
git bisect run ./test_script.sh










