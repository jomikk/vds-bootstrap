
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```

### Repo

[Внутренний](https://git.postgrespro.ru/pgpro-pkg/oracle_fdw/)
[GitHub](https://github.com/laurenz/oracle_fdw)

### Task


```bash
export TASK=12242 
```


```bash
test "${TASK}" = "12242" && (make -s tree-show BRANCH=ent-master) || (echo; echo 'Err - env is not by task !!! ')
```


```bash
if [ "${TASK}" = "12242" ]; 
then
  make -s reset log configure2 do-install-world \
    BRANCH=origin/ent-17 \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
else 
  echo; echo 'Err - env is not by task !!! '
fi
```



```bash
HOME_MK=$(pwd)

cd $(make -s tree-ls-repo)/contrib && \
rm -rf oracle_fdw && \
git clone git@git.postgrespro.ru:pgpro-pkg/oracle_fdw.git oracle_fdw && \
cd oracle_fdw && \
git checkout master && \
cd ${HOME_MK}


#make -s do-all EXT=contrib/oracle_fdw

#if [ "${TASK}" = "12242" ]; 
#then
#  make -s do-install EXT=contrib/pageinspect
#  make -s do-install EXT=contrib/oracle_fdw
#else 
#  echo; echo 'Err - env is not by task !!! '
#fi
```

```bash
dolphin --new-window $(make -s tree-ls-repo)/contrib/oracle_fdw &
```

```bash
make -s -C $(make -s tree-ls-repo)/contrib/oracle_fdw
```


```bash
test -d $(make -s tree-ls-build)/contrib/oracle_fdw && rm -rf $(make -s tree-ls-build)/contrib/oracle_fdw
mkdir -p $(make -s tree-ls-build)/contrib/oracle_fdw
cp -rp $(make -s tree-ls-repo)/contrib/oracle_fdw/oracle_fdw/* $(make -s tree-ls-build)/contrib/oracle_fdw/

```


```bash
export PATH=/usr/lib/oracle/19.29/client64/bin:$PATH
export ORACLE_HOME=/usr/lib/oracle/19.29/client64
export TNS_ADMIN=$ORACLE_HOME/lib/network/admin

```

```bash
# /home/jomikk/nodes/1/install/bin/pg_config
make -s -C $(make -s tree-ls-build)/contrib/oracle_fdw

```



```bash
make -s do-install EXT=contrib/oracle_fdw
```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF


if [ "${TASK}" = "12242" ]; 
then
  make -se initdb start psql-f stop
else 
  echo; echo 'Err - env is not by task !!! '
fi
```



```bash
# Start
echo $ORACLE_HOME
test "${TASK}" = "12242" && make -se start || echo 'Err - env is not by task !!! '
```




```bash
# SQL

cat > .pgsql << EOF
select version(); 
select * from pg_config;
select * from oratab;
EOF

test "${TASK}" = "12242" && make -se psql-f || echo 'Err - env is not by task !!! '
```





```bash
# Stop
test "${TASK}" = "12242" && make -se stop || echo 'Err - env is not by task !!! '
```



/home/jomikk/nodes/1/build/contrib/oracle_fdw/README.md





























