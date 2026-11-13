
# Notes by build of postgres.

Буква c обозначает - console
postgres/postgrespro.ru/sql-by-tasks/13400-c-stat.sql

```bash
watch -n 1 "ps aux | grep [p]ostgres:"
```

```bash
# Дата и время запуска по pid
date -d @$(stat -c %Y /proc/74766/cmdline) +%Y-%m-%d\T%T.%6N
```


## Clone.

[GitHub](https://github.com/postgres/postgres)

[Postgresql](https://www.postgresql.org/)

Need SSH key on repo [PostgresPro](https://git.postgrespro.ru/pgpro-dev/postgrespro)

## Build GCC a 64-bit-only compiler then configure with --disable-multilib

https://github.com/gcc-mirror/gcc.git
https://gcc.gnu.org/wiki/InstallingGCC

```bash
git clone git@github.com:gcc-mirror/gcc.git ./gcc-mirror/gcc
```

```bash
# Поиск тегов с отметкой о релизе версии 1[0-9]
git --no-pager tag --list | grep ^releases/gcc-1[0-9].

# Пример переключения на ветку
git checkout -f -B build releases/gcc-13.4.0

```

```bash
# Каждый путь из $PATH выводится в отдельной строке,происходит замена разделителя : на управляющий символ - перевод строки \n
echo $PATH | sed 's/:/\n/g'
```

## Git.

```bash
# Список веток удаленного репозитория
git branch -r

# Список тегов удаленного репозитория
git tag --list 

# Список тегов с аннотациями
git tag -n

# Список из -n коммитов на указанной ветке 
# %h - короткий хеш (7 символов)
# %H - полный хеш (40 символов)
# %ad - дата коммита
# %an - имя автора
# %s - описание коммита
# %cd - дата коммитера
# %cn - имя коммитера
git log origin/<BRANCH> -n 20 --pretty=format:"%H %ad %an: %s" --date=iso

git log -n 20 --pretty=format:"%H %ad %an: %s" --date=iso

# на теге
git rev-list <TAG> -n 1 --pretty=format:"%H %ad %an: %s" --date=iso

# Только хэш коммит, на который указывает тег
git rev-list -n 1 <TAG>  

# Основной способ - поиск по всем веткам
git branch -a --contains <commit-hash>

# Поиск только в локальных ветках
git branch --contains <commit-hash>

# Поиск только в удаленных ветках
git branch -r --contains <commit-hash>

# обновит список удаленных веток и удалит ссылки на ветки, которые уже были удалены на remote
git fetch --prune

# Хэш коммита для головы репозитория
git rev-parse HEAD

# Если git status сильно загрязнен, то можно посмтореть что можно очистить
git clean -fdn

# Скорректировать гит echo "build/" >> .gitignore или do-git gitignore и очистить
git clean -fd

# Принудительно показать diff как текст
git diff --text src/Makefile.global.in

# Или игнорировать бинарность
git diff --no-index --text a/src/Makefile.global.in b/src/Makefile.global.in
```

Вот несколько способов определить, что из `origin/master` подлито (вмержено) в `origin/ent-master`:

#### 1. Показать коммиты из master, которые есть в ent-master:

```bash
# Коммиты, которые есть в ent-master, но нет в master (уникальные для ent-master)
git log origin/ent-master ^origin/master --oneline

# Или наоборот: что из master ещё НЕ в ent-master
git log origin/master ^origin/ent-master --oneline
```

#### 2. Разница между ветками (что подлито):

```bash
# Коммиты из master, которые уже есть в ent-master (подлитые)
git log origin/ent-master..origin/master --oneline
# Если вывод пустой — всё из master уже подлито

# Что из master ещё не подлито
git log origin/master..origin/ent-master --oneline
# Покажет уникальные коммиты ent-master
```

#### 3. Точка слияния (merge base):

```bash
# Найти общий предок (точку последнего слияния)
git merge-base origin/master origin/ent-master

# Показать коммиты от точки слияния до master
git log $(git merge-base origin/master origin/ent-master)..origin/master --oneline
```

#### 4. Визуализация:

```bash
# График с ветками
git log --graph --oneline --decorate origin/master origin/ent-master

# Только расхождение
git log --graph --oneline origin/master...origin/ent-master --left-right
# < коммиты из master (подлитые)
# > коммиты из ent-master (уникальные)
```

#### 5. Статистика изменений:

```bash
# Какие файлы изменились в подлитых коммитах
git diff origin/ent-master...origin/master --stat

# Что изменилось (детально)
git diff origin/ent-master...origin/master
```

#### 6. Самый простой способ:

```bash
# Проверить, всё ли из master подлито
git log origin/ent-master..origin/master --oneline
# Если есть вывод — эти коммиты ещё НЕ подлиты
# Если вывод пуст — всё подлито
```

#### 7. Через cherry-pick (какие коммиты уже подлиты):

```bash
# Найти патчи из master, которые применены в ent-master
git cherry -v origin/master origin/ent-master
# + = уже подлит
# - = ещё не подлит
```

#### Практический пример:

```bash
# 1. Сначала обновить ссылки
git fetch origin

# 2. Посмотреть, что подлито
echo "=== Коммиты из master, подлитые в ent-master ==="
git log origin/ent-master..origin/master --oneline

echo "=== Уникальные коммиты ent-master ==="
git log origin/master..origin/ent-master --oneline

# 3. Список изменённых файлов
echo "=== Изменения из подлитых коммитов ==="
git diff origin/ent-master...origin/master --name-only
```

Объяснение:

git cherry показывает +:
bash
git cherry -v origin/18558-ent-14.23 origin/PGPRO-16751-ent-master
+ b37b3272ee0 [PGPRO-16751] ...
  Знак + означает коммит из PGPRO-16751 не был перенесен в ветку 18558-ent-14.23, что и объясняет провал теста.

git cherry base target
Символ	Значение	           Коммит в base?	Коммит в target?
+       Нужно добавить в base  НЕТ              ЕСТЬ
-       Уже есть в base	       ЕСТЬ             ЕСТЬ

git log A..B показывает коммит:
bash
git log origin/13962-ent-master..origin/PGPRO-16751-ent-master
b37b3272ee0 [PGPRO-16751] ...
Значит, коммит b37b3272ee0 недостижим из 13962-ent-master. То есть сам оригинальный коммит (с этим хешем) не является предком 13962-ent-master.

Как такое может быть:
Cherry-pick создаёт новый коммит с другим хешем

Оригинальный коммит b37b3272ee0 остался в PGPRO-16751-ent-master

Его копия (с другим хешем) попала в 13962-ent-master

**Ключевой момент:** `A..B` показывает коммиты, которые есть в B, но нет в A. Поэтому:
- `git log origin/ent-master..origin/master` — коммиты master, которых ещё нет в ent-master (не подлитые)
- `git log origin/master..origin/ent-master` — коммиты ent-master, которых нет в master (уникальные)

Что еще не подлито из мастера в ентмастер
$ git cherry -v origin/ent-master origin/master | grep "^-"
- b5d084c5353f29e2e217dfa86f327e14d02998c1 Fix background worker not restarting after crash-and-restart cycle.
- 158c48303e8ae0248d7d95b60b56dd67e7033c48 Fix shared memory calculation size of PgAioCtl



[blame](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/blame/8d8935bf63472b70fc200cf8906402c3c56efafe/src/bin/pg_upgrade/t/002_pg_upgrade.pl)

Checking socket connections:
```bash
# Посмотреть активные sockets
ss -xlp | grep postgres

ss -xlp | grep .s.PGSQL.

# Проверить существование socket файла
test -S /var/run/postgresql/.s.PGSQL.5432 && echo "Socket exists"

# Подключиться через socket
pg_isready -h /var/run/postgresql -p 5432
```

```bash
# Проверить действительно ли порт свободен
ss -tulpn | grep 51079
netstat -tulpn | grep 51079

# Поиск зависшего socket файл
sudo find / -name '.s.PGSQL.*'
```


## Pro (local)


```bash
# Build
# ---------------------------------------------------------
: '
 Многострочный комментарий в bash.
 Bash не выполняет код внутри кавычек после оператора пустышки - получается комментарий.
 : — это встроенная команда-пустышка (аналог true), после неё - аргументы, которые не выполняются.
 : выполняет пустую операцию, а '...' передаёт всё как один строковый аргумент.
 Важно: перед первым апострофом и после второго нужен пробел.
 Символ обратного апострофа (grave accent / backtick или «бэктик») выглядит как апостроф (наклонен влево). 
'
{
  export hub='e';
  export repo=~/task/0/ent-master;
  
  export branch=origin/ent-master;
  export patch=;
  
  # export contrib=pgpro_stats;
  # export contrib_branch=origin/PGPRO-18625;
  # export contrib_hub='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'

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
 
  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  
  (test "${patch}" != '') && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
  
  # cd contrib && (
  #   rm -rf ${contrib}
  #   git clone ${contrib_hub} ${contrib}
  #   git -C ${contrib} checkout -f ${contrib_branch}
  #   git -C ${contrib} --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  # )
  # cd ..  
  
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "configure ..."
  : '
      -Og -- Отладка с умеренной оптимизацией (рекомендуется для GDB)
      -O0 -- Полное отключение оптимизации (медленнее, но точнее отладка)
  ' 
  # -------------------------------------------------------------------------------------------------------------------
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet
  # ----------------------------------------------------------------------------------------------------------------
  # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)
  # sudo dnf install glibc-devel.i686 libgcc.i686 libatomic.i686 libstdc++-devel.i686 -y 
  # CC='gcc -m32' CFLAGS="-m32 -std=gnu17 -ggdb -O0 -Wall" LDFLAGS="-m32" ${repo}/configure \
  #   --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
  #   --without-readline --without-zlib --without-icu \
  #   --prefix=${install} --with-pgport=${port} \
  #   --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  make -sj$(nproc) -C contrib/postgres_fdw install
  # make -sj$(nproc) -C contrib/${contrib} install

  # make -sj$(nproc) -C contrib/postgres_fdw check
  
  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"
  
  ./bin/initdb -D ${data} -k

  echo 'postgresql.conf ...'      
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
     
  sed -n '/^log_min_messages/{=;p}' ${conf}
  sed -n '/^log_min_error_statement/{=;p}' ${conf}
  
  # pgpro_stats
  # sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${conf}
  # sed -i "s/^#\?max_prepared_transactions = .*$/max_prepared_transactions = 5/" ${conf}
  # sed -i "s/^#\?compute_query_id = .*$/compute_query_id = 'regress'/" ${conf}
  # sed -n '/^shared_preload_libraries/{=;p}' ${conf}   
  # sed -n '/^max_prepared_transactions/{=;p}' ${conf}
  # sed -n '/^compute_query_id/{=;p}' ${conf}
  # {
  #   echo "pgpro_stats.max = 100000"
  # } >> ${conf}
                  
  echo 'pg_hba.conf ...'
  # Так и локальные и удаленные подключения с паролем, если он не задан будет ошибка.
  # sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${hba}
  # Добавить строку ПОСЛЕ найденной, не заменяя её
  sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/ a\host  all  all  0.0.0.0\/0   md5" ${hba}
  # Проверка сделанных настроек - pg_hba.conf
  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
  
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
  # Не останавливаем для проведения installcheck
  # ./bin/pg_ctl stop -D ${data}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  
  # Примеры тестов для запуска после сборки.
  #  PG_TEST_NOCLEAN=1
  
  echo "installcheck : contrib/postgres_fdw ... "  
  make -sj$(nproc) -C contrib/postgres_fdw installcheck
 
#  echo "installcheck : src/test/regress ... "
#  make -sj$(nproc) -C src/test/regress installcheck
  
#  echo "installcheck : src/test/recovery ... "
#  make -sj$(nproc) -C src/test/recovery installcheck
  
  # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
  # echo "installcheck : src/test/* ... "
  # make -sj$(nproc) -C src/test/ installcheck
  #
  # Получаем выполнение тестов в один поток
  # echo "installcheck : src/test/* ... "
  # make -s -C src/test/ installcheck
)
  
cd ${install} && (
  echo "install : $(pwd)"
  
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
     
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind  
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version(); 
                  select * from pg_available_extensions
                          where name in ('pg_stat_kcache', 'pg_stat_statements', 'pgpro_stats');"
)

cd ${build} && (
  # Тесты под Valgrind 
  # sudo dnf install valgrind.i686 -y
                        
  echo "installcheck : contrib/pgpro_stats ... "
  make -sj$(nproc) -C contrib/pgpro_stats installcheck
  
  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats'
  
  echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats'
  
  grep VALGRINDERROR ${data}/postgresql.log
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


## GCC.

Check version GCC by OS:
```bash
uname -o && uname -r && uname -n && gcc --version
```

Upgrade GCC:
```bash
case $(uname -n) in
  fedora*)
    echo 'fedora' ; sudo dnf upgrade gcc -y 
    ;;
  altlinux*)
    echo 'altlinux' 
    ;;
  ubuntu*)
    echo 'ubuntu'
    ;;
  *)
    echo 'un'
    ;;
esac
```

```bash
# Checking compiler macros:
echo | gcc -dM -E - | grep -i std
```

```bash
# Checking the version GCC and default standard:
echo | gcc -x c -E -dM - | grep __VERSION__ 
echo | gcc -x c -E -dM - | grep __STDC_VERSION__
gcc -Q --help=warnings | grep "discarded-qualifiers"
# output : -Wdiscarded-qualifiers [enabled]

# Время создания компилятора
stat -c '%y' gcc


# Checking the version GCC and default standard:
echo | /usr/local/bin/gcc -x c -E -dM - | grep __VERSION__ 
echo | /usr/local/bin/gcc -x c -E -dM - | grep __STDC_VERSION__
/usr/local/bin/gcc -Q --help=warnings | grep "discarded-qualifiers"

# Время создания компилятора
stat -c '%y' /usr/local/bin/gcc 

# Экспортировать текущие specs в файл (для GCC 13 из /usr/local/bin)
/usr/local/bin/gcc -dumpspecs > ~/.gcc13-custom.specs
#Spec-файл — это файл спецификации для GCC, 
#который позволяет глобально переопределить поведение компилятора без изменения его исходного кода.

#Что такое spec-файл:
#Это текстовый файл, который говорит GCC, какие флаги, библиотеки, 
#пути использовать по умолчанию. Он работает на уровне ниже, чем алиасы или переменные окружения.

echo 'const char *p = "test"; char *q = p;' | gcc  -Wno-discarded-qualifiers -c -x c - -o /dev/null 2>&1

# Только компиляция
echo 'int a = 0;' | gcc -c -x c - -o /dev/null 2>&1

# Компиляция и исполнение.
echo 'int main() { int a = 120; return a; }' | gcc -x c - -o /tmp/test && /tmp/test; echo $?;
# output : 120

getconf GNU_LIBC_VERSION
# output : glibc 2.43

```


```bash
# Checking the version GCC and default standard:
echo | gcc -x c -E -dM - | grep __VERSION__ 
echo | gcc -x c -E -dM - | grep __STDC_VERSION__
```

```bash
# Построчный вывод PATH
echo $PATH | sed 's/:/\n/g'

# Указать ccache использовать конкретный компилятор
# Добавить конфигурацию для ccache (искать компилятор сначала в /usr/bin)
mkdir -p ~/.config/ccache
cat > ~/.config/ccache/ccache.conf << EOF
path = /usr/bin:/usr/local/bin:/usr/sbin
EOF

# Очистить кеш
ccache -C

gcc --version
```


Note: gcc 15.* by default -std=c23 with fedora is not compile ([E.3. Release 14.16](https://www.postgresql.org/docs/14/release-14-16.html))

Output:
```text
/git.postgrespro.ru/pgpro-dev/postgrespro/src/include/c.h:473:23: error: ‘bool’ cannot be defined via ‘typedef’
  473 | typedef unsigned char bool;
      |                       ^~~~
/git.postgrespro.ru/pgpro-dev/postgrespro/src/include/c.h:473:23: note: ‘bool’ is a keyword with ‘-std=c23’ onwards
/git.postgrespro.ru/pgpro-dev/postgrespro/src/include/c.h:473:1: warning: useless type name in empty declaration
```

Thread by [messages](https://www.postgresql.org/message-id/87o72eo9iu.fsf%40gentoo.org)

The following settings must be used when configure:
```
$ CFLAGS='-std=c11' ./../configure --prefix=<...> <...>
$ CFLAGS='-std=c17' ./../configure --prefix=<...> <...>
```

## Environment.

### .bashrc

```bash
# Show body of function from .bashrc as help
declare -f <my-func>
```

#### Notes
```
# *
# - Команда make -i -s clean запускает configure, если запущена после git checkout
  - rm на репозитории, лучше не делать, сходит с ума IDE CLion, лучше игнорить ошибку от make clean, если нечего очищать.
    rm -rf * && echo '[OK] build clean' && \
  - За && \ не должно быть пробелов, иначе воспринимает как команду которой нет в bash.
  
# **
# - Патчи на ветке и коммите подразумевают исправление ошибок при тестировании
 
# ***
# 
```

## Bug

```text
# Использование папки build при применении configure приводит к увеличению вложенности (рекурсии) этой папки после каждого конфигурирования

На любой ветке, включая 
$ git log origin/REL_18_STABLE -n 1
ce13bb96fbcc3d3dd93b398fba2acf1e70a2080b

Переходим в директорию исходного кода ${PG_GIT}

$ cd ${PG_GIT}
$ mkdir -p master && cd master
$ CFLAGS='-std=c17' ${PG_GIT}/configure

$ cd ${PG_GIT}
$ find . -name "master*" -type d
./master
./master/master

если повторить (и\или даже перейти на другую ветку):

$ cd ${PG_GIT}
$ mkdir -p master2 && cd master2
$ CFLAGS='-std=c17' ${PG_GIT}/configure

$ cd ${PG_GIT}
$ find . -name "master*" -type d
./master
./master/master
./master2
./master2/master
./master2/master/master
./master2/master2

Все проблема на этапе preparing build tree в скрипте: config/prep_buildtree

и отсутствиии параметра позволяющего избежать этого.

если править в уточнении будет нуждаться сам скрипт: config/prep_buildtree

и configure т.е.требуется изменить configure.ac вводя параметр типа

--withoun-subdir

вообще поведение скрипта, довольно прямолинейное, он напримет копирует в директорию сборки и директории точка_чтото_там, если ИДЕ скажем используется то .idea ползает за тобой, хотя по сути не нужна и т.п.. как будто требуется что то вроде гит-игнор 

```



```bash
# Скрипт - стакан, делает дату создания текущей
cat configure > configure.buffre && rm -f configure && mv configure.buffre configure && chmod +x configure
cat config.status > config.status.buffre && rm -f config.status && mv config.status.buffre config.status && chmod +x config.status

make -q Makefile && echo 'Nothing to be done for - Makefile' || echo 'need re-configure'
```

```text
Разницы доступности макросов asm и __asm__ регулируется настройками компилятора и стандартами

-ansi           # Может отключать asm
-std=c99        # Строгий C99 - asm недоступен, доступен __asm__
-std=gnu99      # GNU расширения - asm доступен
-fno-asm        # Явно отключить asm
```


```text
$ ls -la /usr/bin | grep gcc

lrwxrwxrwx   1 root root            3 Aug  8 03:00 cc -> gcc
lrwxrwxrwx   1 root root           21 Sep 23 13:54 gcc -> /etc/alternatives/gcc
-rwxr-xr-x   2 root root      1188728 Feb 10  2025 gcc-14
-rwxr-xr-x   3 root root      1333552 Aug  8 03:00 gcc-15
-rwxr-xr-x   1 root root        24608 Aug  8 03:00 gcc-ar
-rwxr-xr-x   1 root root        24600 Feb 10  2025 gcc-ar-14
-rwxr-xr-x   1 root root        24608 Aug  8 03:00 gcc-nm
-rwxr-xr-x   1 root root        24600 Feb 10  2025 gcc-nm-14
-rwxr-xr-x   1 root root        24608 Aug  8 03:00 gcc-ranlib
-rwxr-xr-x   1 root root        24608 Feb 10  2025 gcc-ranlib-14
-rwxr-xr-x   3 root root      1333552 Aug  8 03:00 x86_64-redhat-linux-gcc
-rwxr-xr-x   2 root root      1188728 Feb 10  2025 x86_64-redhat-linux-gcc-14
-rwxr-xr-x   3 root root      1333552 Aug  8 03:00 x86_64-redhat-linux-gcc-15

```



```bash
# Functions
# ----------------------------------------------------------------------------------------------------------------------
set-git() {
  # $1 - Clone with SSH
  # $2 - Branch and Tmp Directory
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  
  mkdir -p /tmp/$2
  cd /tmp/$2
  (ls -A . 1>/dev/null 2>&1) && (test -z "$(ls -A . )" && ( git clone $1 . )) 
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f $2
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
}

kill-pg() {
  pid=$(ss -xlp | grep .s.PGSQL.$1 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

install-pg() {
  cd /tmp/$2
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" ./configure --prefix=/tmp/$1 --quiet 
  make -sj$(nproc) install-world-bin 
}

install-ext() {
  cd /tmp/$2
  USE_PGXS=1 PG_CONFIG=/tmp/$1/bin/pg_config make -sj$(nproc) install
}

check-ext() {
  cd /tmp/$2
  USE_PGXS=1 PG_CONFIG=/tmp/$1/bin/pg_config make installcheck
}

# Environment
# ----------------------------------------------------------------------------------------------------------------------
{
  # 1 - Segm, 2 - Ok
  test=2;

  # old=origin/ent-17.9;
  old=origin/ent-14.19;
  # old=origin/ent-17.10;
  # new=origin/15002-ent-17;
  # new=origin/18828-ent-17;
  new=origin/18828-ent-14;
  ext=origin/v0.3.6;
  inst=ent-17;
  dat=data;
}

# Actions
# ----------------------------------------------------------------------------------------------------------------------
set-git 'git@git.postgrespro.ru:pgpro-dev/postgrespro.git' ${new}
set-git 'git@git.postgrespro.ru:pgpro-dev/postgrespro.git' ${old}
set-git 'git@git.postgrespro.ru:pgpro-dev/pg_portal_modify.git' ${ext} # origin/master # 

# Основное условие выбора второй ветки
#  + означает коммит из origin/15002-ent-17 еще не был перенесен в ветку origin/ent-17.9.
# git cherry -v origin/ent-17.9 origin/15002-ent-17 | grep PGPRO-15002

kill-pg 5432
rm -rf /tmp/${inst} /tmp/${inst}.bak /tmp/${dat}

case ${test} in
  1) install-pg ${inst} ${old} ;;
  2) install-pg ${inst} ${new} ;;
  *) (echo 'Error test' && exit 1) ;;
esac
install-ext ${inst} ${ext}

mv /tmp/${inst} /tmp/${inst}.bak

case ${test} in
  1) install-pg ${inst} ${new} ;;
  2) install-pg ${inst} ${old} ;;
  *) (echo 'Error test' && exit 1) ;;
esac
# Сборки уже не будет будет только установка ранее собранной версии.
install-ext ${inst} ${ext}

cd /tmp/${inst}
./bin/initdb -D /tmp/${dat} -k 2> initdb.log
./bin/pg_ctl start -D /tmp/${dat} -l /tmp/${dat}/postgresql.log
./bin/psql --pset=pager=off \
           -d postgres \
           -c "select pg_backend_pid(), version();
               select * from pg_available_extensions
                       where name in ('pg_portal_modify', 'postgres_fdw');
               select * from pg_extension;
               create extension pg_portal_modify;"

check-ext ${inst} ${ext}

coredumpctl --no-pager --since="2 minutes ago"
```


# Основные зависимости
sudo dnf install -y \
gcc \
make \
readline-devel \
zlib-devel \
openssl-devel \
libxml2-devel \
libxslt-devel \
pam-devel \
krb5-devel \
libicu-devel \
llvm-devel \
clang \
lz4-devel \
zstd-devel \
libcurl-devel \
systemd-devel \
libuuid-devel \
tcl-devel \
perl-devel \
python3-devel \
openldap-devel \
numactl-devel          # <--- Этого не хватало!

# Для --with-gssapi
sudo dnf install -y krb5-devel

# Для --with-ldap
sudo dnf install -y openldap-devel

# Для --with-pam
sudo dnf install -y pam-devel

# Для --with-libxml / --with-libxslt
sudo dnf install -y libxml2-devel libxslt-devel

sudo dnf install -y llvm-devel clang llvm