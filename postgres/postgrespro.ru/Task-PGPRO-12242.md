

```bash
export TASK=12242 
```


```bash
test "${TASK}" = "12242" && (make -s tree-show BRANCH=ent-master) || (echo; echo 'Err - env is not by task !!! ')
```


```bash
if [ "${TASK}" = "12242" ]; 
then
  make -s reset log configure2 do-install \
    BRANCH=ent-master \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
else 
  echo; echo 'Err - env is not by task !!! '
fi
```


```bash
HOME_MK=$(pwd)

cd $(make -s tree-ls-a)/contrib && rm -rf oracle_fdw

git clone git@git.postgrespro.ru:pgpro-pkg/oracle_fdw.git oracle_fdw && cd oracle_fdw && git checkout ORACLE_FDW_2_7_0 && cd ${HOME_MK}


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
dolphin --new-window $(make -s tree-ls-a)/contrib/oracle_fdw &
```


```bash
make -s do-install EXT=contrib/oracle_fdw
```