

```bash
cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
#  git checkout 3ae78470c4129fee17677dbf053b42b1e10fa2f2
  git checkout origin/16579-ent-18
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
)

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
    --enable-debug \
    --enable-tap-tests \
    --quiet \
    --prefix=$(pwd)/build

make cpluspluscheck 2> ~/cpluspluscheck.stderr.txt

cd -
```


```bash
diff <(cat ~/cpluspluscheck.stderr.txt) <(~/cpluspluscheck.stderr-2.txt)
```



```bash
cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
#  git checkout 3ae78470c4129fee17677dbf053b42b1e10fa2f2
  git checkout origin/16579-ent-18
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
)

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
  --enable-debug  --enable-tap-tests --enable-nls --enable-cassert --with-perl \
  --with-python --with-tcl --with-gssapi --with-openssl \
  --with-ldap --with-icu --enable-depend \
  --quiet \
  --prefix=$(pwd)/build

export COPT="-Wall -Werror"
make -sj$(nproc) world-bin 

cd -
```


### Valgrind

```bash
cd ~/pgpro

export PG_TEST_EXTRA=big_values

cat > ~/.branch << EOF
origin/16579-ent-15
origin/16579-ent-16
origin/16579-ent-17
origin/16579-ent-18 
origin/16579-ent-master
EOF

date | tee ~/valgrind.log

for branch in $(cat ~/.branch); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
 
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
    --enable-debug \
    --enable-tap-tests \
    --quiet \
    --prefix=$(pwd)/build
  
#  make -sj$(nproc) world-bin 
  make -sj$(nproc) world-bin 
#  make -sj$(nproc) check USE_VALGRIND=1

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind

  {
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  } | tee -a ~/valgrind.log

done
```


```bash
pgpro-git; go-git; 
grep VALGRINDERROR ci_base/postmaster.log
```







### Anton

```bash
sudo dnf install -y lld
 sudo dnf install v8-devel -y
```

```bash
cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
#  git checkout 3ae78470c4129fee17677dbf053b42b1e10fa2f2
  git checkout origin/16579-ent-18
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
)

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
  --enable-debug  --enable-tap-tests --enable-nls --enable-cassert --with-perl \
  --with-python --with-tcl --with-gssapi --with-openssl \
  --with-ldap --with-icu --enable-depend \
  --quiet \
  --prefix=$(pwd)/build

export COPT="-Wall -Werror"
make -sj$(nproc) install-world-bin 

cd -
```


```bash
# 2) Поставить depot_tools и добавить их в PATH:
export DEPOT=chromium.googlesource.com/chromium/tools/depot_tools

cd ~/repo && git clone https://${DEPOT}.git ${DEPOT}
#export PATH=$HOME/${DEPOT}:$PATH
cd --

```

```bash
# 3) забрать, собрать и утановить подходящую v8:

export DEPOT=chromium.googlesource.com/chromium/tools/depot_tools
export PATH=~/repo/${DEPOT}:$PATH

mkdir -p ~/pgpro-ext
cd ~/pgpro-ext

fetch v8
cd v8
#git checkout 14.5.99 # 10.9.194
gclient sync 

# WARNING: 'v8/third_party/google_benchmark_chrome' is no longer part of this client.
# It is recommended that you manually remove it or use 'gclient sync -D' next time.
#

export CC=/usr/bin/gcc-15
export CXX=/usr/bin/g++ 

rm -rf out.gn
gn gen out.gn/x64.release --args='
is_debug=false
target_cpu="x64"
v8_monolithic=true
is_component_build=false
v8_enable_pointer_compression=false
v8_enable_sandbox=false
v8_use_external_startup_data=false
use_custom_libcxx=false
use_lld=false
treat_warnings_as_errors=false
'
python3 ~/repo/${DEPOT}/ninja.py -C out.gn/x64.release

sudo rm -rf /opt/v8
sudo mkdir -p /opt/v8/{include,lib}
sudo cp -r include/* /opt/v8/include/
sudo cp out.gn/x64.release/obj/libv8_monolith.a /opt/v8/lib/ 

cd -
```

```bash
cd ~/repo && (
  export PLV8=git.postgrespro.ru/pgpro-pkg/plv8
  git clone git@git.postgrespro.ru:pgpro-pkg/plv8.git ${PLV8}
  
  cd ${PLV8} && pwd && make
  cd plv8
  git checkout v3.2.4
    
  git apply ../debian/patches/pgproee.patch
  git apply ../debian/patches/pgpro_makefile.patch
  git apply ../debian/patches/plv8_upgrade.patch  #дополнительный патч, так как v8 собрана единой библиотекой (v8_monolithic=true)
)

```


```bash
#4) Забрать plv8, наложить наши патчи, собрать и установить:
export PATH=/home/jomikk/pgpro-ext/v8/out.gn/x64.release/:$PATH
export V8_HOME=/opt/v8

cd ~/pgpro 
make -s -C contrib/plv8 install PG_CONFIG=/home/jomikk/pgpro/build/bin/pg_config


#make installcheck 
```

### IDE

```bash
cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
#  git checkout 3ae78470c4129fee17677dbf053b42b1e10fa2f2
  git checkout origin/16579-ent-18
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
)

mkdir -p build && cd build

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
  --enable-debug  --enable-tap-tests --enable-nls --enable-cassert --with-perl \
  --with-python --with-tcl --with-gssapi --with-openssl \
  --with-ldap --with-icu --enable-depend \
  --quiet \
  --prefix=$(pwd)/install

export COPT="-Wall -Werror"
make -sj$(nproc) install-world-bin 

cd -
```

```text
Build by CLion.

1. File > Open and selected folder [build] into postgres
2. Then open window and need do action - Clean project (created background task - updating includes)
3. Tools > Makefile > Change Project root and selected folder [postgres] up one level. Yes done - navigate to code
4. Build > Build Project and wait compile project
5. Build > Build Install and wait install to folder set by configuration step, which definition by option --prefix.

```










