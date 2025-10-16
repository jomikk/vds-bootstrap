
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task - PGPRO-7219

Снять ограничение 2^53 на максимальный размер 64-битного GUC:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-7219),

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
pgpro-git
  go-git
#    BRANCH='7219-REL16-test'
#    git log origin/${BRANCH} -n 20 --pretty=format:"%H %ad %an: %s" --date=iso
    count=15    
    for branch in '7219-REL16-test' '7219-ent-16-squash' '7219-ent-16'; do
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
* 7219-REL16-test

1:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/71863c536cde5bfd9c3932e86ea9e4528e927d95

* 7219-ent-16-squash

2:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/36bd2ed9a8bc80d54e0f4abbdb0bd2f66f31bbad

* 7219-ent-16

- 2025-05-15 12:00:51 
3:ttps://git.postgrespro.ru/pgpro-dev/postgrespro/commit/d92026c5867ba31b14f6c249ba3ef3decb7146bb

- 2025-04-03 11:33:17
4:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/8d9b503bc9e2f3e5d4526a0d37768557325dfdd4

- 2025-03-31 14:50:55
5:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/fde8dc41198bb8719b0efa1be1c4619d2490c96b

EOF
```

```bash
pgpro-git
  go-git
    cat > .patches << EOF
/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
EOF
```


## Tests


```bash
pgpro-git; go-git; copy-mk
  
up-node COMMIT=1 NODE=test-16 PORT=52001 PATCH=1
up-node COMMIT=2 NODE=squash  PORT=52002 PATCH=1
up-node COMMIT=3 NODE=ent-16  PORT=52003 PATCH=1
 
#  go-node если последнее действие было создание другой ноды и надо перейти 
go-node COMMIT=1 NODE=test-16  && do-node prefix stop delete all check #contrib check-world
go-node COMMIT=2 NODE=squash   && do-node prefix stop delete all check #contrib check-world
go-node COMMIT=3 NODE=ent-16   && do-node prefix stop delete all check #contrib check-world

echo '> jomik'
```


```bash
pgpro-git; go-git; copy-mk
  
up-node COMMIT=1 NODE=test-16 PORT=52001 PATCH=1 
do-node prefix stop delete all check install init start status

up-node COMMIT=2 NODE=squash  PORT=52002 PATCH=1
do-node prefix stop delete all check install init start status

up-node COMMIT=3 NODE=ent-16  PORT=52003 PATCH=1
do-node prefix stop delete all check install init start status

echo '> jomik'
```


```bash
pgpro-git; go-git; copy-mk

  go-node commit COMMIT=1 NODE=test-16
# go-node commit COMMIT=5 NODE=ent-16-2025-04-03 

do-node stop start psql-x COMMAND="select version(); \
                                  show huge_page_size; \
                                  select * from pg_settings where name = 'huge_page_size';" 

tail ../Server/bin/postgres.log
```

```bash
pgpro-git; go-git; copy-mk

  go-node commit COMMIT=1 NODE=test-16
# go-node commit COMMIT=5 NODE=ent-16-2025-04-03 

do-node item-conf ITEM="huge_page_size = 2097151.998"
# do-node item-conf ITEM='huge_page_size = 4095.7987'

do-node stop start psql-x COMMAND="select version(); \
                                  show huge_page_size; \
                                  select * from pg_settings where name = 'huge_page_size';" 

tail ../Server/bin/postgres.log
```


```bash
pgpro-git; go-git; copy-mk
  
up-node COMMIT=1 NODE=test-16-tap PORT=52005 PATCH=1 CONFIGURE_PARAMS='--enable-tap-tests'
do-node prefix stop delete all check install init start status 

echo '> jomik'
```


```bash
pgpro-git; go-git; copy-mk
  
go-node commit COMMIT=1 NODE=test-16-tap

do-make check PG_TEST_EXTRA=gucs -C src/test/gucs
  
echo '> jomik'
```


```bash
pgpro-git && go-git && copy-mk && go-node commit COMMIT=1 NODE=test-162-not
```



```bash
pgpro-git; go-git; copy-mk; do-git mkdir-node
```






This check:
```c++
/*
* GUC check_hook for huge_page_size
  */
  bool
  check_huge_page_size(int64 *newval, void **extra, GucSource source)
  {
  if (*newval != 0)
  {
  GUC_check_errdetail("huge_page_size must be 0 on this platform.");
  return false;
  }
  return true;
  }


```


```text
Антон Мельников добавил(а) комментарий - 26 мар 2025 13:12
1) перенести изменения в существующую функцию parse_int64(), а отдельную функцию не делать.
2) одну из существующих GUC переменных, позволяющую указывать единицы измерения, сделать 64-битной и использовать ее для тестов.

huge_page_size — параметр, который определяет использование больших страниц памяти (Huge Pages) в различных системах, включая PostgreSQL
```




```text
Дарья Шанина добавил(а) комментарий - 25 мар 2025 14:37
Антон Мельников ,

отдельную ветку сдеала;
коммит теперь один, лишнее убрала;
тесты прошли.

Вопрос - какие тесты прошли?
Если встать на начало доработок на ветке 
и сделать - 
make all check contrib check-world
получаем провал на check-world

# +++ isolation check in src/test/modules/brin +++
# using temp instance on port 61704 with PID 190291
not ok 1     - summarization-and-inprogress-insertion       18 ms
# (test process exited with exit code 1)
1..1
# 1 of 1 tests failed.


```





