
Старая задача:
> https://jira.postgrespro.ru/browse/PGPRO-16263
> https://jira.postgrespro.ru/browse/PGPRO-16416

Ошибка обновления 32х битных редакций STD до ENT:
> https://jira.postgrespro.ru/browse/PGPRO-17131

**Достаточно флага `-m32` и 32-битных библиотек.** Отдельная 32-битная система не нужна.

## Что нужно

```bash
# Установить 32-битные библиотеки (Ubuntu/Debian)
sudo apt install gcc-multilib libc6-dev-i386

# Fedora/RHEL
sudo dnf install glibc-devel.i686 libgcc.i686

# Сборка
CFLAGS="-m32" LDFLAGS="-m32" ./configure
make
```

## Что проверяет `-m32`

- Генерирует 32-битные инструкции (x86)
- 32-битные указатели (4 байта, не 8)
- 32-битный ABI (передача аргументов, выравнивание)

## Отличия от реальной 32-битной системы

| Аспект | `-m32` | Реальная 32-bit |
|--------|--------|-----------------|
| Размер указателя | 4 байта ✅ | 4 байта |
| Инструкции | 32-bit ✅ | 32-bit |
| Размер `long` | 4 байта ✅ | 4 байта |
| Атомарные операции | 64-bit ядро ⚠️ | 32-bit ядро |
| `mmap` адреса | 64-bit ядро ⚠️ | 32-bit ядро |
| Производительность | Быстрее | Медленнее |

## Когда нужна реальная ВМ

- Тестирование `mmap` с ограниченным адресным пространством
- Проверка атомарных 64-битных операций на 32-bit ядре
- Тестирование `MAX_ARGS` и лимитов стека
- Воспроизведение багов, зависящих от ядра

**Кратко:** `-m32` достаточно для 99% задач. Реальная 32-bit ВМ нужна только для отладки редких багов ядра/памяти.


```text
$ gcc --target-help
The following options are target specific:
  --param=x86-stlf-window-ninsns= Instructions number above which STFL stall penalty can be compensated.
  --param=x86-stv-max-visits=<1,1000000> The maximum number of use and def visits when discovering a STV chain before the discovery is aborted.
  -m128bit-long-double        sizeof(long double) is 16.
  -m16                        Generate 16bit i386 code.
  -m32                        Generate 32bit i386 code.
  -m3dnow                     Support 3DNow! built-in functions.

Проверьте поддержку -m32 вашим gcc-15:
bash
/usr/bin/gcc-15 -m32 --print-multi-lib

Убедитесь, что у вас установлены 32-битные библиотеки:
bash
# Для Ubuntu/Debian:
sudo apt-get install gcc-multilib libc6-dev-i386

# Для Fedora/RHEL:
sudo dnf install glibc-devel.i686 libgcc.i686 -y

Проверьте что файл X собран под 32х битную систему
$ file example.o
example.o: ELF 32-bit LSB relocatable, Intel 80386, version 1 (SYSV), not stripped

$ readelf -h example.o | grep "Class\|Machine"
  Class:                             ELF32
  Machine:                           Intel 80386

Проверить архитектуру ядра
bash
# Проверка режима ядра (до запуска linux32)
uname -m

# После запуска linux32
linux32 uname -m

Результаты:
- x86_64        - 64-битный режим
- i686, i386    - 32-битный режим  
```

```bash
# Valgrind под 32-битный бинарник на 64-битной системе
linux32 valgrind ./myapp

# Или через переменную
VALGRIND_ARCH=32 valgrind ./myapp

# Если valgrind 32-битный установлен отдельно
/usr/bin/valgrind32 ./myapp
```

## Что нужно

```bash
# Установить 32-битную поддержку valgrind
sudo apt install valgrind:i386        # Debian/Ubuntu
sudo dnf install valgrind.i686        # Fedora

# Или собрать самому 32-битный valgrind
CFLAGS="-m32" CXXFLAGS="-m32" ./configure --prefix=/opt/valgrind32
make && make install
```

## Проверить

```bash
# Какой valgrind используется
file $(which valgrind)
valgrind --version

# Запустить 32-битный бинарник
linux32 valgrind --leak-check=full ./my32bit_app
```

## Для pg_valgrind скрипта

```bash
#!/bin/bash
# .ci/pg_valgrind
if [ "$USE_32BIT" = "1" ]; then
    exec linux32 valgrind --leak-check=full "$@"
else
    exec valgrind --leak-check=full "$@"
fi
```

## Совместимость

| Система | Поддержка |
|---------|-----------|
| 64-bit Linux + 32-bit libs | ✅ `linux32 valgrind` |
| 64-bit Linux без 32-bit libs | ❌ Нужен multilib |
| 32-bit Linux | ✅ `valgrind` без `linux32` |

**Кратко:** `linux32 valgrind ./app` — запустить valgrind в 32-битном режиме. Нужен 32-битный valgrind (`apt install valgrind:i386`).


```markdown
IMO, чтобы было понятнее, для начала следует изложить суть обновленной архитектуры, 
которую мы с Максим Мельников обсудили 07.05.2025. Заключается она в следующем:

Ванила прямо говорит, что все коллбэки AIO выполняются в критических секциях. 
[См.](https://github.com/postgres/postgres/blob/422e54e3092afd09997d27cc7c99598f91075b0d/src/backend/storage/aio/aio_callback.c#L71)
Следовательно, любая попытка вынести код коллбэка из критической секции будет противоречить текущей архитектуре AIO. 

Поэтому, в коллбэке AIO делаем только следующее: 
 Определяем, что конвертация для данной страницы нужна и ставим бит, который на это указывает. 
 Этот бит имеет смысл "запрос конвертации".
 
Реальную конвертацию будет выполнять backend, которому требуется прочитать эту страницу, вне механизма AIO.
Такой backend можно назвать его "первым читателем". 

Если страницу требуется прочитать сразу нескольким бэкендам, 
то кто-то один из-них успеет первым захватить роль конвертора этой страницы и взять на нее exclusive lock, 
а остальные будут ждать (спать) на условной переменной до тех пор, пока он не завершит конвертацию. 
Для реализации этого механизма добавляем второй бит, имеющий значение - "идет конвертация" и 
работа с которым, аналогична работе с битом - BM_IO_IN_PROGRESS. 
    
После успешного завершения конвертации страницы, бэкенд, которые ее сделал, будит всех остальных читателей, 
и они читают уже сконвертированную страницу обычным образом, под shared lock.
```




```bash
# 
# ---------------------------------------------------------
{
  export hub='e';
  export repo=~/task/16750/ent;
  export branch=origin/16750-ent-18;
  
#  export contrib=pgpro_stats;
#  export contrib_hub='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'
#  export contrib_branch=origin/PGPRO-18625;
  
  mkdir -p ${repo};
}

{
  # Редко изменяемые значения.
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export hba=${data}/pg_hba.conf;
  
  export port=5432;
  
  case ${hub} in
    v) export hub1='git@github.com:postgres/postgres.git'
       export hub2='https://github.com/postgres/postgres.git'
       ;;
    e) export hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
       export hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
       ;;
  esac;
  home=$(pwd);
}

cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}"
  )
  
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
    
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  
#  cd contrib && (
#    rm -rf ${contrib}
#    git clone ${contrib_hub} ${contrib}
#    git -C ${contrib} checkout -f ${contrib_branch}
#    git -C ${contrib} --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
#  )
#  cd ..
  
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."
  # ----------------------------------------------------------------------------------------------------------------
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  # -Wno-discarded-qualifiers
  # gcc-13 : CC="/usr/local/bin/gcc" \
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers" \
  CPPFLAGS="-DUSE_VALGRIND" \
    ${repo}/configure \
      --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
      --prefix=${install} --with-pgport=${port} \
      --quiet
  # ----------------------------------------------------------------------------------------------------------------
  # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)
  # sudo dnf install glibc-devel.i686 libgcc.i686 libatomic.i686 libstdc++-devel.i686 -y   
  # CFLAGS="-m32 -std=gnu17 -ggdb -O0 -Wall" \
  # CPPFLAGS="-DUSE_VALGRIND" \
  # LDFLAGS="-m32" \
  #   ${repo}/configure \
  #     --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
  #     --without-readline --without-zlib --without-icu \
  #     --prefix=${install} --with-pgport=${port} \
  #     --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  # make -sj$(nproc) -C contrib/${contrib} install

  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"
  file ./bin/initdb
  
  ./bin/initdb -D ${data} -k
      
  echo 'postgresql.conf ...'
#  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
#  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
#  # Проверка сделанных настроек - postgresql.conf    
#  sed -n '/^log_min_messages/{=;p}' ${conf}
#  sed -n '/^log_min_error_statement/{=;p}' ${conf}

  echo 'pg_hba.conf ...'
  sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/ a\host  all  all  0.0.0.0\/0   md5" ${hba}
  # Проверка сделанных настроек - pg_hba.conf
  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
  
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "installcheck : src/test/ ... "
  make -s -C src/test/xid-64 installcheck
  make -s -C src/test/ installcheck
  
  # echo "installcheck : src/test/regress ... "
  # make -sj$(nproc) -C src/test/regress installcheck
  # 
  # echo "installcheck : src/test/recovery ... "
  # make -sj$(nproc) -C src/test/recovery installcheck
)

cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
     
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
)

cd ${build} && (
  # Тесты под Valgrind
  echo "build : $(pwd)"
  echo "installcheck : src/test/ ... "
  make -s -C src/test/xid-64 installcheck
  make -s -C src/test/ installcheck
    
  # echo "installcheck : src/test/regress ... "
  # make -sj$(nproc) -C src/test/regress installcheck
  # 
  # echo "installcheck : src/test/recovery ... "
  # make -sj$(nproc) -C src/test/recovery installcheck

  grep VALGRINDERROR ${data}/postgresql.log
)
  
cd ${install} && (
  echo "install : $(pwd)"
  ./bin/pg_ctl stop -D ${data}  
)

cd ${home}
```


```bash
for ed in 'ent' 'std' ; do
  echo; echo "Edition : ${ed}"
{
  export repo=~/task/16750/${ed};
  case $ed in
    std) export branch=origin/std-18 ;;
    ent) export branch=origin/16750-ent-18 ;;
      *) echo 'Ed. error : ${ed}' && exit 1 ;;
  esac;
  mkdir -p ${repo};  
  export port=5432;
  export install=${repo}/../sandbox/${ed};
  export data=${install}/data;
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  export hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  home=$(pwd);
}

cd ${repo} && (
  echo "repo : $(pwd)"
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}"
  )
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 3 --date=iso --pretty=format:"${tpl_msg}"
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
    ./configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix=${install} --with-pgport=${port} \
      --quiet
  echo "install ..."
  rm -rf ${install}
  make -sj$(nproc) install-world-bin
)

cd ${install} && (
  ./bin/initdb -D ${data} -k
  ./bin/pg_ctl start -D ${data} -l ${log}
#  ./bin/psql --pset=pager=off \
#              -d "postgres" \
#              -c "select pg_backend_pid(), version();"
  

  test ${ed} == 'std' && (          
    ./bin/psql --pset=pager=off \
                -d postgres \
                -f ${notes}/sql-by-tasks/16263-c-std-data.sql
        
    fp="$(./bin/psql --pset=pager=off \
              -d postgres \
              -c 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');' | sed -n '/base\/5\//s/^[[:space:]]*//p')" 

    ./bin/pg_ctl stop -D ${data}     

    echo "fp : ${data}/${fp}"          
#    test -f ${data}//${fp} && (
#      dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
#    ) || echo 'the file is NOT corrupted' 
  )
    
  test ${ed} == 'ent' && ./bin/pg_ctl stop -D ${data}     

)
done  
```


```bash
## Подставить pg_relation_filepath из пред. output
#export fp= ~/task/16750/sandbox/std/data/base/5/16411
#
#test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') \
#              || echo 'the file is NOT corrupted'

```

```bash
pfx=~/task/16750/sandbox/ent && cd ${pfx} && (

  ./bin/pg_upgrade -D ./data -d ./../std/data -B ./bin -b ./../std/bin

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_messages/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_error_statement/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_duration_statement/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_duration_sample/{=;p}' "${pfx}/data/postgresql.conf"  
   
  sed -i "s/^#\?fsync = .*$/fsync = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?s = .*$/synchronous_commit = on/" "${pfx}/data/postgresql.conf" && \
  
  sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf" && \
  
  sed -i "s/^#\?page_repair = .*$/page_repair = on/" "${pfx}/data/postgresql.conf"
  
  sed -n '/^fsync/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^synchronous_commit/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^page_repair/{=;p}' "${pfx}/data/postgresql.conf"

  
)
cd -
```


```bash
pfx=~/task/16750/sandbox/ent && cd ${pfx} && (

  ./bin/pg_ctl start -D ./data -l ./data/postgresql.log

cat > .pgsql << EOF
select version();

SELECT pg_relation_filepath('idx_readings_2025_11_brin');

SET enable_seqscan = off;

SELECT *
  FROM sensor_readings_2025_11
 WHERE recorded_at = '2025-11-18'
   AND device_id = 1;

UPDATE public.sensor_readings_2025_11
   SET device_id = 2
 WHERE device_id = 1
   AND recorded_at = '2025-11-18'
EOF

  ./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
  echo "REINDEX INDEX ..."
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select version();
                  REINDEX INDEX public.idx_readings_2025_11_brin";
  #./bin/pg_ctl stop -D ${pfx}/data
)
cd -
```


