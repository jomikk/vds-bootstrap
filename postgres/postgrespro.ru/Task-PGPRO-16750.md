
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
  export repo=~/task/16750/ent-master;
  export branch=origin/16750-ent-18;
  export patch=${notes}/patch/task/16750-v-check.patch
    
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
    echo "Socket : $(ss -xlp | grep ${pid})"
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
  test ${patch} != '' && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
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
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# elog(LOG, "[<Ctrl+Alt_Shift+C>:InitWalSender]: %d", 0);
# elog(LOG, "[src//backend//replication//walsender.c:356:InitWalSender]: %d", 0);
# ----------------------------------------------------------------------------------------------------------------------
{
  export repo=~/task/16750/ent-master;
}

{
  # Редко изменяемые значения.
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
}

cd ${install} && (
  tokens=(
    'src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert'
    'src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage'
    'src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages'
    'VALGRINDERROR'
  );
    
  logs=(
    './data/postgresql.log'
  );
    
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd -
```


## pg_upgrade

```bash
# Action 1
# ----------------------------------------------------------------------------------------------------------------------
export home=$(pwd);
for ed in 'ent' 'std' ; do
  echo; echo "Edition : ${ed}"
{
  export repo=~/task/16750/${ed};
  export patch=${notes}/patch/task/16750-v-check.patch
  # export patch=${notes}/patch/task/empty.patch
  case $ed in
    std) export branch=origin/std-17 ;;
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
  test ${ed} == 'ent' && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix=${install} --with-pgport=${port} \
      --quiet
  echo "install ... "
  rm -rf ${install}
  make -sj$(nproc) install-world-bin
)

cd ${install} && (
  # initdb запускает постгрес в холостом режиме (--boot или --single)
  # Патч добавляет код с elog(), который выполняется при инициализации
  # Лог-коллектор ещё не настроен — нет postgresql.conf, нет директории для pg_log
  # Вывод идёт в stderr, который initdb показывает на консоли, перенаправим в инитлог
  ./bin/initdb -D ${data} -k 2> initdb.log
  ./bin/pg_ctl start -D ${data} -l ${log}
  
#  ./bin/psql --pset=pager=off \
#              -d "postgres" \
#              -c "select pg_backend_pid(), version();"

  test ${ed} == 'std' && (
  
    gunzip -c "/home/jomikk/Documents/Education/demodb/demo-20250901-3m.sql.gz" | ./bin/psql -d postgres
    
    ./bin/psql --pset=pager=off \
                -d postgres \
                -f ${notes}/sql-by-tasks/16750-c-std-data-1.sql
#        
#    fp="$(${install}/bin/psql --pset=pager=off \
#              -d postgres \
#              -c 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');' | sed -n '/base\/5\//s/^[[:space:]]*//p')" 

    ./bin/pg_ctl stop -D ${data}     

#    echo "fp : ${data}/${fp}"          
#    test -f ${data}//${fp} && (
#      dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
#    ) || echo 'the file is NOT corrupted' 
  )
    
  test ${ed} == 'ent' && ./bin/pg_ctl stop -D ${data}

)
done
cd ${home}
```


```bash
## Подставить pg_relation_filepath из пред. output
#export fp= ~/task/16750/sandbox/std/data/base/5/16411
#
#test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') \
#              || echo 'the file is NOT corrupted'

```


#### test by script 

```bash
cd ~/task/16750/sandbox/ent && (
  ./bin/pg_upgrade --check -D ./data -d ./../std/data -B ./bin -b ./../std/bin 
)
cd -
```

```bash
# Action 2
# ----------------------------------------------------------------------------------------------------------------------
pfx=~/task/16750/sandbox/ent && cd ${pfx} && (

  ./bin/pg_upgrade -D ./data -d ./../std/data -B ./bin -b ./../std/bin

#  echo "Check options - postgresql.conf; $(date)"
#  sed -i "s/^#\?io_method = .*$/io_method = sync/" "${pfx}/data/postgresql.conf"
#  sed -n '/^io_method/{=;p}' "${pfx}/data/postgresql.conf"
)
cd -
```

```bash
# Action 3
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16750/sandbox/ent && (
  tokens=(
    'src/backend/storage/buffer/heap_convert.c:155:convert_page'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:true'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:false'
    'src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert:true'
    'src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert:false'
    'src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert'
    'src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage'
    'src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages'
    'VALGRINDERROR'
  );
  logs=(
    './data/postgresql.log'
  );
  export SRC=~/task/16750/ent
  export BIN=./bin
  item=0  
  while true; do 
    item=$((item + 1))
    ./bin/pg_ctl start -D ./data -l ./data/postgresql.log -p ~/task/16750/ent/.ci/pg_valgrind
    ./bin/psql --pset=pager=off -d demo -f "${notes}/sql-by-tasks/16750-c-air.sql" > /dev/null 2>&1
    ./bin/pg_ctl stop -D ./data
    echo "item : ${item}"
    for log in "${logs[@]}"; do
      echo "log : ${log}"
      for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
    done    
    sleep 5
    test -f ~/stop1 && exit 0;
  done    
)
cd -
rm ~/stop1
```

```bash
# Action 4
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16750/sandbox/ent && (
  tokens=(
    'src/backend/storage/buffer/heap_convert.c:155:convert_page'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:true'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:false'
    'src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert:true'
    'src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert:false'
    'src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert'
    'src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage'
    'src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages'
    'VALGRINDERROR'
  );
  logs=(
    './data/postgresql.log'
  );
  item=0  
  ./bin/pg_ctl start -D ./data -l ./data/postgresql.log
  while true; do 
    item=$((item + 1))
    ./bin/psql --pset=pager=off -d demo -f "${notes}/sql-by-tasks/16750-c-air.sql" > /dev/null 2>&1
    echo "item : ${item}"
    for log in "${logs[@]}"; do
      echo "log : ${log}"
      for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
    done    
    sleep 5
    test -f ~/stop1 && exit 0;
  done 
  ./bin/pg_ctl stop -D ./data   
)
cd -
rm ~/stop1
```

```text
При обычной сборке, тесты 1 и 2 отличаются в соей работе. 
Тест 1 не делает перезапись сконвертированных страниц 
и потому при перезапуске сервера при новом чтении тех же данных из вновь конвертируют
Обсуждение с программистом:

Максим Мельников (20.05.2026 15:22):
Смотри, конвертация происходит для каждой страницы отдельно именно в момент обращения к ней, т.е. если ты обращаешься в своих запросах к одной и той же странице, конвертации во второй раз не будет.
Методы, кторые ты распечатал на самом деле обертка, в которых и провеярется необходимость конвертации, сама же конвертация происходит в heap_convert, и этот метод должен вызываться лишь раз, в момент первого обращения к старинце. ВАЖНО, если страница была конвертирована, потом произощел рестарт, при последующем обращении к ней конвертации быть не должно

i.mikhaylovskiy@postgrespro.ru (20.05.2026 15:24):
спасибо, сейчас это затестим.

i.mikhaylovskiy@postgrespro.ru (20.05.2026 15:50):
скрипт выполняет одно и тоже только селекты и вот
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped
item : 1
log : ./data/postgresql.log
src/backend/storage/buffer/heap_convert.c:155:convert_page = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:true = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:false = 0
src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert = 0
src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert = 522
src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage = 155114
src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages = 473
VALGRINDERROR = 0
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped
item : 2
log : ./data/postgresql.log
src/backend/storage/buffer/heap_convert.c:155:convert_page = 953
src/backend/storage/buffer/heap_convert.c:257:convert_page:true = 953
src/backend/storage/buffer/heap_convert.c:257:convert_page:false = 0
src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert = 953
src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert = 0
src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert = 953
src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert = 953
src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage = 310108
src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages = 945
VALGRINDERROR = 0
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped
item : 3
log : ./data/postgresql.log
src/backend/storage/buffer/heap_convert.c:155:convert_page = 1381
src/backend/storage/buffer/heap_convert.c:257:convert_page:true = 1381
src/backend/storage/buffer/heap_convert.c:257:convert_page:false = 0
src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert = 1381
src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert = 0
src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert = 1381
src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert = 1381
src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage = 465099
src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages = 1417
VALGRINDERROR = 0
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped

Максим Мельников (20.05.2026 16:04):
ну вроде все ожидаемо?

Максим Мельников (20.05.2026 16:05):
мне кажется все ожидаемо

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:23):
вот этот момент проверял, выходит что он каждый раз на одном и том же сценарии при перестарте делает конвертацию в
heap_convert . если повторять запросы когда сервер не перезапущен то да конвертации нет, т.е. видимо не до конца понимаю, но работает видимо так пока страницу с диска не начитываю она и не конвертиться как только перестарт сервера и буфер начитывается вновь снова происходит конвертация.

Максим Мельников (20.05.2026 16:27):
т.е. после рестарта происходит конвертация уже конвертированных страниц?

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:29):
похоже на то, по крайне мере в конце мне он говорит true, здесь же конвертит страницу?!

hdr = (PageHeader) page;
hdr->pd_checksum = pg_checksum_page((char *) page, blkno);


if (logit && need_xlog)
{
    START_CRIT_SECTION();


    MarkBufferDirty(buf);
    XLogBeginInsert();
    XLogRegisterBuffer(0, buf, REGBUF_FORCE_IMAGE | REGBUF_STANDARD);
    /*
     * Use RM_GENERIC_ID for backward compatibility.
     * Someday this can be replaced with something own-desiged
     * in the next major release.
     */
    lsn = XLogInsert(RM_GENERIC_ID, 0);
    PageSetLSN(page, lsn);


    END_CRIT_SECTION();
}
else
{
    /*
     * For UNLOGGED tables, mark the buffer dirty after conversion
     * to guarantee it gets written to disk.
     */
    if (rd_rel->relpersistence == RELPERSISTENCE_UNLOGGED)
       MarkBufferDirty(buf);


    /*
     * Otherwise, it will be logged with full-page-write record on first
     * actual change.
     */
    MarkBufferConverted(buf, true);
}
elog(LOG, "[src/backend/storage/buffer/heap_convert.c:257:convert_page:%s]", convert_success ? "true" : "false");
return convert_success;

Максим Мельников (20.05.2026 16:32):
вставляешь ты в правильное место

Максим Мельников (20.05.2026 16:32):
но там выше интересный коммент

Максим Мельников (20.05.2026 16:33):
видимо он считает что если не было изменений то и сбрасывать на диск страницу не нужно

Максим Мельников (20.05.2026 16:33):
типа ресурсы диска важнее ресурсов проца

Максим Мельников (20.05.2026 16:33):
вот если бы ты инсерты заслал видимо поведение было другое

Максим Мельников (20.05.2026 16:33):
ты же селекты шлешь?

Максим Мельников (20.05.2026 16:34):
в целом это уже скорее выходит за рамки нашей задачи, если что

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:37):
да только чтение фактически, окей попробую с инсертом. но это интересное мнение ПГ о самом себе что мол проц мне не жалко...
т.е. получается надо страницу сделать грязной?!

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:38):
в тренде надо телать гук и под лицензию его)

Максим Мельников (20.05.2026 16:38):
да, видимо нужен update записи на странице, пойдет конвертация и дальше нужно будет сохранить изменение, и тут уже придеться страницу сбрасывать на диск

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:42):
получается конвертация это необходимое но не достаточное событие, можно жить и со старыми страницами, постоянно их конвертируя в случае чтения, вот если сессий будет много а мы все время допустим какиую то таблицу только читает (словарь адресов КЛАДР какой -нибудь), то другие же будут ждать так как будет от одного процесса лок на время конвертации будет... вот что то подвох тут чувствуется

Максим Мельников (20.05.2026 16:44):
ну если страница будет в буфере, то не будет подвоха

Максим Мельников (20.05.2026 16:44):
а так да

Максим Мельников (20.05.2026 16:44):
но там выше еще есть одно условие сброса

Максим Мельников (20.05.2026 16:45):
зависит либо от гука либо от макроса, я не помню

Максим Мельников (20.05.2026 16:46):
в целом я не знаю почему так сделано))

Максим Мельников (20.05.2026 16:46):
могу предположить что хотели разгрузить диск

Максим Мельников (20.05.2026 16:47):
прикинь каеая лавина записей пойдет на диск при страте после миграции

Максим Мельников (20.05.2026 16:48):
а так когда-нибудь таблица кладр законвертируется в итоге и сбросится на диск по первому условию

Максим Мельников (20.05.2026 16:49):
не знаю, мне кажется разумно

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:49):
правильно понимаю что в итоге все страницы когда-нибудь должны сконвертиться?

Максим Мельников (20.05.2026 16:50):
скажем так, в итоге, когда-нибудь все страница должны попасть на диск в сконвертированном виде

Максим Мельников (20.05.2026 16:52):
#define FORCE_LOG_EVERY 128

Максим Мельников (20.05.2026 16:52):
можешь поиграться с этим макросом

Максим Мельников (20.05.2026 16:53):
по идее выставляя его в 1 получишь сброс на диск каждой страницы

Максим Мельников (20.05.2026 16:55):
/*
* We occasionally force logging of page conversion, so never-changed
* pages are converted in the end. FORCE_LOG_EVERY is chosen arbitrarily
* to log neither too much nor too little.
*/
#define FORCE_LOG_EVERY 128

Максим Мельников (20.05.2026 16:55):
комментарий поясняет

Максим Мельников (20.05.2026 16:57):
т.е. страница кладр будет конвертирована и сброшена на диск примерно на 128 обращении, до этого она либо будет читаться с диска и зановоконвертиться, либо будет болтаться в кэше в сконвертированном виде

i.mikhaylovskiy@postgrespro.ru (20.05.2026 16:59):
сейчас попробуем. слушай не сталкивался еще с таким, накладываешь патч, собираешь и при initdb он печатает в консоль весь postgresql.log, без патча все спокойно, странное что то?!

Максим Мельников (20.05.2026 17:00):
я не знаю как так, не сталкивался))

i.mikhaylovskiy@postgrespro.ru (20.05.2026 17:01):
смотри ка теперь сбрасывает и не ходит за конвертацией

waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped
item : 1
log : ./data/postgresql.log
src/backend/storage/buffer/heap_convert.c:155:convert_page = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:true = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:false = 0
src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert = 0
src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert = 522
src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage = 155111
src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages = 473
VALGRINDERROR = 0
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped
item : 2
log : ./data/postgresql.log
src/backend/storage/buffer/heap_convert.c:155:convert_page = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:true = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:false = 0
src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert = 0
src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert = 522
src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage = 309685
src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages = 945
VALGRINDERROR = 0
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped
item : 3
log : ./data/postgresql.log
src/backend/storage/buffer/heap_convert.c:155:convert_page = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:true = 522
src/backend/storage/buffer/heap_convert.c:257:convert_page:false = 0
src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert = 0
src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert = 522
src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert = 522
src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage = 464248
src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages = 1417
VALGRINDERROR = 0
waiting for server to start.... done
server started
waiting for server to shut down.... done
server stopped

Максим Мельников (20.05.2026 17:01):
ну значит работает

i.mikhaylovskiy@postgrespro.ru (20.05.2026 17:02):
да, спс, но этот дефайн извне то не поменять, только пересборка.

Максим Мельников (20.05.2026 17:03):
ну он не просто так задан, видимо практика показала ьак лучше

i.mikhaylovskiy@postgrespro.ru (20.05.2026 17:05):
наверняка, опытным путем пришли к такому числу.

Максим Мельников (20.05.2026 17:05):
надеюсь))

```

```text
под валгриндом такое полезло
==384729== VALGRINDERROR-BEGIN
==384729== Use of uninitialised value of size 8
==384729==    at 0xCCC76C: fmtint (snprintf.c:1126)
==384729==    by 0xCCB886: dopr (snprintf.c:661)
==384729==    by 0xCCAA1C: pg_vsnprintf (snprintf.c:196)
==384729==    by 0xCB9A7C: pvsnprintf (psprintf.c:107)
==384729==    by 0xCBBA66: appendStringInfoVA (stringinfo.c:245)
==384729==    by 0xC3DC10: errmsg_internal (elog.c:1170)
==384729==    by 0x9D57BA: ProcessConvertPages (bufmgr.c:7937)
==384729==    by 0x9CAA7A: StartReadBuffers (bufmgr.c:1598)
==384729==    by 0x9C649A: read_stream_start_pending_read (read_stream.c:356)
==384729==    by 0x9C691B: read_stream_look_ahead (read_stream.c:514)
==384729==    by 0x9C712C: read_stream_next_buffer (read_stream.c:889)
==384729==    by 0x46E2BE: heap_fetch_next_buffer (heapam.c:743)
==384729==    by 0x46EA3B: heapgettup_pagemode (heapam.c:1112)
==384729==    by 0x46F37C: heap_getnextslot (heapam.c:1470)
==384729==    by 0x49F843: table_scan_getnextslot (tableam.h:1085)
==384729==    by 0x4A03B0: systable_getnext (genam.c:560)
==384729==    by 0xC13E9E: SearchCatCacheMiss (catcache.c:1746)
==384729==    by 0xC13CCD: SearchCatCacheInternal (catcache.c:1657)
==384729==    by 0xC138D2: SearchCatCache1 (catcache.c:1466)
==384729==    by 0xC334FB: SearchSysCache1 (syscache.c:265)
==384729==    by 0xC2663B: RelationInitIndexAccessInfo (relcache.c:1601)
==384729==    by 0xC25E73: RelationBuildDesc (relcache.c:1339)
==384729==    by 0xC279A1: RelationIdGetRelation (relcache.c:2316)
==384729==    by 0x41DDAF: relation_open (relation.c:133)
==384729==    by 0x4A101A: index_open (indexam.c:138)
==384729==    by 0x49FF0F: systable_beginscan (genam.c:404)
==384729==    by 0x58680A: ApplySetting (pg_db_role_setting.c:238)
==384729==    by 0xC54B65: process_settings (postinit.c:1349)
==384729==    by 0xC54909: InitPostgres (postinit.c:1226)
==384729==    by 0x920C2C: AutoVacWorkerMain (autovacuum.c:1987)
==384729==    by 0x92BF90: postmaster_child_launch (launch_backend.c:313)
==384729==    by 0x932F9F: StartChildProcess (postmaster.c:4245)
==384729==    by 0x933106: StartAutovacuumWorker (postmaster.c:4309)
==384729==    by 0x932A4A: process_pm_pmsignal (postmaster.c:4005)
==384729==    by 0x92FB1A: ServerLoop (postmaster.c:1795)
==384729==    by 0x92F515: PostmasterMain (postmaster.c:1488)
==384729==    by 0x7B8FE5: main (main.c:233)
==384729==  Uninitialised value was created by a heap allocation
==384729==    at 0xC83D91: palloc (mcxt.c:1368)
==384729==    by 0x9C6AE8: read_stream_begin_impl (read_stream.c:649)
==384729==    by 0x9C6DB5: read_stream_begin_relation (read_stream.c:744)
==384729==    by 0x46EEB9: heap_beginscan (heapam.c:1296)
==384729==    by 0x49F738: table_beginscan_strat (tableam.h:959)
==384729==    by 0x4A01D5: systable_beginscan (genam.c:474)
==384729==    by 0xC13E36: SearchCatCacheMiss (catcache.c:1729)
==384729==    by 0xC13CCD: SearchCatCacheInternal (catcache.c:1657)
==384729==    by 0xC138D2: SearchCatCache1 (catcache.c:1466)
==384729==    by 0xC334FB: SearchSysCache1 (syscache.c:265)
==384729==    by 0xC2663B: RelationInitIndexAccessInfo (relcache.c:1601)
==384729==    by 0xC25E73: RelationBuildDesc (relcache.c:1339)
==384729==    by 0xC279A1: RelationIdGetRelation (relcache.c:2316)
==384729==    by 0x41DDAF: relation_open (relation.c:133)
==384729==    by 0x4A101A: index_open (indexam.c:138)
==384729==    by 0x49FF0F: systable_beginscan (genam.c:404)
==384729==    by 0x58680A: ApplySetting (pg_db_role_setting.c:238)
==384729==    by 0xC54B65: process_settings (postinit.c:1349)
==384729==    by 0xC54909: InitPostgres (postinit.c:1226)
==384729==    by 0x920C2C: AutoVacWorkerMain (autovacuum.c:1987)
==384729==    by 0x92BF90: postmaster_child_launch (launch_backend.c:313)
==384729==    by 0x932F9F: StartChildProcess (postmaster.c:4245)
==384729==    by 0x933106: StartAutovacuumWorker (postmaster.c:4309)
==384729==    by 0x932A4A: process_pm_pmsignal (postmaster.c:4005)
==384729==    by 0x92FB1A: ServerLoop (postmaster.c:1795)
==384729==    by 0x92F515: PostmasterMain (postmaster.c:1488)
==384729==    by 0x7B8FE5: main (main.c:233)
==384729==
==384729== VALGRINDERROR-END
но это когда
#define FORCE_LOG_EVERY 1, еще посмотрю не мои ли логи это аффектят, но не похоже вроде.

Иван Михайловский (20.05.2026 21:39):
Ругалка валгринда идет от моего логирования, ругается на как понимаю мол на неинициализированное значение
result.status
ниже по коду оно используется т.е. предполагает инициализацию через строку выше, может валгринд не может этого отследить . Если не видишь тут криминала, то будем считать за норму.
static void
ProcessConvertPages(ReadBuffersOperation *operation, Buffer *buffers, int start_off, int newly_read_blocks, bool report_rebuild_expected)
{
    bool      zeroed_any,
             ignored_any,
             report_is_decoded,
             report_should_be_rebuild;
    uint8     zeroed_or_error_count,
             error_count,
             zeroed_count,
             checkfail_count,
             convfail_count,
             first_off;


    PgAioResult result = operation->io_return.result;
    elog(LOG, "[src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages]: 0x%X", (unsigned int)result.status);

Максим Мельников (21.05.2026 14:28):
давай поизучаю

Максим Мельников (21.05.2026 14:34):
хорошая находка

Максим Мельников (21.05.2026 14:36):
но оно бы не стрельнуло кстати никогда

Максим Мельников (21.05.2026 14:41):
обрати внимание report_rebuild_expected = false, т.е. резалт никогда трогаться не будет

Максим Мельников (21.05.2026 14:42):
но я отрефакторю код немнго и напишу коммент

Максим Мельников (21.05.2026 14:43):
PgAioResult result = operation->io_return.result;

Максим Мельников (21.05.2026 14:43):
боюсь эту строку надо тоже затащить под условие eport_rebuild_expected

Максим Мельников (21.05.2026 14:51):
короч коммит будет

```



#### pgbench

```bash
# Action 2
# ----------------------------------------------------------------------------------------------------------------------
pfx=~/task/16750/sandbox/ent && cd ${pfx} && (

  ./bin/pg_upgrade -D ./data -d ./../std/data -B ./bin -b ./../std/bin

  # echo "Check options - postgresql.conf; $(date)"
  # sed -i "s/^#\?io_method = .*$/io_method = sync/" "${pfx}/data/postgresql.conf"
  # sed -n '/^io_method/{=;p}' "${pfx}/data/postgresql.conf"
)
cd -
```

```bash
# Action 3
# ----------------------------------------------------------------------------------------------------------------------
pfx=~/task/16750/sandbox/ent && cd ${pfx} && (
  export SRC=~/task/16750/ent
  export BIN=./bin
  ./bin/pg_ctl start -D ./data -l ./data/postgresql.log -p ~/task/16750/ent/.ci/pg_valgrind
  # ./bin/pgbench -n -j$(nproc) -c 100 -T 3600 -P 60 -f "${notes}/sql-by-tasks/16750-c-air.sql" demo
  ./bin/pgbench -n -j$(nproc) -c 100 -T 3600 -P 60 -f "${notes}/sql-by-tasks/16750-c-ent-data-1.sql" postgres
)
cd -
```

```bash
# Action 3+
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16750/sandbox/ent && (
  tokens=(
    'src/backend/storage/buffer/heap_convert.c:155:convert_page'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:true'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:false'
    'src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert'
    'src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage'
    'src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages'
    'VALGRINDERROR'
  );
  logs=(
    './data/postgresql.log'
  );
  item=0
  while true; do 
    item=$((item + 1))
    echo "item : ${item}"
    for log in "${logs[@]}"; do
      echo "log : ${log}"
      for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
    done    
    sleep 30
    test -f ~/stop1 && exit 0;
  done    
)
cd -
rm ~/stop1
```











#### Other

```bash
# Action 2+
# ----------------------------------------------------------------------------------------------------------------------
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# elog(LOG, "[<Ctrl+Alt_Shift+C>:InitWalSender]: %d", 0);
# elog(LOG, "[src//backend//replication//walsender.c:356:InitWalSender]: %d", 0);
# 	elog(LOG, "[src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages]: 0x%X", (unsigned int)result.status);
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16750/sandbox/ent && (
  tokens=(
    'src/backend/storage/buffer/heap_convert.c:155:convert_page'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:true'
    'src/backend/storage/buffer/heap_convert.c:257:convert_page:false'
    'src/backend/storage/buffer/bufmgr.c:7768:LockBufferForConvert'
    'src/backend/storage/buffer/bufmgr.c:7785:LockBufferForConvert:true'
    'src/backend/storage/buffer/bufmgr.c:7833:LockBufferForConvert:false'
    'src/backend/storage/buffer/bufmgr.c:7847:UnLockBufferAfterConvert'
    'src/backend/storage/buffer/bufmgr.c:7884:ProcessConvertPage'
    'src/backend/storage/buffer/bufmgr.c:7937:ProcessConvertPages'
    'VALGRINDERROR'
  );
    
  logs=(
    './data/postgresql.log'
  );
    
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd -
```

```text
progress: 2280.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 2340.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 2400.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 2460.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 2520.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 2580.1 s, 0.0 tps, lat 2563259.049 ms stddev 0.000, 0 failed
progress: 2640.1 s, 0.1 tps, lat 2625027.392 ms stddev 1582.059, 0 failed
progress: 2700.0 s, 0.3 tps, lat 2665836.335 ms stddev 18254.637, 0 failed
progress: 2760.0 s, 0.5 tps, lat 2726709.688 ms stddev 16836.920, 0 failed
progress: 2820.0 s, 0.4 tps, lat 2776890.855 ms stddev 15920.521, 0 failed
progress: 2880.0 s, 0.3 tps, lat 2836366.745 ms stddev 13857.385, 0 failed
progress: 2940.0 s, 0.0 tps, lat 2882678.525 ms stddev 5314.475, 0 failed
progress: 3000.0 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3060.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3120.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3180.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3240.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3300.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3360.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3420.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
progress: 3480.1 s, 0.0 tps, lat 0.000 ms stddev 0.000, 0 failed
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

select battery_level, count(*) as n
  from sensor_readings_2025_11
 group by battery_level;

update sensor_readings_2025_11
   set battery_level = 2
 where battery_level = 83;

EOF

  ./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
  
  echo "reindex index ..."
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select version();
                  reindex index idx_readings_2025_11_brin";
  #./bin/pg_ctl stop -D ${pfx}/data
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


