
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task.

PGPRO-13400

Предварительное создание WAL-сегментов:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-14838),

[Branch](),
[Commit]()

История:




## Env

### .bashrc

```bash
cp -f ${PPG_NOTES}/bash/.bashrc_postgres ~/.bashrc_postgres 
grep -qxF "source .bashrc_postgres" ~/.bashrc || echo "source .bashrc_postgres" >> ~/.bashrc
source ~/.bashrc
```

## Git

```bash
pgpro-git; go-git;

# git --no-pager branch -r --contains "$(git rev-parse HEAD)" 

# git --no-pager branch -r --contains 71863c536cde5bfd9c3932e86ea9e4528e927d95
  
# BRANCH='7219-REL16-test'
# git log origin/${BRANCH} -n 20 --pretty=format:"%H %ad %an: %s" --date=iso

    count=15    
    for branch in '1c-17-14838_0' ; do
      echo; echo "----- ${branch} --------------------------------------------------------------" 
      echo '>'
      git log origin/${branch} -n ${count} --pretty=format:"%H %ad %n   --> %an: %s%n" --date=iso      
    done
```


## Build

```bash
pgpro-git
  go-git
    cat > .commits << EOF
1c-17-14838
1:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/4de238fd8fcbeb0b1347dbac0396d612e46b6a93
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/8aad739e20f0891b2e549d2a9930bcfb157c3d64
1c-master-14838
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/c732bc681fc8cff17e1b4c8b4b8f7883620a14ca
1c-17-14838_0
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/8aad739e20f0891b2e549d2a9930bcfb157c3d64
4:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/4de238fd8fcbeb0b1347dbac0396d612e46b6a93
5:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/93f8b20ef91ef8854099a2cb0ecd5f2af312a704
1c-17-14838
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/0a71b3ccac12efaa075a03e6b00889c8f8fa5f93
1c-master-14838
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/c74ee3a64752af9792cc5c5166470c5fee88791a
1c-16-14838 
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/d288bfe892a01975f91d6297bf393084ba71bedd
1c-15-14838 
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/6a5bb07e50bc213a6be0e8fdefb155a744e22801
1c-14-14838 
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/0ee373f79e4a85b30a8bc24adab788ed8dc32758
1c-13-14838 
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/d4d1df1d5467667ebc1a49cf6d05d7992e8d4c12
1c-17-10898_1
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/62473839420041c5604d3499747e753ba587ab70
https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/bead58168d4707e774857be6be6430dfd2d46c61
EOF
```

```bash
pgpro-git
  go-git
    cat > .patches << EOF
/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
EOF
```

```bash
# install llibunwind, ibbacktrace, need see dir .CI into pgpro

cd \
&& # llibunwind
   sudo dnf install libunwind-devel -y \
&& # ibbacktrace
   cd && cd Development/Repo/github.com/ \
&& git clone https://github.com/ianlancetaylor/libbacktrace.git ./ianlancetaylor/libbacktrace \
&& cd ianlancetaylor/libbacktrace \
&& mkdir build && cd build && ../configure && make && sudo make install
```


```bash
pgpro-git; go-git; copy-mk

# fetch checkout gitignore gitstatus branch patch add-node configure-node commit
# sudo dnf install libunwind-devel -y

#up-node COMMIT=4 NODE=1c-17-14838_0 PORT=52011 PATCH=1 \
#        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'
#        
up-node COMMIT=5 NODE=1c-17-14838_0_old PORT=52011 PATCH=1 \
        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'
#up-node COMMIT=1 NODE=1c-17-14838 PORT=52011 PATCH=1 \
#        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

do-node prefix stop delete all check install init start status installcheck PGUSER=test

# В postgresql.conf
# crash_info = on          # записывать crash info
# crash_info_directory = 'crash'  # директория для файлов
#do-node add-conf ITEM="crash_info = on                 # записывать crash info"
#do-node add-conf ITEM="crash_info_directory = 'crash'  # директория для файлов"

echo '> jomik'
```


```bash
pgpro-git; go-git; copy-mk
# checkout checkout-node
go-node COMMIT=4 NODE=1c-17-14838_0
do-node prefix stop delete
```

```bash
pgpro-git; go-git; copy-mk

# checkout checkout-node
# go-node COMMIT=4 NODE=1c-17-14838_0
# go-node COMMIT=5 NODE=1c-17-14838_0_old
go-node COMMIT=1 NODE=1c-17-14838 

#do-node add-conf ITEM="log_min_messages = DEBUG5 "

# do-node prefix restart 

do-node stop start psql-x COMMAND="select version(); \
                                   show huge_page_size; \
                                   show crash_info_location; \
                                   show crash_info;"
                                  
node-cat > bin/.sql_vanilla << EOF
  
begin;

  drop table if exists stat;
create table stat(id serial, pid bigint, tp timestamp, label text);

  drop table if exists configure;
create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )
    );

insert into configure(cnt) values (200);

update configure
   set cnt = 100000000
 where id = 1;

  drop table if exists dat;
create table dat(pid bigint, n int);


  drop table if exists dat2;
create table dat2(pid bigint, n int);

  drop table if exists dat3;
create table dat3(pid bigint, n int);

commit;

set search_path = postgres,public;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); 
  select '[[1]]' as step, current_timestamp;
commit;

begin transaction isolation level read uncommitted;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); 
  select '[[2]]' as step, current_timestamp;
commit;

begin transaction isolation level read committed;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[3]]'); 
  select '[[3]]' as step, current_timestamp;
commit;

begin transaction isolation level repeatable read ;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); 
  select 'Exit' as step, current_timestamp;
commit;

EOF

do-node psql-f FILENAME=".sql_vanilla"

                                  
tail ../Server/bin/postgres.log
```




```bash
ss -xlp | grep .s.PGSQL

ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/'
```

```bash
echo ; while :; do test $(ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/') || (date; echo 'text 1' ); done
```

```bash
# ok - crash_info
date && kill -s SIGILL 36044
```


```bash
# ok - crash_info
date && kill -s SIGABRT 206250
echo ; while :; do test $(ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/') || (date; echo 'text 1' ); done
```


```bash
# ok - crash_info
date && kill -s SIGBUS 44941
```


```bash
# no - crash_info
date && kill -s SIGFPE 108437
echo ; while :; do test $(ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/') || date; done
```


```bash
# no - crash_info
date && kill -s SIGTERM 123586
echo ; while :; do test $(ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/') || date; done
```


```bash
# no - crash_info
date && kill -s SIGSEGV 55189
echo ; while :; do test $(ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/') || date; done
```

нет crash_info
```bash
kill -s SIGSTOP 37497
```
```bash
kill -s SIGCONT 37497
```
```bash
kill -s SIGKILL 37497
```



jomikk@fedora:postgrespro.ru$ ss -xlp | grep .s.PGSQL
u_str LISTEN 0      200                                                        /tmp/.s.PGSQL.52011 2127603            * 0    users:(("postgres",pid=206250,fd=8))                                   
jomikk@fedora:postgrespro.ru$ ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/'
206250
jomikk@fedora:postgrespro.ru$ # ok - crash_info
jomikk@fedora:postgrespro.ru$ date && kill -s SIGABRT 206250
Mon Sep 22 12:06:46 PM MSK 2025
jomikk@fedora:postgrespro.ru$ echo ; while :; do test $(ss -xlp | grep .s.PGSQL.52011 | sed 's/.*pid=\([0-9]*\).*/\1/') || (date; echo 'text 1' ); done

Mon Sep 22 12:06:49 PM MSK 2025
text 1
Mon Sep 22 12:06:49 PM MSK 2025
text 1
Mon Sep 22 12:06:49 PM MSK 2025
text 1
Mon Sep 22 12:06:49 PM MSK 2025
text 1
Mon Sep 22 12:06:49 PM MSK 2025
text 1


12668