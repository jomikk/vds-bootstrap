

```bash
source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/19468/ent;
  export branch=origin/ent-master;
}
env-pg ${repo}
stop-pg
git-pg ${branch}
cd ${repo}
git-info 445
cd ${home}
```


```bash
source ${notes}/bash/func-pg.sh
# killall postgres
# kill-pg 5432

{
  export repo=~/issue/19468/ent;
  export branch=origin/ent-master;
  # export branch=origin/ent-14;  # err -n 816 ... ERROR:  syntax error at or near "autonomous" LINE 3: begin autonomous 
  # export branch=97f606d326c4a5c9f95457e50a3aab6e5e74e0ea;
  export script=${notes}/bash/19468-v4-test2_pkey.sh;
}

env-pg ${repo}; stop-pg;
git-pg ${branch}
ins-pg 5432

init-pg
start-pg

{
  chmod +x ${script}
  ${script}
}

cd ${home}
coredumpctl --no-pager --since="2 minutes ago"
```



```bash
# sudo -u postgres - переключиться на пользователя postgres
# Проверить, можно ли установить брекпоинт на бинарный файл с отладочными символами.
gdb -batch \
    -ex "file /home/jomikk/issue/19468/ent/build/contrib/amcheck/amcheck.so" \
    -ex "directory /home/jomikk/issue/19468/ent/contrib/amcheck" \
    -ex "break verify_nbtree.c:2809" \
    -ex "quit"
    
gdb -batch \
    -ex "file /home/jomikk/issue/19468/ent/build/install/lib/postgresql/amcheck.so" \
    -ex "directory /home/jomikk/issue/19468/ent/contrib/amcheck" \
    -ex "break verify_nbtree.c:2809" \
    -ex "quit"
```

```bash
gdb ${repo} amcheck_core.dump

```





