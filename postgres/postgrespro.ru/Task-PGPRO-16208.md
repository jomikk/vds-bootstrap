



```bash
# PGPRO-16208-ent-master
# PGPRO-16208-ent-17

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s reset configure-repeat do-install-world config2 initdb-repeat start psql-f stop \
  BRANCH=origin/15782-1c-master \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-pgpro-tune' \
      INITDB_PARAMS="--tune=1c"c
```





