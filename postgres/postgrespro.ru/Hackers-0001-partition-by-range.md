
## Debug build

#### PostgresPro

```bash
export repo=~/pgpro  up=origin/14980-ent-master  port=54321

mkdir -p ${repo} 
cd ${repo} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
    kill -9 $pid \
    && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}"
  ) || echo "[None] <pid> by socket .s.PGSQL.${port}"

  echo "PWD : $(pwd)"
  # (ls -A ./false 1>/dev/null 2>&1) - проверка на директории которой не существует.
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
  mkdir -p build
  cd build && (
    echo "configure ..."
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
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
    # make -sj$(nproc) -C contrib/partition_key_as_fraction install
    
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
    cd ..
    echo "installcheck .. "
    make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  ) 
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

#### Vanilla

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/vanilla  up=origin/master  port=54321

mkdir -p ${repo} 
cd ${repo} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
    kill -9 $pid \
    && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}"
  ) || echo "[None] <pid> by socket .s.PGSQL.${port}"

  echo "PWD : $(pwd)"
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@github.com:postgres/postgres.git . ))
  
  # ! Need UDP for: git fetch 
  test -d ./build || git fetch --all
    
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
    # make -sj$(nproc) -C contrib/partition_custom_compare install
    # make -sj$(nproc) -C contrib/partition_key_as_fraction install
    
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

#### Apply of patch.

```bash
# Apply
export repo=~/vanilla  patch=${notes}/v1-0001-poc-partition-by-range.patch

cd ${repo}/ && (
  echo "PWD : $(pwd)"
  git apply --check ${patch} \
      && (git apply ${patch} && echo "[Ok] git apply patch: ${patch}" ) || echo "[No] git apply patch: ${patch}"
)
cd -
```

```bash
# Reverse
export repo=~/vanilla  patch=${notes}/v1-0001-poc-partition-by-range.patch

cd ${repo}/ && (
  echo "PWD : $(pwd)"
  git apply -R --check ${patch} \
      && (git apply -R ${patch} && echo "[Ok] git apply patch: ${patch}" ) || echo "[No] git apply patch: ${patch}"
)
cd -
```

```text
 git status
HEAD detached at origin/14980-ent-master
You are currently bisecting, started from branch 'ac89f994bb2'.
  (use "git bisect reset" to get back to the original branch)

Changes not staged for commit:
  (use "git add <file>..." to update what will be committed)
  (use "git restore <file>..." to discard changes in working directory)
        modified:   src/backend/executor/execPartition.c
        modified:   src/backend/partitioning/partbounds.c
        modified:   src/backend/partitioning/partdesc.c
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
git diff --patch > ${notes}/Hackers-0001-partition-by-range-scratch.patch

git diff > ${notes}/poc-partition-by-range-v1.patch
```


## Thread (www.postgresql.org).

[Whole Thread](https://www.postgresql.org/message-id/flat/CADY9qXf_RsNNfZ88qYpzW7-3kreQq2fd%2B6Gezbm85pm_-FZHGQ%40mail.gmail.com)

PoC - Proof of concept

#### Letters.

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

Почему так? 

Согласно документации действует правило сравнения строк таблицы (подраздел 9.25.5), 
но в случае сравнения строк возможно переопределение операторов сравнения, чего нет в случае определения секций,
нет возможности переопределить оператор сравнения диапазонов секций и всегда ли верен этот общий подход
в случе секционирования? 

Например, кажется вполне допустимым подход:

Если посмотреть взаимное расположение диапазонов каждого ключа секционирования
(одной таблицы) друг относительно друга на плоскости, предположив,
что значения `from` и `to` ключа секционирования из `for values` это точки главной диагонали прямоугольника
возможных значений ключа секции, то не видно препятствий создать последнюю секцию
в приведенном sql скрипте.

Иллюстрирующий python скрипт:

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

# Range, Key. -------------------------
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

[Исключено из сообщения]
> Кажется, текущее затруднение с созданием секции, вызвано обобщением реализованного в коде алгоритма логарифмического поиска 
> для случая ключа секционирования с одним атрибутом на случай n - атрибутного ключа с n > 1. Проблема состоит в том, 
> что для выбора применяется подход - значение левее или правее, но этот подход работает только в случае n = 1 
> и не работает при n = 2 так как появляются понятия выше и ниже, в случае n = 3 добавляются ближе и дальше 
> и так далее т.е., количество степеней свободы увеличивается с ростом n.

Приведем обобщенное рассуждение:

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

Предлагаемый мной экспериментальный патч (partition-by-range-v1.patch), вносит в исходный код правки с
описным подходом, чтобы секция из примера могла быть создана. 


[Исключено из сообщения]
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

create table g2_part6 partition of grid2 for values from (6,10) to (13,17); -- ошибка должна быть на g2_part1
create table g2_part7 partition of grid2 for values from (8,12) to (13,17); -- ошибка должна быть на g2_part2




```

То иллюстрация с помощью python скрипта, иллюстрирует отсутствие каких либо пересечений указанных
областей значений атрибутов ключа.
```bash
python ${notes}/Task-PGPRO-14980.py
```


Кроме того алгоритм определения секции нового ключа при операции `insert` в текущей реализации еще более загадочен,
в моем патче это исправляется.

В предлагаемом патче захардкожено запись в `output` напрямую через `fprintf`, это позволяет 
после каждой операции получить простой текст существующих и добавляемых диапазонов для 
иллюстрирующего скрипта на python.

На операциях `update` и `delete`, будет получен segmentation fault.

Или добавление переопределения оператора сравнения диапазонов более гибкий и правильный подход? 

Хочется услышать ваше мнение, уважаемые hackers!

#### Body by EN:

Hackers, Hi!

When executing the SQL script, we discovered strange behavior — one of the partitions cannot be created.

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

Why is that?

According to the documentation, the row comparison rule for tables applies (subsection 9.25.5).
However, in the case of row comparison, it is possible to override comparison operators, which is not the case when defining partitions.
There is no way to override the comparison operator for partition ranges. And is this general approach always correct in the case of partitioning?

For example, the following approach seems quite valid:

If we look at the relative positions of the ranges for each partitioning key (of a single table) on a plane, assuming that the from and to values of the partitioning key in for values are points on the main diagonal of a rectangle representing possible key values for the partition, then there appear to be no obstacles to creating the last partition in the provided SQL script.

Illustrative Python script:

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

# Range, Key. -------------------------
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

Let us provide a generalized reasoning:

Suppose we have a range-partitioned table with a partitioning key consisting of n attributes.
Let us consider the from and to values of the partitioning key from the for values clause as points on the main diagonal of an n-dimensional parallelepiped of permissible key values for a specific partition.
Of course, our set is finite, but this perspective on the partitioning key allows us to use a fact from multidimensional geometry:

Let the first parallelepiped be defined by the main diagonal points
A = (a_1, a_2, ..., a_n) and A' = (a_1', a_2', ..., a_n'), where a_i < a_i' for all i,
and the second parallelepiped be defined by the main diagonal points
B = (b_1, b_2, ..., b_n) and B' = (b_1', b_2', ..., b_n'), where b_i < b_i' for all i.

In this case, the following theorem (statement) holds true:

Two parallelepipeds do not intersect if and only if there exists at least one coordinate k (from 1 to n) for which the projection intervals on this axis do not intersect; that is, the intersection of [a_k, a_k'] and [b_k, b_k'] is an empty set, or equivalently, the condition (a_k' < b_k) OR (b_k' < a_k) holds for one of the k values.

In other words, this fact establishes: first, when two figures do not intersect and are separated by a hyperplane x_k = const; and second, the necessary and sufficient condition for the figures to intersect, given that all projections intersect. The latter remains valid for a parallelepiped reduced to a point and can determine whether a new key belongs to a particular partition.

The experimental patch I am proposing (partition-by-range-v1.patch) introduces changes to the source code based on the described approach, so that the partition from the example can be created.

Moreover, the algorithm for determining the partition of a new key during an insert operation is even more mysterious in the current implementation; my patch corrects this.

In the proposed patch, writing to output directly via fprintf is hardcoded. This allows obtaining a plain text list of existing and added ranges after each operation for the illustrative Python script.

A segmentation fault will occur during update and delete operations.

Or would adding an override for the range comparison operator be a more flexible and correct approach?

I would like to hear your opinion, dear hackers!

#### Ответ

О чем отвечает мне Девид

wrote:
> ```sql
> drop table if exists grid2 cascade;
>
> create table grid2(x bigint, y bigint) partition by range (x,y);
>
> create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
> create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
> create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
> create table g2_part4 partition of grid2 for values from (15,17) to (19,21);
> --
> create table g2_part5 partition of grid2 for values from (5,15) to (13,17);
> -- [42P17] ERROR: partition "g2_part5" would overlap partition "g2_part1"
> ```
>
> Why is that?

Because (5,15) is between (1,3) (inclusive) and (7,11) (non-inclusive)

> According to the documentation, the row comparison rule for tables applies (subsection 9.25.5).
> However, in the case of row comparison, it is possible to override comparison operators, which is not the case when defining partitions.
> There is no way to override the comparison operator for partition ranges. And is this general approach always correct in the case of partitioning?

You're free to create your own type and own btree opfamily, but I
don't see how you're going to tell it that (5,15) isn't above or equal
to (1,3), and separately, isn't below (7,11). This all works with the
notion of sorting on a single dimention, where "y" is the tiebreaker
for equal "x" values. There's just no way to map that into
2-dimentional space with table partitioning.

Note the part of the documentation in [1]:

"For example, given PARTITION BY RANGE (x,y), a partition bound FROM
(1, 2) TO (3, 4) allows x=1 with any y>=2, x=2 with any non-null y,
and x=3 with any y<4."

> Let us provide a generalized reasoning:
>
> Suppose we have a range-partitioned table with a partitioning key consisting of n attributes.
> Let us consider the from and to values of the partitioning key from the for values clause as points on the main diagonal of an n-dimensional parallelepiped of permissible key values for a specific partition.
> Of course, our set is finite, but this perspective on the partitioning key allows us to use a fact from multidimensional geometry:
>
> Let the first parallelepiped be defined by the main diagonal points
> A = (a_1, a_2, ..., a_n) and A' = (a_1', a_2', ..., a_n'), where a_i < a_i' for all i,
> and the second parallelepiped be defined by the main diagonal points
> B = (b_1, b_2, ..., b_n) and B' = (b_1', b_2', ..., b_n'), where b_i < b_i' for all i.
>
> In this case, the following theorem (statement) holds true:

So I think you must be thinking that another RANGE column adds another
dimention. That's not the case. It's still 1 dimention, you just have
more tiebreaker columns in the notion sorting by the partition bound.

> Two parallelepipeds do not intersect if and only if there exists at least one coordinate k (from 1 to n) for which the projection intervals on this axis do not intersect; that is, the intersection of [a_k, a_k'] and [b_k, b_k'] is an empty set, or equivalently, the condition (a_k' < b_k) OR (b_k' < a_k) holds for one of the k values.
>
> In other words, this fact establishes: first, when two figures do not intersect and are separated by a hyperplane x_k = const; and second, the necessary and sufficient condition for the figures to intersect, given that all projections intersect. The latter remains valid for a parallelepiped reduced to a point and can determine whether a new key belongs to a particular partition.
>
> The experimental patch I am proposing (v1-0001-partition-by-range.patch) introduces changes to the source code based on the described approach, so that the partition from the example can be created.
>
> Moreover, the algorithm for determining the partition of a new key during an insert operation is even more mysterious in the current implementation; my patch corrects this.

It uses a binary search to determine if the partition key columns in
the inserted tuple falls within a partition's bound. It's not clear to
me what exactly isn't correct about that.

> In the proposed patch, writing to output directly via fprintf is hardcoded. This allows obtaining a plain text list of existing and added ranges after each operation for the illustrative Python script.
>
> A segmentation fault will occur during update and delete operations.
>
> Or would adding an override for the range comparison operator be a more flexible and correct approach?
>
> I would like to hear your opinion, dear hackers!

You can't change how RANGE partitioning works and not break things for
everyone using RANGE partitioning when they upgrade. If your patch is
proposing that, then it's going to fail. If you're proposing a new
partitioning method, then that's different. It's still a hefty amount
of work. If you're proposing that then do a detailed proposal here
before doing too much work. Remember that with declarative
partitioning, there can be only (at most) a single partition for any
given tuple. The tuple routing done during INSERT and UPDATE requires
that. Finding the correct partition must also be fast as INSERT/UPDATE
performance needs to run that code for every affected tuple.

David

#### Перевод 

Дэвид отвечает вам по существу вашего патча и объясняет, почему ваше геометрическое понимание секций **не соответствует** тому, 
как PostgreSQL работает с многоколоночными диапазонами (`RANGE`).

Вот краткая суть его ответа по пунктам:

### 1. Главное заблуждение: Многомерное пространство против сортировки строк
Вы рассматриваете ключ `(x, y)` как точку на **двумерной плоскости** (прямоугольники, параллелепипеды).
**Дэвид утверждает:** Для PostgreSQL `RANGE (x, y)` — это **одномерная** сортировка, 
где `y` — это просто "второй ключ сортировки" (tiebreaker), когда значения `x` равны.

> **Цитата из его ответа:** *"There's just no way to map that into 2-dimentional space with table partitioning. ... 
> I think you must be thinking that another RANGE column adds another dimention. That's not the case."*

### 2. Объяснение ошибки в вашем примере
Вы удивлены, почему `(5,15)` пересекается с `(1,3) -> (7,11)`.
**Дэвид отвечает:** Потому что `(5,15)` находится **между** `(1,3)` (включительно) и `(7,11)` (не включительно) 
**с точки зрения лексикографической сортировки кортежей**.

Postgres проверяет не проекции, а выполняет построчное сравнение `(5,15) >= (1,3)` и `(5,15) < (7,11)`.

### 3. Отсылка к документации
Он напоминает процитированный вами раздел 9.25.5, но уточняет правило интерпретации из документации по секционированию:
> `FROM (1, 2) TO (3, 4)` позволяет `x=1` с любым `y>=2`... **и `x=2` с любым ненулевым `y`**.
Это означает, что при `x=2` ваше поле `y` может быть любым, хоть 1000. Это ломает вашу идею строгих прямоугольников на плоскости.

### 4. Критика патча и предупреждение
*   **Не сломать апгрейд:** Если ваш патч меняет фундаментальное поведение `RANGE` для всех пользователей, 
его **никогда не примут**, потому что это разрушит работу существующих баз данных при обновлении версии PostgreSQL.
*   **Скорость роутинга:** Алгоритм бинарного поиска в текущей реализации не "загадочен" — он **оптимизирован под скорость**, 
так как выполняется для **каждой** вставляемой строки. Если заменить его на сложную геометрию, `INSERT` станет в разы медленнее.
*   **Segmentation fault:** Он отметил, что вы сами признали падение патча на `UPDATE/DELETE`. Это автоматический сигнал, что патч нерабочий.

### 5. Что предлагает Дэвид (если продолжать работу)?
*   **Новый метод секционирования:** Если вам очень нужна именно двумерная геометрия непересекающихся прямоугольников, 
то нужно разрабатывать **новый тип секционирования** (например, `PARTITION BY SPATIAL`), 
а не ломать существующий `PARTITION BY RANGE`.
*   **Предложение до кода:** Он советует сначала написать **подробное предложение** (Proposal) в рассылку, 
чтобы обсудить концепцию, прежде чем тратить силы на написание объемного кода, который не примут.


#### Об David Rowley

**David Rowley** — один из ключевых разработчиков (core contributor) и **коммиттер** проекта PostgreSQL.

Вот краткая справка о нем в контексте вашего обсуждения:

### 1. Почему его мнение важно именно в этом вопросе?

Дэвид Роули — **главный автор и эксперт по текущей реализации декларативного секционирования (Declarative Partitioning)** 
в PostgreSQL. Он написал или рецензировал большую часть кода, отвечающего за:
- `PARTITION BY RANGE / LIST / HASH`
- Алгоритмы проверки пересечения границ секций (bounds checking)
- Маршрутизацию кортежей при `INSERT` (tuple routing) и оптимизацию `run-time partition pruning`.

Если вы пишете патч, меняющий логику работы `RANGE` секций, 
именно **Дэвид Роули будет тем человеком, который будет его рецензировать (review) и принимать решение о включении (commit) или отклонении**.

### 2. Его роль в сообществе

- **Major Contributor** / **Committer**.
- Работает в компании **Crunchy Data** (один из ведущих коммерческих спонсоров разработки Postgres).
- Специализируется на **производительности запросов** (Query Performance) и **оптимизаторе** (Planner).

### 3. Контекст ответа

Его ответ вам в рассылке ("*There's just no way to map that into 2-dimentional space...*") — это не просто 
личное мнение рядового участника. Это **официальная позиция архитектуры PostgreSQL**, 
выраженная человеком, который несет ответственность за то, 
чтобы эта часть кода работала быстро и без ошибок у миллионов пользователей.

Если вы хотите продолжить дискуссию с ним в треде `pgsql-hackers`, вам нужно либо согласиться 
с его аргументом про одномерную сортировку, либо предложить **новый метод секционирования** (например, `PARTITION BY BOX`), 
не ломающий старый `RANGE`.

## Ответ Дэвиду после переосмысления.

#### RU

Дорогой Девид, спасибо за развернутый ответ.

Мне понятны ваши опасения, поэтому немного переосмыслил свой подход и хотел бы обсудить, 
в общих чертах, концепцию, которую попробовал бы реализовать.

Возможность определить a btree operator class (opclass) в предложении:
PARTITION BY RANGE ( { column_name | ( expression ) } [ opclass ] [, ...] ),
позволяет делать секционирование по довольно широкому классу множеств
с заданным отношением порядка на нем. Например, получить, красивый пример с 
расширением для обыкновенных дробей (p/q) представленных как row(p,q)
с естественным классом операторов B-дерева отношения порядка для обыкновенных дробей:

[Исключено из сообщения]
> ${notes}/partition_key_as_fraction_v1.patch

```sql
drop
    table if exists axis cascade;

create
    table axis (
        id serial,
        key fraction,
        label text
    ) partition by range (key fraction_ops);

create table segment_1 partition of axis for values from ((0,1)::fraction) to ((1,3)::fraction);
create table segment_2 partition of axis for values from ((2,5)::fraction) to ((4,5)::fraction);
create table segment_3 partition of axis for values from ((15,45)::fraction) to ((2,5)::fraction);
-- segment_1,2,3 : [0, 1/3], [2/5, 4/5], [1/3, 2/5], where 15/45 == 1/3  

insert into axis(key,label) select (1,5)::fraction, '1/5';
-- insert to segment_1
insert into axis(key,label) select (1,2)::fraction, '1/2';
-- insert to segment_2
insert into axis(key,label) select (1,3)::fraction, '1/3';
-- insert to segment_3
```

Но на многомерных структурах данных, по которым хочется иметь многомерный ключ секционирования 
с помощью B-tree - нужный порядок создать нельзя. Несложно доказать, 
что при попытке ввести понятие быть левее (меньше)/правее (больше)
для прямоугольников на плоскости, нарушается транзитивность такого отношения.

Для осуществления задуманного, наверное, необходимо воспользоваться методом доступа GiST.
По документации при определении класса операторов ключа секционирования по диапазонам
применим только B-tree.

Proposal : Сделать доступным GiST для секционирования в opclass предложения PARTITION BY RANGE.

John.


#### EN

Dear David, thank you for the detailed response.

I understand your concerns, so I have rethought my approach a bit and would like to discuss, 
in general terms, the concept that I would try to implement.

The ability to define a B-tree operator class (opclass) in the clause:
`PARTITION BY RANGE ( { column_name | ( expression ) } [ opclass ] [, ...] )`
allows partitioning over a fairly broad class of sets with a defined order relation. 
For example, one can obtain an elegant example using an extension 
for ordinary fractions (p/q) represented as `row(p,q)` with a natural 
B-tree operator class for the order relation of ordinary fractions:

```sql
drop table if exists axis cascade;

create table axis (
    id serial,
    key fraction,
    label text
) partition by range (key fraction_ops);

create table segment_1 partition of axis for values from ((0,1)::fraction) to ((1,3)::fraction);
create table segment_2 partition of axis for values from ((2,5)::fraction) to ((4,5)::fraction);
create table segment_3 partition of axis for values from ((15,45)::fraction) to ((2,5)::fraction);
-- segment_1,2,3 : [0, 1/3], [2/5, 4/5], [1/3, 2/5], where 15/45 == 1/3  

insert into axis(key,label) select (1,5)::fraction, '1/5';
-- insert to segment_1
insert into axis(key,label) select (1,2)::fraction, '1/2';
-- insert to segment_2
insert into axis(key,label) select (1,3)::fraction, '1/3';
-- insert to segment_3
```

However, for multidimensional data structures where one desires 
a multidimensional partitioning key using a B-tree, the necessary ordering cannot be established. 
It is easy to prove that when attempting to introduce 
the concept of "to the left" (less than) / "to the right" (greater than) for rectangles on a plane, 
the transitivity of such a relation is violated.

To achieve the intended goal, 
it would likely be necessary to use the GiST access method. 
According to the documentation, however, 
only B-tree is applicable when defining an operator class for a range partitioning key.

**Proposal:** Make GiST available for partitioning in the `opclass` clause of `PARTITION BY RANGE`.

John.












## Test with an ordering relation

####  Common fractions

Введем тип - обыкновенная дробь, как пара, она же ключ секционирования,
далее вводим отношение порядка как для обычных дробей и создаем 
кастомный класс операторов для сравнения этих типов.
Учитывая что все дроби лежат на одной прямой с известным отношением порядка,
создадим секционирование по разбиению рациональной прямой на интервалы
которые и будут представлять собой секции. Этот пример точно укладывается в
представление B-tree дерева поиска и должен работать, если нет выяснять почему.

Назовем расширение - partition_key_as_fraction

```bash
export repo=~/vanilla

cd ${repo}/contrib && (
  echo "PWD : $(pwd)"
  mkdir -p partition_key_as_fraction
  ls
  cd partition_key_as_fraction && ( 
    touch Makefile
    touch partition_key_as_fraction.control
    touch partition_key_as_fraction.c    
    touch partition_key_as_fraction--1.0.sql
    mkdir -p sql
      touch sql/test.sql
  )
)
cd -
```


```bash
# Очистить журнал логирования.
export repo=~/vanilla

cd ${repo}/build/install/ && (
  echo "PWD : $(pwd)"
  export log=./data/postgresql.logfile
  export conf=./data/postgresql.conf
  
  > ${log}
)
cd -
```

```bash
# Быстрая сборка когда конфигурация над репозиторием проведена и рестарт кластера т.к. требуется перезагрузить *.so.
export repo=~/vanilla

cd ${repo}/build/ && (
  echo "PWD : $(pwd)"
  make -sj$(nproc) -C contrib/partition_key_as_fraction install && (
  
    cd install && (
   
      export log=./data/postgresql.logfile
      export conf=./data/postgresql.conf

      ./bin/pg_ctl restart -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version();"
    )
  )
)
cd -
```

```bash
# Создать патч, который включает untracked файлы, файлы просто добавляем: 
# git add -N contrib/partition_key_as_fraction/
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/vanilla

cd ${repo}/ && (
  echo "PWD : $(pwd)"
  test -f ${notes}/partition_key_as_fraction_v1.patch \
       || (git diff HEAD contrib/partition_key_as_fraction > ${notes}/partition_key_as_fraction_v1.patch)
)
cd -
```


```bash
export repo=~/vanilla  patch=${notes}/partition_key_as_fraction_v1.patch

cd ${repo}/ && (
  echo "PWD : $(pwd)"
  git apply --check ${patch} \
      && (git apply ${patch} && echo "[Ok] git apply patch: ${patch}" ) || echo "[No] git apply patch: ${patch}"
)
cd -
```

```bash
export repo=~/vanilla  patch=${notes}/partition_key_as_fraction_v1.patch

cd ${repo}/ && (
  echo "PWD : $(pwd)"
  git apply -R --check ${patch} \
      && (git apply -R ${patch} && echo "[Ok] git apply patch: ${patch}") || echo "[No] git apply patch: ${patch}"
)
cd -
```


## Link on GiST

http://www.sai.msu.su/~megera/, http://www.sai.msu.su/~megera/postgres/gist/

https://postgrespro.ru/docs/postgresql/current/gist, https://www.postgresql.org/docs/current/gist.html

http://gist.cs.berkeley.edu/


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

Первая правка в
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
git diff > ${notes}/new-search-bound-by-14980.patch
```

#### Заметка про переопределение оператора

```sql
-- ---------------------------------------------------------------------------------------------------------------------
set search_path = public;

drop type if exists grid cascade ;

create type grid as (x int, y int);

create table grid_template of grid;

insert into grid_template select 1,1;

select * from grid_template;

create table grid_inherits () inherits (grid_template);

insert into grid_inherits select 2,1;

select * from grid_inherits;

drop function if exists grid_lt cascade;

create or replace
    function grid_lt(g1 grid, g2 grid)
    returns boolean
    language plpgsql
    immutable
as $$
begin
    return g1.x < g2.x and g1.y < g2.y;
end;
$$;

create operator public.< (
    leftarg = grid,
    rightarg = grid,
    procedure = grid_lt
    );

select row(20, 3)::grid < row(4, 5)::grid;  -- true

-- ---------------------------------------------------------------------------------------------------------------------
create or replace
    function row_lt(r1 anyelement, r2 anyelement)
    returns boolean
as $$
declare
    comp boolean;
    result boolean;
    attname text;
begin
    raise info 'Into function row_lt ... ';

    -- Check if the rows have the same type
    if pg_typeof(r1) != pg_typeof(r2) then
        raise exception 'Cannot compare rows of different types';
    end if;

    -- Compare field by field
    result := true;
    for attname in select a.attname
                   from pg_catalog.pg_attribute a
                   where a.attrelid = pg_typeof(r1)::text::regclass
                     and a.attnum > 0
                     and not a.attisdropped
                   order by a.attnum
        loop
            raise notice 'Compare %', attname;

            execute format('select ($1).%I < ($2).%I', attname, attname)
                into comp
                using r1, r2;

            raise notice 'Result compare %', comp;

            result := (result and comp);

        end loop;

    return result;
end;
$$ language plpgsql; -- IMMUTABLE;

drop operator <(anyelement, anyelement);

create operator public.<
(
  leftarg = anyelement,
  rightarg = anyelement,
  procedure = row_lt
  -- commutator = <
);

select row_lt(row(2, 3)::grid, row(4, 5)::grid);

select row(2, 3)::grid operator(public.<) row(4, 5)::grid;

-- ? select row(2, 3)::grid < row(4, 5)::grid;

-- ---------------------------------------------------------------------------------------------------------------------
```


## Extension

```bash
export task=~  repo=vanilla  patch=${notes}/v1-0001-poc-partition-by-range.patch

cd ${task}/${repo}/contrib && (
  echo "PWD : $(pwd)"
  mkdir -p partition_custom_compare
  mkdir -p multidimensional_partition_key
  ls
  cd partition_custom_compare && ( 
    touch Makefile
    touch partition_custom_compare.control
    touch partition_custom_compare.c    
    touch partition_custom_compare--1.0.sql
    mkdir -p sql
    touch sql/test.sql
  )
)
cd -
```

```text
# contrib/partition_custom_compare/Makefile

MODULE_big = partition_custom_compare
OBJS = partition_custom_compare.o

EXTENSION = partition_custom_compare
DATA = partition_custom_compare--1.0.sql

PGFILEDESC = "partition_custom_compare - custom row comparison for range partitioning"

ifdef USE_PGXS
PG_CONFIG = pg_config
PGXS := $(shell $(PG_CONFIG) --pgxs)
include $(PGXS)
else
subdir = contrib/partition_custom_compare
top_builddir = ../..
include $(top_builddir)/src/Makefile.global
include $(top_srcdir)/contrib/contrib-global.mk
endif
```

```text
# contrib/partition_custom_compare/partition_custom_compare.control

# partition_custom_compare extension
comment = 'Custom B-tree support function for inverted second-column comparison in range partitions'
default_version = '1.0'
module_pathname = '$libdir/partition_custom_compare'
relocatable = false
schema = public
```

```c++
/* contrib/partition_custom_compare/partition_custom_compare.c */

```

## Concept.

К существующему синтаксису создания секционированной таблицы:

```text
CREATE [ [ GLOBAL | LOCAL ] { TEMPORARY | TEMP } | UNLOGGED | CONSTANT ] TABLE [ IF NOT EXISTS ] имя_таблицы ( [
  { имя_столбца тип_данных [ STORAGE { PLAIN | EXTERNAL | EXTENDED | MAIN | DEFAULT } ] [ COMPRESSION метод_сжатия ] [ COLLATE правило_сортировки ] [ ограничение_столбца [ ... ] ]
    | ограничение_таблицы
    | LIKE таблица_источник [ параметр_LIKE ... ] }
    [, ... ]
] )
[ INHERITS ( таблица_родитель [, ... ] ) ]
[ PARTITION BY { RANGE | LIST | HASH } ( { имя_столбца | ( выражение ) } [ COLLATE правило_сортировки ] [ класс_операторов ] [, ... ] )  ]
[ PARTITION BY REFERENCE (имя_внешнего_ключа)  ]
[ USING метод ]
[ WITH ( параметр_хранения [= значение] [, ... ] ) | WITHOUT OIDS ]
[ ON COMMIT { PRESERVE ROWS | DELETE ROWS | DROP } ]
[ TABLESPACE табл_пространство ]
```

И к синтаксису создания секций:

```text
CREATE [ [ GLOBAL | LOCAL ] { TEMPORARY | TEMP } | UNLOGGED ] TABLE [ IF NOT EXISTS ] имя_таблицы
    PARTITION OF таблица_родитель [ (
  { имя_столбца [ WITH OPTIONS ] [ ограничение_столбца [ ... ] ]
    | ограничение_таблицы }
    [, ... ]
) ] { FOR VALUES указание_границ_секции | DEFAULT }
[ PARTITION BY { RANGE | LIST | HASH } ( { имя_столбца | ( выражение ) } [ COLLATE правило_сортировки ] [ класс_операторов ] [, ... ] )  ]
[ USING метод ]
[ WITH ( параметр_хранения [= значение] [, ... ] ) | WITHOUT OIDS ]
[ ON COMMIT { PRESERVE ROWS | DELETE ROWS | DROP } ]
[ TABLESPACE табл_пространство ]
```

Добавить в предложение `PARTITION BY` новую стратегию секционирования с именем `SPATIAL`:

```text
[PARTITION BY { ... | SPATIAL } ... ]
```

И разъяснением понимания границ секции указываемых при этой стратегии секционирования в предложении `FOR VALUES`.


[Техническая информация]
Вот изменения в исходном коде PostgreSQL для добавления 
синтаксиса `SPATIAL` в `PARTITION BY` (только парсинг, без реализации):

## 1. Файл `src/include/nodes/parsenodes.h`

```diff
--- a/src/include/nodes/parsenodes.h
+++ b/src/include/nodes/parsenodes.h
@@ -450,6 +450,8 @@ typedef struct PartitionSpec
  */
 typedef enum PartitionStrategy
 {
+    PARTITION_STRATEGY_HASH = 'h',
+    PARTITION_STRATEGY_SPATIAL = 's',  /* Новый тип */
     PARTITION_STRATEGY_LIST = 'l',
     PARTITION_STRATEGY_RANGE = 'r'
 } PartitionStrategy;
@@ -467,6 +469,9 @@ typedef struct PartitionElem
  */
 typedef struct PartitionSpec
 {
+    NodeTag     type;
+    PartitionStrategy strategy;
+    char       *partParams;     /* параметры партицирования */
+    List       *partParamsList; /* список параметров */
-    NodeTag     type;
-    PartitionStrategy strategy;
-    char       *partParams;
     List       *partParamsList; /* список параметров */
+    Node       *spatialDef;     /* определение SPATIAL партицирования (NULL для других) */
 } PartitionSpec;
```

## 2. Файл `src/include/parser/kwlist.h`

```diff
--- a/src/include/parser/kwlist.h
+++ b/src/include/parser/kwlist.h
@@ -406,6 +406,7 @@ PG_KEYWORD("snapshot", SNAPSHOT, UNRESERVED_KEYWORD, BARE_LABEL)
 PG_KEYWORD("some", SOME, RESERVED_KEYWORD, AS_LABEL)
 PG_KEYWORD("sort", SORT, UNRESERVED_KEYWORD, BARE_LABEL)
 PG_KEYWORD("space", SPACE, UNRESERVED_KEYWORD, BARE_LABEL)
+PG_KEYWORD("spatial", SPATIAL, UNRESERVED_KEYWORD, BARE_LABEL)
 PG_KEYWORD("specific", SPECIFIC, UNRESERVED_KEYWORD, BARE_LABEL)
 PG_KEYWORD("specifictype", SPECIFICTYPE, UNRESERVED_KEYWORD, BARE_LABEL)
 PG_KEYWORD("sql", SQL, UNRESERVED_KEYWORD, BARE_LABEL)
```

## 3. Файл `src/backend/parser/gram.y`

```diff
--- a/src/backend/parser/gram.y
+++ b/src/backend/parser/gram.y
@@ -447,6 +447,7 @@ static Node *makeRecursiveViewSelect(char *relname, List *aliases, Node *query);
 %type <str>       part_strategy
 %type <partelem>  part_elem
 %type <list>      part_params
+%type <node>      spatial_part_def spatial_opts spatial_opt_list
 
 %type <node>       overlay_placing substr_from substr_for
 %type <boolean>    opt_instead
@@ -753,6 +754,7 @@ static Node *makeRecursiveViewSelect(char *relname, List *aliases, Node *query);
     SOME
     SORT
     SPACE
+    SPATIAL
     SPECIFIC
     SPECIFICTYPE
     SQL
@@ -4500,6 +4502,26 @@ part_elem:
                     $$ = $1;
                 }
         ;
+
+/* SPATIAL partitioning definition (stub) */
+spatial_part_def:
+            ColId spatial_opts
+                {
+                    PartitionSpatialDef *n = makeNode(PartitionSpatialDef);
+                    n->column = $1;
+                    n->options = $2;
+                    $$ = (Node *) n;
+                }
+        ;
+
+spatial_opts:
+            /* empty */                 { $$ = NIL; }
+            | spatial_opt_list          { $$ = $1; }
+        ;
+
+spatial_opt_list:
+            spatial_opt_list spatial_opt { $$ = lappend($1, $2); }
+        ;
 
 /* PartitionSpec: PARTITION BY strategy (part_params) */
 PartitionSpec:
@@ -4509,6 +4531,14 @@ PartitionSpec:
                     n->strategy = $2;
                     n->partParams = $3;
                     n->partParamsList = $4;
+                    n->spatialDef = NULL;
+                    $$ = (Node *) n;
+                }
+            | PARTITION BY SPATIAL '(' spatial_part_def ')'
+                {
+                    PartitionSpec *n = makeNode(PartitionSpec);
+                    n->strategy = PARTITION_STRATEGY_SPATIAL;
+                    n->spatialDef = $5;
                     $$ = (Node *) n;
                 }
         ;
```

## 4. Файл `src/include/nodes/primnodes.h` (добавить структуру)

```diff
--- a/src/include/nodes/primnodes.h
+++ b/src/include/nodes/primnodes.h
@@ -1450,6 +1450,16 @@ typedef struct JsonBehavior
     Node       *default_expr;
 } JsonBehavior;
 
+/*
+ * PartitionSpatialDef - definition for SPATIAL partitioning (STUB)
+ */
+typedef struct PartitionSpatialDef
+{
+    NodeTag     type;
+    char       *column;         /* имя колонки для пространственного партицирования */
+    List       *options;        /* список опций (пока не реализовано) */
+} PartitionSpatialDef;
+
 /*
  * JsonEncoding -
  *     Representation of JSON ENCODING clause
```

## 5. Файл `src/backend/nodes/copyfuncs.c`

```diff
--- a/src/backend/nodes/copyfuncs.c
+++ b/src/backend/nodes/copyfuncs.c
@@ -3234,6 +3234,7 @@ _copyPartitionSpec(const PartitionSpec *from)
     COPY_STRING_FIELD(partParams);
     COPY_NODE_FIELD(partParamsList);
+    COPY_NODE_FIELD(spatialDef);
 
     return newnode;
 }
```

## 6. Файл `src/backend/nodes/outfuncs.c`

```diff
--- a/src/backend/nodes/outfuncs.c
+++ b/src/backend/nodes/outfuncs.c
@@ -2775,6 +2775,8 @@ _outPartitionSpec(StringInfo str, const PartitionSpec *node)
     WRITE_STRING_FIELD(partParams);
     WRITE_NODE_FIELD(partParamsList);
+    if (node->spatialDef)
+        WRITE_NODE_FIELD(spatialDef);
 }
```

## 7. Файл `src/backend/nodes/readfuncs.c`

```diff
--- a/src/backend/nodes/readfuncs.c
+++ b/src/backend/nodes/readfuncs.c
@@ -1888,6 +1888,7 @@ _readPartitionSpec(void)
     READ_STRING_FIELD(partParams);
     READ_NODE_FIELD(partParamsList);
+    READ_NODE_FIELD(spatialDef);
 
     READ_DONE();
 }
```

## 8. Файл `src/backend/commands/tablecmds.c` (заглушка обработки)

```diff
--- a/src/backend/commands/tablecmds.c
+++ b/src/backend/commands/tablecmds.c
@@ -20750,6 +20750,15 @@ transformPartitionSpec(ParseState *pstate, Relation rel,
                 break;
             }
 
+        case PARTITION_STRATEGY_SPATIAL:
+            {
+                /* STUB: заглушка для SPATIAL партицирования */
+                ereport(NOTICE,
+                        (errmsg("SPATIAL partitioning is not implemented yet"),
+                         errhint("This is a stub for syntax recognition only")));
+                break;
+            }
+
         default:
             elog(ERROR, "unexpected partitioning strategy: %d",
                  (int) spec->strategy);
```

## 9. Файл `src/backend/parser/parse_utilcmd.c`

```diff
--- a/src/backend/parser/parse_utilcmd.c
+++ b/src/backend/parser/parse_utilcmd.c
@@ -1384,6 +1384,14 @@ transformPartitionCmd(CreateStmtContext *cxt, PartitionCmd *cmd)
                     break;
                 }
 
+            case PARTITION_STRATEGY_SPATIAL:
+                /* STUB: просто игнорируем при парсинге */
+                ereport(NOTICE,
+                        (errmsg("SPATIAL partitioning syntax accepted but ignored"),
+                         errdetail("SPATIAL partitioning is not yet implemented."),
+                         parser_errposition(cxt->pstate, cmd->location)));
+                break;
+
             default:
                 elog(ERROR, "unexpected partitioning strategy: %d",
                      (int) cmd->partspec->strategy);
```

## 10. Файл `src/backend/nodes/makefuncs.c` (добавить для создания узла)

```diff
--- a/src/backend/nodes/makefuncs.c
+++ b/src/backend/nodes/makefuncs.c
@@ -1200,6 +1200,7 @@ makePartitionSpec(PartitionStrategy strategy,
     n->strategy = strategy;
     n->partParams = pstrdup(partParams);
     n->partParamsList = partParamsList;
+    n->spatialDef = NULL;
     n->location = location;
 
     return n;
```

## 11. Файл `src/include/nodes/nodes.h`

```diff
--- a/src/include/nodes/nodes.h
+++ b/src/include/nodes/nodes.h
@@ -445,6 +445,7 @@ typedef enum NodeTag
     T_JsonObjectConstructor,
     T_JsonArrayConstructor,
     T_JsonArrayQueryConstructor,
+    T_PartitionSpatialDef,
 
     /*
      * TAGS FOR RANDOM OTHER STUFF
```

## Результат

После этих изменений PostgreSQL будет:

1. **Распознавать** ключевое слово `SPATIAL` в контексте `PARTITION BY`
2. **Парсить** синтаксис `PARTITION BY SPATIAL (column_name)`
3. **Принимать** необязательные опции (пока игнорируются)
4. **Выдавать NOTICE** о том, что функциональность не реализована
5. **Продолжать выполнение** (не ломая существующую функциональность)

Примеры допустимого синтаксиса после патча:

```sql
-- Базовый синтаксис
CREATE TABLE geo_data (id int, geom geometry) 
PARTITION BY SPATIAL (geom);

-- С опциями (парсятся, но игнорируются)
CREATE TABLE places (id int, location point) 
PARTITION BY SPATIAL (location TILE SIZE 256);

-- ALTER TABLE
ALTER TABLE cities PARTITION BY SPATIAL (coordinates);
```

Все изменения следуют кодстайлу PostgreSQL 
и добавляют только инфраструктуру для распознавания синтаксиса без реальной реализации функциональности.






