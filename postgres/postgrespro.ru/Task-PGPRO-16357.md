








#### Main test

```bash
BRANCHES=~/.16357

cat > ${BRANCHES} << EOF
origin/16357-ent-18
EOF

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

for branch in $(cat ${BRANCHES}); do
  
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  make -s tree-delete reset configure2 do-install-world initdb start psql-f \
    BRANCH=${branch} \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
      
  make -s do-check do-installcheck
  make -s stop
  
done;
```
> Ok, дождаться успешного влива и теста на 15782-1c-master





