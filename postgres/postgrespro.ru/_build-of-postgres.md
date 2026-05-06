
# Notes by build of postgres.


```bash
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/17384/ent-master  up=origin/17384-ent-master  port=5432  patch=~/task/17384/patch/test-v4.patch
# ----------------------------------------------------------------------------------------------------------------------

mkdir -p ${repo} 
cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && \
    (kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}")
    
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${up}
  git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    
  git apply --check ${patch} && (git apply ${patch} && echo "git apply ${patch}") || exit 0
    
  mkdir -p build
  cd build && (
    echo "configure ..."
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -DWAIT_USE_EPOLL -ggdb -Og" ./../configure \
      --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
      --prefix=$(pwd)/install --with-pgport=${port} \
      --quiet
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
    # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
    #   --enable-debug --enable-tap-tests --enable-cassert \
    #   --without-readline --without-zlib --without-icu \
    #   --prefix=$(pwd)/install --with-pgport=${port} \
    #   --quiet
    
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C src/test/modules/injection_points install
   
    cd install && (
      test -d ./data || ./bin/initdb -D ./data -k
      
      export log=./data/postgresql.log
      export conf=./data/postgresql.conf
      
      echo "postgresql.conf ..."
      { 
        echo "enable_background_freezer_worker = on"
      } >> ${conf}
  
      sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
      sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
     
      sed -n '/^log_min_messages/{=;p}' ${conf}
      sed -n '/^log_min_error_statement/{=;p}' ${conf}
      sed -n '/^enable_background_freezer_worker/{=;p}' ${conf}
                  
      ./bin/pg_ctl start -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version();"
      # Не останавливаем для проведения installcheck
      # ./bin/pg_ctl stop -D ./data
    )
  ) 
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```



## Clone.

[GitHub](https://github.com/postgres/postgres)

```bash
   cd \
&& cd Development/Repo/github.com/ \
&& git clone git@github.com:postgres/postgres.git ./postgres/postgres
```

[Postgresql](https://www.postgresql.org/)

Need SSH key on repo [PostgresPro](https://git.postgrespro.ru/pgpro-dev/postgrespro)

```bash
   cd \
&& cd Development/Repo/git.postgrespro.ru \
&& git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ./pgpro-dev/postgrespro \
&& cd gcc-mirror/gcc
```


## Build GCC a 64-bit-only compiler then configure with --disable-multilib

https://github.com/gcc-mirror/gcc.git
https://gcc.gnu.org/wiki/InstallingGCC

```bash
   cd \
&& cd Development/Repo/github.com/ \
&& git clone git@github.com:gcc-mirror/gcc.git ./gcc-mirror/gcc
```

```bash
cd && cd Development/Repo/github.com/gcc-mirror/gcc && git --no-pager tag --list | grep ^releases/gcc-1[0-9].
```

```bash
tag=releases/gcc-13.4.0

cd && cd Development/Repo/github.com/gcc-mirror/gcc && repo=$(pwd)

git checkout -f -B build "${tag}"

./contrib/download_prerequisites

mkdir -p ${tag}

cd ${tag}

"${repo}"/configure --disable-multilib --enable-languages=c,c++,go

make

# to usr/local/bin
sudo make install
```

```bash
$ echo $PATH | sed 's/:/\n/g'

/home/jomikk/Development/JetBrains/CLion/clion-2025.2/bin/
/home/jomikk/Development/JetBrains/PyCharm/pycharm-community-2025.2.0.1/bin
/home/jomikk
/home/jomikk/Development/JetBrains/CLion/clion-2025.2/bin/
/home/jomikk/Development/JetBrains/PyCharm/pycharm-community-2025.2.0.1/bin
/home/jomikk
/home/jomikk/.local/bin
/home/jomikk/bin
/usr/share/Modules/bin
/usr/lib64/ccache
/usr/local/bin
/usr/bin
/bin
/usr/local/sbin
/usr/sbin
/sbin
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


jomikk@fedora:postgres$ git log -1 --pretty=format:"%H"
5e2f3df49d4298c6097789364a5a53be172f6e85
jomikk@fedora:postgres$ git rev-parse HEAD
5e2f3df49d4298c6097789364a5a53be172f6e85
jomikk@fedora:postgres$ git log -1 --pretty=format:"%h"
5e2f3df49d4
jomikk@fedora:postgres$ git branch -r --contains 5e2f3df49d4298c6097789364a5a53be172f6e85
  origin/REL_17_STABLE
jomikk@fedora:postgres$ 


# Если git status сильно загрязнен, то можно посмтореть что можно очистить
git clean -fdn

# Скорректировать гит echo "build/" >> .gitignore или do-git gitignore и очистить
git clean -fd

# Принудительно показать diff как текст
git diff --text src/Makefile.global.in

# Или игнорировать бинарность
git diff --no-index --text a/src/Makefile.global.in b/src/Makefile.global.in
```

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


## Note by version GCC.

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

Checking compiler macros:
```bash
echo | gcc -dM -E - | grep -i std
```


```bash
# Checking the version GCC and default standard:
echo | gcc -x c -E -dM - | grep __VERSION__ 
echo | gcc -x c -E -dM - | grep __STDC_VERSION__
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
cp -f ${PPG_NOTES}/bash/.bashrc ${HOME}/.bashrc && source .bashrc

# Show body of function from .bashrc as help
declare -f my-func
```

Base settings:
```bash
# Export
# ---------------------------------------------------------------------------------------------------------------------
export PG_GIT=$HOME/Development/Repo/github.com/postgres/postgres

export PPG_GIT=$HOME/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro

export PPG_NOTES=$HOME/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru

export MAKEFILES2=$PPG_NOTES/makefiles

export PATCHES=$PPG_NOTES/patches


export PG_SRV=$HOME/Development/Postgres


# Alias
# ---------------------------------------------------------------------------------------------------------------------
alias vgit="cd ${PG_GIT}"
alias pgit="cd ${PPG_GIT}"

alias notes="cd ${PPG_NOTES}"

alias mk="cp -f ${MAKEFILES2}/*.mk . "

alias node='cd "build/$(git rev-parse HEAD)/$(cat .node)/Code"'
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


Использование папки build при применении configure приводит к уваеличению вложенности (рекурсии) этой папки после каждого конфигурирования
```
export PG_BUILD=$PG_GIT/build
alias pgbld="(test -d ${PG_BUILD} || mkdir ${PG_BUILD}) && cd ${PG_BUILD}"
```



## Bug

```text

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


Стакан чтобы сделать дату создания текущей
```bash
cat configure > configure.buffre && rm -f configure && mv configure.buffre configure && chmod +x configure

cat config.status > config.status.buffre && rm -f config.status && mv config.status.buffre config.status && chmod +x config.status


make -q Makefile && echo 'Nothing to be done for - Makefile' || echo 'need re-configure'

```
alias pgbld="(test -d ${PG_BLD} || mkdir ${PG_BLD}) && cd ${PG_BLD}"


```text
Разницы доступности макросов asm и __asm__ регулируется настройками компилятора и стандартами

-ansi           # Может отключать asm
-std=c99        # Строгий C99 - asm недоступен, доступен __asm__
-std=gnu99      # GNU расширения - asm доступен
-fno-asm        # Явно отключить asm

```


```text

jomikk@fedora:~$ ls -la /usr/bin | grep gcc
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