## Debug build

#### PostgresPro

```bash
export task=~/pgpro  repo=.  up=origin/14980-ent-master  port=54321

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${repo} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${repo}
  
  cd ${repo} && (
    echo "repo pwd : $(pwd)"
    # git fetch --all
    # git clean -dfxq
    # git reset --hard
    # git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    mkdir -p build
    cd build && (
      echo "build pwd : $(pwd)"
      echo "configure ... "
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
        --enable-debug --enable-tap-tests --enable-cassert \
        --prefix=$(pwd)/install --with-pgport=${port} \
        --quiet
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
      #   --enable-debug --enable-tap-tests --enable-cassert \
      #   --without-readline --without-zlib --without-icu \
      #   --prefix=$(pwd)/install --with-pgport=${port} \
      #   --quiet
      
      test -d ./build && (echo "rm -rf ./build" && rm -rf ./build)
            
      echo "install ... "
      make -sj$(nproc) install-world-bin
      
      cd install && (
        echo "install pwd : $(pwd)"
        # test -d ./data && (echo "rm -rf ./data" && rm -rf ./data)
        
        ./bin/initdb -D ./data -k
   
        export log=./data/postgresql.logfile
        export conf=./data/postgresql.conf

        ./bin/pg_ctl start -D ./data -l ${log}
        ./bin/psql --pset=pager=off \
                    -d "postgres" \
                    -c "select pg_backend_pid(), version();"
        # Не останавливаем для проведения installcheck
        # ./bin/pg_ctl stop -D ./data
      )
      cd ..
      echo "installcheck .. "
      make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
# coredumpctl list | grep $(date +%Y-%m-%d)
```

#### Vanilla

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~  repo=vanilla  up=origin/master  port=55555

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${repo} || git clone git@github.com:postgres/postgres.git ${repo}
  
  cd ${repo} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    
    # Если удалить build - репозиторий будет сброшен и переключен на указанную ветку.
    test -d ./build || git clean -dfxq
    test -d ./build || git reset --hard
    test -d ./build || git checkout -f ${up}
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    # git --no-pager tag | grep 'REL_18'
    
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install \
          --prefix=$(pwd)/install --with-pgport=${port} \
          --quiet
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --prefix=$(pwd)/install --with-pgport=${port} \
        #   --quiet
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          test -d ./data || ./bin/initdb -D ./data -k
   
          export log=./data/postgresql.logfile
          export conf=./data/postgresql.conf

          ./bin/pg_ctl start -D ./data -l ${log}
          ./bin/psql --pset=pager=off \
                     -d "postgres" \
                     -c "select pg_backend_pid(), version();"
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
      ) 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-19
```

#### Build by CLion.

```text
Build by CLion.

1. File > Open and selected folder [build] into postgres
2. Then open window and need do action - Clean project (created background task - updating includes)
3. Tools > Makefile > Change Project root and selected folder [postgres] up one level. Yes done - navigate to code
4. Build > Build Project and wait compile project
5. Build > Build Install and wait install to folder set by configuration step, which definition by option --prefix.
```

```bash
export task=~  repo=vanilla  patch=${notes}/new-search-bound-by-14980.patch

cd ${task}/${repo} && (

  git apply --check ${patch} \
      && (git apply  ${patch} && echo "[Ok] git apply patch: ${patch}" ) || echo "[No] git apply patch: ${patch}"
)
cd -
```

## Правила оформления.

#### Тема письма (Subject)

Тема должна четко идентифицировать этап работы и тип контента.

Обсуждение без патча: Просто заголовок идеи.
> Пример: "Potential memory leak in logical decoding of subtransactions"

Предложение патча (RFC): Префикс [PATCH]. Если версий несколько — vN.
> Пример: [PATCH v1] Add pg_stat_statements info for utility commands

Готовый патч с коммит-фестом: Обязателен префикс [PATCH] и ссылка на запись в CommitFest.
> Примар: [PATCH] CF 2024-07: Implement waiting for parallel apply workers

#### Формат вложения патча (.patch)

Патч прикрепляется к письму как вложение, а не вставляется в тело письма (исключение: маленький однострочный патч).

Имя файла: Строчные буквы, дефис вместо подчеркивания (пример: v2-0001-Add-wait-events-for-slru.patch).

Содержимое файла:
```bash
git diff --patch --no-prefix master > my_feature.patch

git diff --patch --no-prefix > ${notes}/.patch

git diff --patch --no-prefix > ${notes}/poc-partition-by-range-v1.patch

git diff --patch --no-prefix > ${notes}/Hackers-0001-partition-by-range-scratch.patch
```


## Letter PoC

PoC - Proof of concept

#### Subject by RU 

[PATCH v1] PoC 

#### Subject by EN

[PATCH v1] Partition by range with partition key of k columns

#### Body by RU:

Hackers, Hi!

При выполнении sql скрипта обнаружили (наблюдается) странное поведение - одна из секций не может быть создана.

```sql
drop table if exists grid2 cascade;

create table grid2(x bigint, y bigint) partition by range (x,y);

create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);
-- 
create table g2_part5 partition of grid2 for values from (5,15) to (13,17);
-- [42P17] ERROR: partition "g2_part5" would overlap partition "g2_part1"
```

Почему так? Если посмотреть взаимное расположение диапазонов каждого ключа секционирования
одной таблицы друг относительно друга на плоскости, не видно препятствий создать последнюю секцию
в приведенном sql скрипте.

Проиллюстрируем описанное python скриптом:

```python
import matplotlib.pyplot as plt
import matplotlib.patches as patches

fig, ax = plt.subplots()

def key(point, radius=0.1, color='red', ax=ax):
    circle = patches.Circle(point, radius=radius, color=color, alpha=1)
    ax.add_patch(circle)
    return

def range(lower, upper, label='', facecolor='blue', edgecolor='red', alpha=0.5, ax=ax):
    x1, y1 = lower
    x2, y2 = upper

    x_min, y_min = (min(x1, x2), min(y1, y2))
    width, height  = (abs(x2 - x1), abs(y2 - y1))

    rectangle = patches.Rectangle(
        (x_min, y_min), width, height,
        facecolor=facecolor, edgecolor=edgecolor, alpha=alpha
    )

    ax.add_patch(rectangle)

    if label:
        text_x, text_y = (x_min, y_min)
        ax.text(text_x, text_y, label, fontsize=8, color='white', ha='left', va='bottom')

    return rectangle

# Range. ------------------------------
range( (1, 3, ), (7, 11, ), 'g2_part1')
range( (7, 11, ), (13, 15, ), 'g2_part2')
range( (13, 15, ), (15, 17, ), 'g2_part3')
range( (15, 17, ), (19, 21, ), 'g2_part4')
range( (5, 15, ), (13, 17, ), 'g2_part5', 'black')

# Show. -------------------------------
plt.xlim(0, 25)
plt.ylim(0, 25)
plt.gca().set_aspect('equal')
plt.grid(True, alpha=0.3)
plt.show()
```

Кажется, текущее затруднение с созданием секции, вызвано обобщением реализованного в коде алгоритма логарифмического поиска 
для случая ключа секционирования с одним атрибутом на случай n - атрибутного ключа с n > 1. Проблема состоит в том, 
что для выбора применяется подход - значение левее или правее, но этот подход работает только в случае n = 1 
и не работает при n = 2 так как появляются понятия выше и ниже, в случае n = 3 добавляются ближе и дальше 
и так далее т.е. количество степеней свободы увеличивается с ростом n.

Давайте порассуждаем:

Пусть, задана секционированная по диапазону таблица с ключом секционирования из n - атрибутов. 
Будем считать значения `from` и `to` ключа секционирования из предложения `for values` точками главной диагонали
n - мерного параллелепипеда допустимых значений ключа некоторой секции. 
Конечно наше множество конечно, но такой взгляд на ключ секционирования, дает нам возможность 
воспользоваться фактом многомерной геометрии: 

Пусть первый параллелепипед задан точками главной диагонали
A = (a_1, a_2, ..., a_n) и A' = (a_1', a_2', ..., a_n'), где a_i < a_i' для всех i
и второй параллелепипед задан точками главной диагонали 
B = (b_1, b_2, ..., b_n) и B' = (b_1', b_2', ..., b_n'), где b_i < b_i' для всех i.

В этом случае справедлива теорема (утверждение):

Два параллелепипеда не пересекаются тогда и только тогда, когда существует хотя бы одна координата k (от 1 до n),
для которой интервалы проекций на эту ось не пересекаются, то есть пересечение [a_k, a_k'] и [b_k, b_k'] пустое множество
или это равносильно выполнению условия для одного из k: (a_k' < b_k) OR (b_k' < a_k)

Другими словами этот факт устанавливает: во-первых, когда две фигуры не пересекаются и они разделены гиперплоскостью x_k = const,
а во-вторых необходимое и достаточное условие пересечения фигур при условии пересечение всех проекций, последнее 
остается справедливым для параллелепипеда в виде точки и может определять принадлежность нового ключа некоторой секции.

Предлагаемый мной экспериментальный патч (partition-by-range-v1.patch), вносит в исходный код необходимые правки,
чтобы секция из примера могла быть создана. 

Кроме того алгоритм определения секции нового ключа при операции `insert` в текущей реализации еще более загадочен,
в моем патче это исправляется.

В предлагаемом патче захардкожено запись в `output` напрямую через `fprintf`, это позволяет 
после каждой операции получить простой текст существущих и добавляемых диапазонов для 
иллюстрирующего скрипта на python.

На операциях `update` и `delete` пока, будет получен segmentation fauld.

В моих планах доработать патч в два этапа:
1. Реализовать алгоритмы в описанном понимании значений ключа секционирования.
2. Провести оптимизацию по производительности используя 1 как эталон.

Хочется услышать ваше мнение, уважаемые hackers!




## Description of the issue.

Инфо:

> Implement table partitioning.
> [2016-12-07 18:20:01] Re: [COMMITTERS] pgsql: Implement table partitioning.
> Thread: https://www.postgresql.org/message-id/flat/20161208191122.GF23417%40tamriel.snowman.net#f889fd1f615ca1d6079a4356b6247d3c




При создании секций (create table <**table_name**> partition of <**parent_table**>) секционированной таблиц
со стратегией секционирования по диапазонам, ключ секционирования может включать несколько столбцов (атрибутов)
или выражений (до 32, этот предел можно изменить при сборке Postgres Pro, константа PARTITION_MAX_KEYS).

Множество значений атрибутов ключа секционирования одной секции, будем называть областью значений ключа (секции),
которая (область) в k-мерном пространстве (всех возможных) значений k-атрибутов представляет собой k-мерный параллелепипед.

Ожидаемым условием создания секции является отсутствие пересечений областей значений ключа всех секций
в секционируемой таблице.

Рассмотрим пример секционированной таблиц и ключом секционирования с двумя атрибутами:

```sql
drop table if exists grid2 cascade;

create table grid2(x bigint, y bigint) partition by range (x,y);

create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);
```

Создание секции с диапазоном ключа секционирования для секции от (5,15) до (13,17), обнаруживает ошибку.

```sql
create table g2_part5 partition of grid2 for values from (5,15) to (13,17);
-- [42P17] ERROR: partition "g2_part5" would overlap partition "g2_part1"
```

Если, считать, что границы диапазона значений ключа секционирования это
точки главной диагонали соответствующего многомерного параллелепипеда пространства значений атрибутов.
То иллюстрация с помощью python скрипта, иллюстрирует отсутствие каких либо пересечений указанных
областей значений атрибутов ключа.

```bash
python /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/Task-PGPRO-14980.py
```

Анализ показал что проблема состоит в том, что для выбора применяется подход - значение которое левее или правее,
но этот подход работает только в случае k = 1 и не работает уже при k = 2 так как появляются понятия выше и ниже,
и далее, количество степеней свободы увеличивается с ростом k.

Основная правка в
```c++
/* /src/backend/partitioning/partbounds.c:3714 */
static int
partition_range_bsearch(int partnatts, FmgrInfo *partsupfunc,
						Oid *partcollation,
						PartitionBoundInfo boundinfo,
						PartitionRangeBound *probe, PartitionRangeBound *upper,
						int32 *cmpval)

```

Основной алгоритм:
Для того чтобы два n-мерных параллелепипеда (в условии — куба, то есть все стороны равны,
но в общем случае — параллелепипеды, заданные диагональю) не пересекались, нужно проверить условие разделения по одной из координатных осей.

Пусть первый параллелепипед задан точками A = (a_1, a_2, ..., a_n) и A' = (a_1', a_2', ..., a_n') , где a_i < a_i' для всех i .
Второй параллелепипед задан точками B = (b_1, b_2, ..., b_n) и B' = (b_1', b_2', ..., b_n') , где b_i < b_i' для всех i .

Критерий непересечения

Два параллелепипеда не пересекаются тогда и только тогда, когда существует хотя бы одна координата k (от 1 до n ),
для которой интервалы проекций на эту ось не пересекаются, то есть:

[a_k, a_k'] \cap [b_k, b_k'] = \varnothing

Это равносильно:

a_k' < b_k \quad \text{или} \quad b_k' < a_k

Пояснение

· Если для какой-то координатной оси проекции двух фигур не пересекаются,
то сами фигуры не могут пересекаться — они разделены гиперплоскостью x_k = \text{const} .
· В n -мерном пространстве пересечение всех проекций — необходимое и достаточное условие пересечения
для осно-ориентированных параллелепипедов (выпуклых, с гранями, параллельными координатным гиперплоскостям).


Проблема существующего алгоритма смешение реализации алгоритма и оптимизации,
надо сначала реализовать алгоритм с заведомым оверхедом,
а потом сделать оптимизацию используя первый как тест результата второго.

После правки диапазон создает, но неверная организация массива значений областей ключа
порождает новые ошибки.

Надо исправлять способ организации значений в partdesc->boundinfo, место:

```c++
static PartitionDesc
RelationBuildPartitionDesc(Relation rel, bool omit_detached)
{
...
	/*
	 * Create PartitionBoundInfo and mapping, working in the caller's context.
	 * This could fail, but we haven't done any damage if so.
	 */
	if (nparts > 0)
//build/pgpro/src/backend/partitioning/partdesc.c:316
		boundinfo = partition_bounds_create(boundspecs, nparts, key, &mapping);
...
//build/pgpro/src/backend/partitioning/partdesc.c:346
		partdesc->boundinfo = partition_bounds_copy(boundinfo, key);



```

Самый простой вариант - задать каждый диапазон отдельно такой что boundinfo->indexes[d] == -1 для значения из `from`
и номер секции в indexes[d+1] из `to` предложения `for values` из `create table <**table_name**> partition of <**parent_table**>`

Проделав эту работу и зафиксировав в патче:

```bash
git diff > /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/new-search-bound-by-14980.patch
```

Теперь выполнение кода дает:

```sql
select pg_backend_pid() as pid, version() as ver;

drop table if exists grid2 cascade;

create table grid2(x bigint, y bigint) partition by range (x,y);

-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);


-- two dim range, err
create table g2_part5 partition of grid2 for values from (5,15) to (13,17); -- ошибка на старом алгоритме, но диапазон подходящий
create table g2_part8 partition of grid2 for values from (9, 2) to (19, 7); -- ошибка на старом алгоритме, но диапазон подходящий
create table g2_part9 partition of grid2 for values from (8, 7) to (12, 10); -- ошибка на старом алгоритме, но диапазон подходящий

create table g2_part6 partition of grid2 for values from (6,10) to (13,17); -- ошибка на g2_part1
create table g2_part7 partition of grid2 for values from (8,12) to (13,17); -- ошибка на g2_part2


```

То иллюстрация с помощью python скрипта, иллюстрирует отсутствие каких либо пересечений указанных
областей значений атрибутов ключа.

```bash
python /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/Task-PGPRO-14980.py
```

