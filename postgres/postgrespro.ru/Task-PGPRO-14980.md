
```bash
git checkout -f origin/14980-ent-master
```

## Debug build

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

## Description of the issue.

Предыстория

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

Рассмотрим пример секционированной таблиц и ключом секционирования из двух атрибутов:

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

Анализ показал что проблема состоит в том, что для выбора применяется подход которое значение левее или правее,
но этот подход работает только в случае k = 1 и не работает уже при k = 2 так как появляются понятия выше и ниже,
иначе количество степеней свободы увеличивается.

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

Теперь DML: Insert/Update/Delete

Например:
```sql
insert into grid2(x, y) select 3,6;

-- build/pgpro/src/backend/executor/execPartition.c:374
-- Основной поиск подходящей партиции в ExecFindPartitionExtended(...)
--   If this partitioned table has no partitions or no partition for these values, error out.
--   get_partition_for_tuple(dispatch, values, isnull
-- где:    
--   Datum		values[PARTITION_MAX_KEYS]; -- текущее значение полей ключа секционирования, по которым ищем подходящую секцию.
--   Во всех элементах с индексом большим чем количество аттрибутов ключа, лежит мусор.     
--   /*
--    * Maximum number of columns in a partition key
--    */
--   #define PARTITION_MAX_KEYS	32
```




Подход на CLione

CLion -> Run -> Attach to Process...
Test console do `select pg_backend_pid();` and choose process with pid by pg_backend_pid to attach.


```sql
/*
{PARTITIONBOUNDSPEC :strategy r :is_default false :modulus 0 :remainder 0 :listdatums <> :lowerdatums
(
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 1 0 0 0 0 0 0 0 ]}
  :location -1}
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 3 0 0 0 0 0 0 0 ]}
  :location -1}
) :upperdatums
(
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 5 0 0 0 0 0 0 0 ]}
  :location -1}
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 11 0 0 0 0 0 0 0 ]}
  :location -1}
) :location -1}
*/

select pt.oid ,     -- oid секционированной таблицы
       pt.relname,  -- имя секционированной таблицы
       p.partnatts, -- количество полей в ключе секционирования.
       pb.oid,      -- oid секции секционированной таблицы
       pb.relname,  -- имя секции
       pg_get_expr(pb.relpartbound, pb.oid) as partition_bound,
       pb.relpartbound,
       pg_get_partkeydef(pb.oid) as partition_key
from pg_partitioned_table p
         join pg_inherits i on i.inhparent = p.partrelid
         join pg_class pt on pt.oid = i.inhparent
         join pg_class pb on pb.oid = i.inhrelid
where pt.relname in ('grid1', 'grid2', 'grid3')
order by pt.oid;


-- check 46442 oid for rectangle1
create table rectangle1 partition of grid2 (check (x between 1 and 5 and y between 3 and 11)) for values from (1, 3) to (5, 11);

-- 1) Посмотреть когда успешно создается вторая партиция.  [1,5]x[3,11] vs [6,8]x[4,10]
-- Проверяет 6 < 8 -> 1 < 6 -> 5 < 6 и создает партицию ... что-то неправильное.
create table rectangle2 partition of grid2 (check (x between 6 and 8 and y between 4 and 10)) for values from (6, 4) to (8, 10);

-- 2) Когда ошибка в создании второй партиции из-за диапазона.
create table rectangle3 partition of grid2 (check (x between 6 and 8 and y between 4 and 10)) for values from (2, 6) to (4, 10);
-- [42P17] ERROR: partition "rectangle2" would overlap partition "rectangle1"
--   Position: 111

-- 2) Когда ошибка в создании второй партиции из-за диапазона. 
create table rectangle4 partition of grid2 (check (x between 6 and 8 and y between 4 and 10)) for values from (2, 6) to (4, 10);

```

Основное место — src/backend/partitioning/partbounds.c

Макрос для сравнения двух диапазонов значений.
```c
#define compare_range_bounds(partnatts, partsupfunc, partcollations, \
							 bound1, bound2) \
	(partition_rbound_cmp(partnatts, partsupfunc, partcollations, \
						  (bound1)->datums, (bound1)->kind, (bound1)->lower, \
						  bound2))
```

Функция partition_rbound_cmp() — ключевая для сравнения значений границ (build/pgpro/src/backend/partitioning/partbounds.c:3548)

Где - partsupfunc — это функции сравнения типов данных (например, btint4cmp для int4), а не пользовательские операторы.


в функции make_one_partition_rbound получает значение границ в виде массива 

*bound->datums @ 2 = {Datum [2]}
[0] = {Datum} 2
[1] = {Datum} 6
из
bound = {PartitionRangeBound *} 0x11892c98
index = {int} -1
datums = {Datum *} 0x11733ed0
*datums = {Datum} 2


    /*
       partition_rbound_cmp

	   (gdb) p *datums1@2
       $22 = {2, 6}

	   (gdb) p *b2->datums@2
       $12 = {4, 10}
     */


```c++
static int
partition_range_bsearch(int partnatts, FmgrInfo *partsupfunc,
						Oid *partcollation,
						PartitionBoundInfo boundinfo,
						PartitionRangeBound *probe, int32 *cmpval)
{
	int			lo,
				hi,
				mid;

	int n = boundinfo->ndatums;

	int i = 0;
	while (i<n) {
	   int cur_partnatts = 0;
	   while (cur_partnatts < partnatts) {
	   	printf("%d, ",boundinfo->datums[i][cur_partnatts]);
   		cur_partnatts++;
	   }
		printf("\n");
		i++;
	}


```

```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# elog(LOG, "[<Ctrl+Alt_Shift+C>:InitWalSender]: %d", 0);
# elog(LOG, "[src//backend//replication//walsender.c:356:InitWalSender]: %d", 0);
# ----------------------------------------------------------------------------------------------------------------------
task=~/pgpro  repo=.

cd ${task}/${repo}/build/ && 
(
  tokens=(
    'partprune.c:3557:get_matching_reference_bounds'
    'lsyscache.c:4042:get_index_attrs_info'
    
    'VALGRINDERROR'
  );
    
  logs=(
    'install/data/postgresql.logfile'
    'src/test/recovery/tmp_check/log/018_page_repair_failure_master.log'
    'src/test/recovery/tmp_check/log/018_page_repair_failure_standby.log'
  );
    
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd -
```


```c++
/* /src/backend/partitioning/partbounds.c:3714 */
static int
partition_range_bsearch(int partnatts, FmgrInfo *partsupfunc,
						Oid *partcollation,
						PartitionBoundInfo boundinfo,
						PartitionRangeBound *probe, PartitionRangeBound *upper,
						int32 *cmpval)
{
	int			lo,
				hi,
				mid;

    int offset = -1;
	int d, partattr;
	int32 cmpval1,
	      cmpval2;
	Datum *lower_datums,
	      *upper_datums;

	elog(LOG,"Enter : partition_range_bsearch, %d ",0);

	fprintf(stdout,"\nboundinfo->ndatums = %d need > 1, partnatts = %d\n", boundinfo->ndatums, partnatts);
	fflush(stdout);

	fprintf(stdout,"\nPartition by range : \n");

	partattr = 0;
	fprintf(stdout,"New, for values from (");
	while (partattr < partnatts) {
		fprintf(stdout, " %lu, ", probe->datums[partattr]);
		partattr++;

	}
	fprintf(stdout,")");

	partattr = 0;
	fprintf(stdout," to (");
	while (partattr < partnatts) {
		fprintf(stdout, " %lu, ", upper->datums[partattr]);
		partattr++;

	}
	fprintf(stdout,");\n");
	fflush(stdout);

	d = 0;
	while ( d < (boundinfo->ndatums - 1) ) {

        /* NOTE: if d == 0 then boundinfo->indexes[d] == -1 else if is error */
		lower_datums = boundinfo->indexes[d] == -1 ? boundinfo->datums[d] : upper_datums;
        upper_datums = boundinfo->datums[d+1];

		partattr = 0;
		fprintf(stdout,"Exists, for values from (");
		while (partattr < partnatts) {
			fprintf(stdout, " %lu, ", lower_datums[partattr]);
			partattr++;

		}
		fprintf(stdout,")");

		partattr = 0;
		fprintf(stdout," to (");
		while (partattr < partnatts) {
			fprintf(stdout, " %lu, ", upper_datums[partattr]);
			partattr++;

		}
		fprintf(stdout,");\n");
		fflush(stdout);

		d++;
	}

	d = 0;
	while ( d < boundinfo->ndatums ) {
		if ( (boundinfo->indexes[d] == -1) && (boundinfo->indexes[d+1] > -1) ) {

			/* NOTE: if d == 0 then boundinfo->indexes[d] == -1 else if is error */
			lower_datums = boundinfo->datums[d];
			upper_datums = boundinfo->datums[d+1];

			/*lower_datums = boundinfo->indexes[d] == -1 ? boundinfo->datums[d] : upper_datums;
			upper_datums = boundinfo->datums[d+1];*/

			partattr = 0;
			while (partattr < partnatts) {
				fprintf(stdout, "datums[%d][%d], indexes = %d", d, partattr, (int)boundinfo->indexes[d]);
				fflush(stdout);

				/* if upper_datums[partattr] < probe->datums[partattr] then -1 else if upper_datums[partattr] == probe->datums[partattr] then 0 else 1 */
				cmpval1 = DatumGetInt32(FunctionCall2Coll(&partsupfunc[partattr], partcollation[partattr],
														 upper_datums[partattr], probe->datums[partattr]));

				cmpval2 = DatumGetInt32(FunctionCall2Coll(&partsupfunc[partattr], partcollation[partattr],
														 upper->datums[partattr], lower_datums[partattr]));

				/* Пока неправда ищем наше условие непересечения параллелограммов ключа секцианирования */
				/* datums_lower[partattr], datums_upper[partattr] ;   probe->datums[partattr], upper->datums[partattr]; a,a'; b,b' -> a_k' < b_k \quad \text{или} \quad b_k' < a_k */
				fprintf(stdout, " : A(%lu, %lu), B(%lu, %lu)",  lower_datums[partattr], upper_datums[partattr], probe->datums[partattr], upper->datums[partattr]);
				fprintf(stdout, " : %lu < %lu : %d or %lu < %lu : %d, %d",
					upper_datums[partattr], probe->datums[partattr], cmpval1,
					upper->datums[partattr], lower_datums[partattr], cmpval2,
					partattr);
				fflush(stdout);

				if ( ( cmpval1 < 1 ) || ( cmpval2 < 1 ) ) {
					/* Диапазон (Range) партиции (с порядковым номером - d) проверку прошел - пересечений с диапазоном новой партиции нет,
					 * далее выход из цикла со значением partnatts++ */
					partattr = partnatts;
					fprintf(stdout, " : [CHECK OK].");
					fflush(stdout);
				}

				if ( (upper_datums[partattr] <= probe->datums[partattr])||(upper->datums[partattr] <= lower_datums[partattr]) ) {
					/* Диапазон (Range) партиции (с порядковым номером - d) проверку прошел - пересечений с диапазоном новой партиции нет,
					 * далее выход из цикла со значением partnatts++ */
					/*partattr = partnatts;*/
					fprintf(stdout, " : [check ok].");
					fflush(stdout);
				}

				partattr++;
				fprintf(stdout,"\n");
				fflush(stdout);
			}
			fprintf(stdout,"\n");
			fflush(stdout);

			if (partattr == partnatts) {
				/* Выполнение этого условия означает что в цикле while по partattr на всех проекциях значений есть пересечение диапазонов.
				 * Поэтому можно дальше не проверять диапазоны партиций
				 */
				fprintf(stdout,"Err, new ragen !!! indexes = %d \n", (int)boundinfo->indexes[d]);
				fflush(stdout);
				offset = d;
				d = boundinfo->ndatums + 3; /*нашли с кем пересекаемся далее искать не надо диапазон уже не годится */
			}
			d+=2;
		}
		else {
			d++;
		}
	}

	if ( d > (boundinfo->ndatums + 3) ) {
		fprintf(stdout,"ERROR : new ragen.\n");
		fflush(stdout);
	}
	else {
		/*offset = d;*/
		fprintf(stdout,"OK : new ragen.\n");
		fflush(stdout);
	}

	/* If you comment this out, the old algorithm will work.*/
    return offset;


```

Test

```sql
drop table if exists grid2 cascade;

create table grid2(x bigint, y bigint) partition by range (x,y);

-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);

-- two dim range, err
create table g2_part5 partition of grid2 for values from (5,15) to (13,17); -- но диапазон подходящий
create table g2_part5 partition of grid2 for values from (6,10) to (13,17); -- ошибка должна быть на g2_part1
create table g2_part5 partition of grid2 for values from (8,12) to (13,17); -- ошибка должна быть на g2_part2


-- build/pgpro/src/backend/executor/execPartition.c:374
-- Основной поиск подходящей партиции в ExecFindPartitionExtended(...) 
--   If this partitioned table has no partitions or no partition for these values, error out.
--   get_partition_for_tuple(dispatch, values, isnull
-- где:    
--   Datum		values[PARTITION_MAX_KEYS]; -- текущее значение полей ключа секционирования, по которым ищем подходящую секцию.
--   во всех элементах с индексом > количество аттрибутов ключа, лежит мусор.     
--   /*
--    * Maximum number of columns in a partition key
--    */
--   #define PARTITION_MAX_KEYS	32
                                                                            
insert into grid2(x, y) select 3,6;  
```

```bash
git diff > /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/new-search-bound-by-14980.patch
```


```sql
select pg_backend_pid() as pid, version() as ver;


drop table if exists grid1 cascade;
drop table if exists grid2 cascade;
drop table if exists grid3 cascade;

create table grid1(x bigint, y bigint) partition by range (x);
create table grid2(x bigint, y bigint) partition by range (x,y);
create table grid3(x bigint, y bigint, z bigint) partition by range (x,y,z);

-- one dim range, ok
create table g1_part1 partition of grid1 for values from (1) to (7);
create table g1_part2 partition of grid1 for values from (7) to (11);
-- one dim range, err
create table g1_part2 partition of grid1 for values from (2) to (4);
create table g1_part2 partition of grid1 for values from (4) to (8);
create table g1_part2 partition of grid1 for values from (4) to (12);
create table g1_part2 partition of grid1 for values from (8) to (10);
create table g1_part2 partition of grid1 for values from (8) to (12);

-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);
-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (9,13) to (15,17);
create table g2_part3 partition of grid2 for values from (15,17) to (19,21);
create table g2_part4 partition of grid2 for values from (23,21) to (29,27);
-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (9,13) to (15,17);
create table g2_part3 partition of grid2 for values from (17,19) to (21,23);
create table g2_part4 partition of grid2 for values from (23,25) to (29,27);

-- BASE TEST
-- two dim range, err
create table g2_part5 partition of grid2 for values from (5,15) to (13,17); -- на нашем теперь тру
create table g2_part5 partition of grid2 for values from (5,10) to (13,17); -- на нашем теперь сбой на 1 и это верно
create table g2_part5 partition of grid2 for values from (5,12) to (13,17); -- на нашем теперь сбой на 2 и это верно
```


```phthon

```




## Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/14980

export pg=ent-master

# export up=origin/14980-ent-master

# Fix for memory leakage (ExprContext)
export up='b29a79fa5560d09ca6ffae181ed88f1dcb36a7ee'


export port=5432

#export pg=ent-18
#export up=origin/14980-ent-18
#export port=5432

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    mkdir -p build
    cd build && (
      echo "configure ... "
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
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
      
      echo "install ... "
      make -sj$(nproc) install-world-bin
      
      cd install && (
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
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
export pg=ent-master

cd ~/task/14980/${pg}/build/install/ && (

  export log=./data/postgresql.logfile
  sed -nE '/LOG:  level: 6; ExprContext:/ {
           /ExprContext: 8192 total/d
           s/.*(202[0-9]-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3}).*ExprContext: ([0-9]+) total.*/\1,\2/p
          }' ${log} > ./data/graph-mem.txt
)
cd -

```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/build/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%Y-%m-%d), item : ${item}"
    make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1
    echo "sleep 10s ... "
    sleep 10
    test -f ~/stop && exit 0;
  done   
)
cd -  
rm ~/stop
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/build/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%Y-%m-%d), item : ${item}"
    # изменим parallel_schedule, добавив многократное исполнение partition_by_reference
    # make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || exit
    coredumpctl list | grep $(date +%Y-%m-%d)
    echo "sleep 10s ... "
    sleep 10
    test -f ~/stop && exit 0;    
  done
)
cd -
rm ~/stop
```



## Valgrind

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/14980

export pg=ent-master
export up=origin/14980-ent-master
export port=5433

#export pg=ent-master
#export up=origin/ent-master
#export port=5434

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

    echo "configure ... "
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix=$(pwd)/install --with-pgport=${port} \
      --quiet
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
    # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./configure \
    #   --enable-debug --enable-tap-tests --enable-cassert \
    #   --without-readline --without-zlib --without-icu \
    #   --prefix=$(pwd)/install --with-pgport=${port} \
    #   --quiet
      
    echo "install ... "
    make -sj$(nproc) install-world-bin
 
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind  contrib/pgpro_gbtree
  
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%F%t%T.%N), item : ${item}"
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind  contrib/pgpro_gbtree
    ls -la ./ci_base/postmaster.log
    echo "grep VALGRINDERROR ci_base/postmaster.log : $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
    echo "sleep 10s ... "
    echo
    sleep 10
  done   
)
cd -
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%F%t%T.%N), item : ${item}"
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
    ls -la ./ci_base/postmaster.log
    echo "grep VALGRINDERROR ci_base/postmaster.log : $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
    echo "sleep 10s ... "
    echo
    sleep 10
  done   
)
cd -
```



```bash
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
$(date +%F%t%Y-%m-%d%t%T)
$(date +%F%t%T.%N)
```



```sql




```


## Add elog(LOG


Базовые спецификаторы:
Спец-р	Тип	                            Пример вывода
%s	    Строка (char*)	                "Hello" → Hello
%c  	Один символ (char)	            'A' → A
%d / %i	Целое число (int)	            42 → 42
%u	    Беззнаковое целое	            42 → 42
%f	    Вещественное (float/double)	    3.14159 → 3.141590
%e / %E	Вещественное в эксп. форме	    1000.0 → 1.000000e+03
%g / %G	Кратчайшее представление	    3.14 → 3.14, 0.0001 → 1e-04
%x / %X	Шестнадцатеричное (нижн/верхн)	255 → ff / FF
%o	    Восьмеричное	                64 → 100
%p	    Указатель (адрес)	            &var → 0x7ffd...
%%	    Символ процента	                %% → %


```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# elog(LOG, "[<Ctrl+Alt_Shift+C>:InitWalSender]: %d", 0);
# elog(LOG, "[src//backend//replication//walsender.c:356:InitWalSender]: %d", 0);
# ----------------------------------------------------------------------------------------------------------------------
export task= ~/task/14980
export pgpro=ent-18

cd ${task}/${pgpro}/build/ && 
(
  
  tokens=(
    'partprune.c:3557:get_matching_reference_bounds'
    'lsyscache.c:4042:get_index_attrs_info'
    
    'VALGRINDERROR'
  );
    
  logs=(
    'install/data/postgresql.logfile'
    'src/test/recovery/tmp_check/log/018_page_repair_failure_master.log'
    'src/test/recovery/tmp_check/log/018_page_repair_failure_standby.log'
  );
    
    
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd -
```






















