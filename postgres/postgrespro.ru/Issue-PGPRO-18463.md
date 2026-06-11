
```bash
source ${notes}/bash/func-pg.sh

killall postgres

{
  # User options by issue : 18463
  export repo=~/task/18463/ent;
  export branch=origin/18463-ent-master;
}

env-pg ${repo}
git-pg ${branch}
ins-pg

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
#  make -s -C src/test installcheck
#)  
  
#cd ${install} && (
#  # Запуск ПГ под Valgrind
#  export SRC=${repo}
#  export BIN=${install}/bin
#  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
#)
#  
#cd ${build} && (
#  echo "build : $(pwd)"
#  make -C src/test/regress installcheck
#  # make -s -C src/pl/plpython installcheck
#)
  
cd ${home}
ps aux | grep [p]ostgres:

# grep VALGRINDERROR $l2
coredumpctl --no-pager --since="2 minutes ago"
```



