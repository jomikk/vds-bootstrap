
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```

### Info

#### heap_page_prepare_for_xids_internal

Функция `heap_page_prepare_for_xids_internal` в коде PostgreSQL является внутренней вспомогательной функцией, 
которая подготавливает страницу (heap page) для размещения множественных идентификаторов транзакций (XIDs) в её заголовке.

## Основное назначение:

Функция обеспечивает, чтобы на странице было достаточно места в заголовке для хранения дополнительных XID'ов, 
необходимых для работы с многоверсионностью (MVCC).

## Ключевые задачи:

1. **Проверка и расширение места под XID'ы**:
    - Проверяет, достаточно ли места в Line Pointer Array для хранения требуемого количества XID'ов
    - При необходимости перемещает существующие кортежи, чтобы освободить место

2. **Работа с многократными XID'ами**:
    - Обрабатывает ситуации, когда на одной странице могут находиться кортежи, принадлежащие разным транзакциям
    - Особенно важно для страниц, участвующих в параллельных операциях

3. **Поддержка MVCC**:
    - Обеспечивает корректное хранение информации о видимости кортежей
    - Подготавливает инфраструктуру для хранения xmin/xmax и других MVCC-полей

## Типичные сценарии использования:

- **INSERT операция**: когда на страницу добавляются новые кортежи
- **UPDATE операция**: когда создаются новые версии кортежей
- **HOT updates**: особенно важна для обработки Heap-Only Tuples
- **Параллельные операции**: когда несколько транзакций работают с одной страницей

## Место в архитектуре:

Функция вызывается из более высокоуровневых операций работы с кучей (heap), таких как:
- `heap_insert`
- `heap_multi_insert`
- `heap_update`
- `heap_delete`

Это низкоуровневая функция, которая работает непосредственно со структурой страницы, 
обеспечивая её корректное состояние для работы механизма многоверсионности PostgreSQL.

#### freeze_single_heap_page

Функция `freeze_single_heap_page` в PostgreSQL предназначена 
для **заморозки (freezing) версий кортежей** на отдельной странице heap-таблицы.

## Основная цель:

**Предотвращение "заворачивания" (wraparound) идентификаторов транзакций (XID)** путём превращения старых версий кортежей в "вечно видимые".

## Как работает:

1. **Сканирование кортежей**: Проходит по всем кортежам на странице
2. **Проверка видимости**: Определяет, какие кортежи являются старыми (уже не видны ни одной транзакции)
3. **Модификация заголовков**: Устанавливает флаг `HEAP_XMIN_FROZEN` в заголовках кортежей
4. **Очистка старых xmin/xmax**: Обнуляет или фиксирует поля xmin/xmax, чтобы избежать проблем с 32-битным переполнением XID

## Ключевые аспекты:

### 1. **Борьба с wraparound**
PostgreSQL использует 32-битные XID (≈ 4 миллиарда значений). Без заморозки:
- Старые XID могут "обогнать" новые при переполнении
- Кортежи внезапно станут "видимыми из будущего"
- База данных станет недоступной (требуется экстренная заморозка)

### 2. **Критерии заморозки**
Кортеж замораживается, если:
- Его `xmin` старше `vacuum_freeze_min_age`
- Или если он невидим для всех текущих транзакций
- Или принудительно (при anti-wraparound vacuum)

### 3. **Два режима работы:**

```c
freeze_single_heap_page(Relation relation, Buffer buffer,
                        TransactionId cutoff_xid,
                        MultiXactId cutoff_multi,
                        bool *hastup)
```
- **Обычная очистка**: `cutoff_xid` = `freeze_table_age`
- **Анти-wraparound**: агрессивная заморозка для предотвращения катастрофы

## Вызывается из:
- `lazy_scan_heap()` - при обычном VACUUM
- `heap_vacuum_rel()` - при полной очистке таблицы
- Автоочисткой (autovacuum) для предотвращения wraparound

## Практическое значение:

1. **Производительность**: Замороженные кортежи не проверяются на видимость
2. **Надёжность**: Предотвращает остановку БД из-за wraparound
3. **Дисковое пространство**: Замороженные кортежи могут быть позже удалены VACUUM FULL

## Пример работы:

До заморозки:
```
Кортеж: xmin=100, xmax=0, флаги=0
(виден только транзакциям с XID > 100)
```

После заморозки:
```
Кортеж: xmin=0, xmax=0, флаги=HEAP_XMIN_FROZEN
(виден всем транзакциям навсегда)
```

## Настройки связанные с заморозкой:
- `vacuum_freeze_min_age` - минимальный возраст для заморозки
- `vacuum_freeze_table_age` - порог для агрессивной заморозки
- `autovacuum_freeze_max_age` - критический порог для автовакуума

Функция критически важна для долговременной стабильности PostgreSQL, 
особенно для баз с долгоживущими транзакциями или низкой обновляемостью данных.


### Code

```c++
/* src/backend/access/heap/heapam.c */
/*
 * Do the bulk of the work here.
 */
static void
heap_page_prepare_for_xids_internal(Relation relation, Buffer buffer,
									XidRange range, bool multi)
{
	Page				page = BufferGetPage(buffer);
	HeapPageSpecial		pageSpecial = HeapPageGetSpecial(page);
	TransactionId		base;
	XidRange			currentRange;
	int					i;

    /* 
      range - структура, которая содержит xid кортежа, для отношения relation и буфера в память buffer
     
    */

	Assert(range.xmin <= range.xmax);
	Assert(TransactionIdIsNormal(range.xmin));

	if (!XidRangeFitsPage(range))
		ereport(ERROR,
				(errmsg("transaction's xmin/xmax distance too large"),
				 errdetail("xmin = %llu, "
						   "xmax = %llu, "
						   "multi = %s, "
						   "on page %u of %s",
						   (unsigned long long) range.xmin,
						   (unsigned long long) range.xmax,
						   multi ? "true" : "false",
						   BufferGetBlockNumber(buffer),
						   relpathperm(relation->rd_locator,
									   MAIN_FORKNUM))));

	for (i = 0; i < 2; i++)
	{
		XidRange	validRange,
					jointRange;

		base = multi ? pageSpecial->pd_multi_base : pageSpecial->pd_xid_base;
		validRange = XidRangeCreateFromBase(base);

		elog(DEBUG1, "heap_page_prepare_for_xids_internal : validRange( %u, %u), range( %u, %u) <-|",
		validRange.xmin, validRange.xmax, range.xmin, range.xmax);

		/* Can we already store this xid range? */
		/* Можно ли уже сейчас сохранить этот диапазон xid? */
		if (XidRangeContains(validRange, range))
		{
#ifdef USE_ASSERT_CHECKING
			if (!force_page_shift_base)
				return;
#else
			return;
#endif
		}

		/* Find current xid range on the page */
		currentRange = heap_page_xid_range(page, multi);
		jointRange = XidRangeUnion(currentRange, range);

		/* Can we just shift base on the page? */
		if (XidRangeFitsPage(jointRange))
		{
			TransactionId	newBase = XidRangeGetBase(jointRange);
			XidRange		newRange = XidRangeCreateFromBase(newBase);
			TransactionId	freeXidSpace;
			int64			delta;

			Assert(XidRangeContains(newRange, jointRange));

			/*
			 * Let's keep a bit of space behind xmin, but prefer to move
			 * forward.
			 */
			freeXidSpace = newRange.xmax - jointRange.xmax;
			newBase -= Min(newBase, freeXidSpace / PAGE_BASE_XMIN_SHIFT_BIAS);
			newRange = XidRangeCreateFromBase(newBase);
			delta = (int64) (newBase - base);
			if (!XidRangeContains(newRange, jointRange))
				ereport(FATAL,
						(errcode(ERRCODE_INTERNAL_ERROR),
						 errmsg("xid base calculation error"),
						 errdetail("xmin = %llu, "
								   "xmax = %llu, "
								   "page xmin = %llu, "
								   "page xmax = %llu, "
								   "free xid space = %llu, "
								   "base = %llu, "
								   "new base = %llu, "
								   "delta = %lld, "
								   "multi = %s, "
								   "on page %u of %s",
								   (unsigned long long) range.xmin,
								   (unsigned long long) range.xmax,
								   (unsigned long long) currentRange.xmin,
								   (unsigned long long) currentRange.xmax,
								   (unsigned long long) freeXidSpace,
								   (unsigned long long) base,
								   (unsigned long long) newBase,
								   (long long) delta,
								   multi ? "true" : "false",
								   BufferGetBlockNumber(buffer),
								   relpathperm(relation->rd_locator,
											   MAIN_FORKNUM))));

			heap_page_shift_base(relation, buffer, page, multi, delta);

#ifdef USE_ASSERT_CHECKING
			if (force_page_shift_base)
				elog(DEBUG1, "forced xid base shift: delta = %lld on page %u of %s",
					 (long long) delta, BufferGetBlockNumber(buffer),
					 relpathperm(relation->rd_locator, MAIN_FORKNUM));
#endif

			base = multi ? pageSpecial->pd_multi_base : pageSpecial->pd_xid_base;
			validRange = XidRangeCreateFromBase(base);
			Assert(XidRangeContains(validRange, jointRange));

			return;
		}

		if (i == 1)
			break;

		/* Have to try freeing the page... */
		/* 
		  Заморозить идентификаторы XID на одной странице кучи. Полезно, 
		  когда мы не можем разместить новый идентификатор XID даже при смещении базы.
		*/
		freeze_single_heap_page(relation, buffer);
	}

	ereport(ERROR,
			(errcode(ERRCODE_INTERNAL_ERROR),
			 errmsg("cannot fit xid into page"),
			 errdetail("xmin = %llu, "
					   "xmax = %llu, "
					   "page xmin = %llu, "
					   "page xmax = %llu, "
					   "base = %llu, "
					   "multi = %s, "
					   "on page %u of %s",
					   (unsigned long long) range.xmin,
					   (unsigned long long) range.xmax,
					   (unsigned long long) currentRange.xmin,
					   (unsigned long long) currentRange.xmax,
					   (unsigned long long) base,
					   multi ? "true" : "false",
					   BufferGetBlockNumber(buffer),
					   relpathperm(relation->rd_locator,
								   MAIN_FORKNUM))));
}

```

### Patch

```bash
git --no-pager diff
```
```bash
export PATCH=/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-16208/pgpro-16208.patch


cat > ${PATCH} << EOF
diff --git a/src/backend/access/heap/heapam.c b/src/backend/access/heap/heapam.c
index f0989bdf36c..e09bd6c11de 100644
--- a/src/backend/access/heap/heapam.c
+++ b/src/backend/access/heap/heapam.c
@@ -2528,6 +2528,10 @@ freeze_single_heap_page(Relation relation, Buffer buffer)
 
        vistest = GlobalVisTestFor(relation);
 
+       elog(DEBUG1,
+               "freeze_single_heap_page : OffsetNumber is %u, TransactionId is %lu, MultiXactId is %lu",
+               dummy_off_loc, new_relfrozen_xid, new_relmin_mxid);
+
        heap_page_prune_and_freeze(relation, buffer, vistest,
                                                           HEAP_PAGE_PRUNE_FREEZE, &cutoffs, &presult,
                                                           PRUNE_ON_ACCESS, &dummy_off_loc,
@@ -2536,6 +2540,8 @@ freeze_single_heap_page(Relation relation, Buffer buffer)
        if (presult.ndeleted > presult.nnewlpdead)
                pgstat_update_heap_dead_tuples(relation,
                                                                           presult.ndeleted - presult.nnewlpdead);
+
+       /*elog(DEBUG1, "freeze_single_heap_page : exit ...");*/
 }
 
 inline XidRange
@@ -2697,6 +2703,10 @@ heap_page_prepare_for_xids_internal(Relation relation, Buffer buffer,
                base = multi ? pageSpecial->pd_multi_base : pageSpecial->pd_xid_base;
                validRange = XidRangeCreateFromBase(base);
 
+               elog(DEBUG1,
+                       "heap_page_prepare_for_xids_internal : validRange( %lu, %lu), range( %lu, %lu) <-|",
+                       validRange.xmin, validRange.xmax, range.xmin, range.xmax);
+
                /* Can we already store this xid range? */
                if (XidRangeContains(validRange, range))
                {
diff --git a/src/backend/access/heap/pruneheap.c b/src/backend/access/heap/pruneheap.c
index f819e45802e..380621dc980 100644
--- a/src/backend/access/heap/pruneheap.c
+++ b/src/backend/access/heap/pruneheap.c
@@ -590,6 +590,8 @@ heap_page_prune_and_freeze(Relation relation, Buffer buffer,
        bool            hint_bit_fpi;
        int64           fpi_before = pgWalUsage.wal_fpi;
 
+       elog(DEBUG1, "heap_page_prune_and_freeze : label by the entrance");
+
        /* Copy parameters to prstate */
        prstate.vistest = vistest;
        prstate.mark_unused_now = (options & HEAP_PAGE_PRUNE_MARK_UNUSED_NOW) != 0;
diff --git a/src/include/access/transam.h b/src/include/access/transam.h
index 9a39fd6f736..baf85269e5e 100644
--- a/src/include/access/transam.h
+++ b/src/include/access/transam.h
@@ -45,7 +45,7 @@
 #define FrozenTransactionId                    UINT64CONST(2)
 #define FirstNormalTransactionId       UINT64CONST(3)
 #define MaxTransactionId                       UINT64CONST(0xFFFFFFFFFFFFFFFF)
-#define MaxShortTransactionId          ((TransactionId) 0x7FFFFFFF)
+#define MaxShortTransactionId          ((TransactionId) 0x2000)
 
 /* First TransactionId after upgrade from 32bit xid */
 #define FirstUpgradedTransactionId  ((TransactionId) 1 << 32)
EOF
```

### IDE, Compile

```bash
# compile
# ----------------------------------------------------------------------------------------------------------------------

# PGPRO-16208-ent-master
# PGPRO-16208-ent-17

cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout PGPRO-16208-ent-master
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  mkdir -p build
   
  cd build && (
    echo "pwd : $(pwd)"
    echo "configure ... "
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
      --enable-debug --enable-tap-tests --enable-nls --enable-cassert --enable-depend \
      --with-perl --with-python --with-tcl --with-gssapi --with-openssl --with-ldap --with-icu \
      --quiet \
      --prefix=$(pwd)/pgsql
    
    echo "install-world-bin ..."
    make -sj$(nproc) install-world-bin 
  
    cd pgsql && (
      echo "pwd : $(pwd)"

      ./bin/initdb -D ./data -k --no-locale

#     echo "Check options - postgresql.conf; $(date)" && \
#     sed -i "s/^#\?io_method = .*$/io_method = ${io}/" ./build/data/postgresql.conf && \
#     sed -n '/io_method/{=;p}' ./build/data/postgresql.conf && \
   
      ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
      ./bin/psql --pset=pager=off -d 'postgres' -c "select version();"
      ./bin/pg_ctl stop -D ./data
    )
  )
)

cd -
```

```text
Build by CLion.
1. Run CLion
2. File > Open and selected folder [build] into postgres
3. Then open window and need do action - Clean project (created background task - updating includes)
4. Tools > Makefile > Change Project root and selected folder [postgres] up one level. Yes done - navigate to code
5. Build > Build Project and wait compile project
6. Build > Build Install and wait install to folder set by configuration step, which definition by option --prefix.
```


### Re-compile without reset repo.

```bash
# re-compile
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro && (
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  rm -rf build
  
  mkdir -p build
  
  cd build && (
    echo "pwd : $(pwd)"
    echo "configure ... "
    
    # USE_ASSERT_CHECKING 1, Define to 1 to build with assertion checks. (--enable-cassert)
    
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
      ./../configure \
      --disable-cassert \
      --enable-debug --enable-tap-tests --enable-nls --enable-depend \
      --with-perl --with-python --with-tcl --with-gssapi --with-openssl --with-ldap --with-icu \
      --quiet \
      --prefix=$(pwd)/pgsql
    
    echo "install-world-bin ..."
    make -sj$(nproc) install-world-bin 
  
    cd pgsql && (
      echo "pwd : $(pwd)"

      ./bin/initdb -D ./data -k --no-locale
      ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
      ./bin/psql --pset=pager=off -d 'postgres' -c "select version();"
      ./bin/pg_ctl stop -D ./data
    )
  )
)

cd -
```


### Re-initdb, start/restart, stop, pgsql, drop data

```bash
# re-initdb
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (

  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
  
  rm -rf data
  ls -la
  
  ./bin/initdb -D ./data -k --no-locale

  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  ./bin/psql --pset=pager=off -d 'postgres' -c "select version();"
) 
cd -
```

```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (

  export LOG=./data/postgresql.logfile 
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
) 
cd -
```

```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```

```bash
cd ~/pgpro/build/pgsql && (
  test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -c "select * from page_header(get_raw_page('test', 0));;"
) 
cd -
```

```bash
# drop data
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
  rm -rf data
  ls -la
) 
cd -
```


### Test

```bash
# check installcheck
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro && (
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
 
  cd build && (
  
    cd pgsql && (
      export LOG=./data/postgresql.logfile
      > ${LOG}
      ls -la ${LOG}
    )
    cd -
  
    echo "pwd : $(pwd)"
    echo "check installcheck ..."
    
    make -sj$(nproc) installcheck 
  )
)
cd -
```
```bash
# grep
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (
  
  export LOG=./data/postgresql.logfile
  echo -e "\e[1;35mAnalyze by /data/postgresql.logfile\e[0m"
  echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m"
  echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\e[0m"
)
cd -
```
```bash
cd ~/pgpro/build/pgsql && (
  echo -e "\e[2;34m"
  test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -c "select clock_timestamp() as clock, txid_current() as txid;"
  echo -e "\e[0m"
) 
cd -
```


```bash
# preparation
# ----------------------------------------------------------------------------------------------------------------------

cat > ~/pgsql << EOF

drop table if exists info;

create table if not exists info
(
    id serial primary key,
    txid bigint,
    -- Data by Now() it is datetime begin transaction
    ts_now timestamp,
    -- Data by clock_timestamp
    ts_clock timestamp,
    freezes bigint,
    prepare bigint
) with (autovacuum_enabled = off);

select clock_timestamp() as clock, txid_current() as txid;
EOF

cd ~/pgpro/build/pgsql && (

  echo -e "\e[2;34m"
  test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -f ~/pgsql
  echo -e "\e[0m"
) 
cd -
```
```bash
# installcheck loop
# ----------------------------------------------------------------------------------------------------------------------
for i in $(seq 5); do
echo -e "\033[1;33mItem : ${i}\033[0m"
cd ~/pgpro && (
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

  cd build && (
  
    cd pgsql && (
      export LOG=./data/postgresql.logfile
      > ${LOG}
      ls -la ${LOG}
    )
    cd -
  
    echo "pwd : $(pwd)"
#    echo "installcheck ..."
    {
      echo "installcheck : begin : $(date)"
      make -sj$(nproc) installcheck
      echo "-- end -------------------------------------------"
      echo
    } >> ~/installcheck.output
    
    cd pgsql && (
  
      export LOG=./data/postgresql.logfile
      echo -e "\e[1;35mAnalyze by /data/postgresql.logfile\e[0m"
      echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m"
      echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\e[0m"
      
      export freezes=$(grep -c 'freeze_single_heap_page' ${LOG})
      export prepare=$(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})
      
      export pgsql="insert into info (txid, ts_now, ts_clock, freezes, prepare) \
                              values (txid_current()::text::bigint, now(), clock_timestamp(), ${freezes}, ${prepare} );"
      
      echo "pgsql : ${pgsql}"
      
      echo -e "\e[2;34m"
      test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -c "${pgsql}; select clock_timestamp() as clock, txid_current() as txid;"
      echo -e "\e[0m"
    )
    cd -     
  )
)
cd -
done;
```

```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (

  export LOG=./data/postgresql.logfile 
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  
  valgrind --leak-check=no \
           --track-origins=yes --read-var-info=yes --time-stamp=yes --trace-children=yes \
           --gen-suppressions=all \
           --suppressions=../../src/tools/valgrind.supp \
           --log-file=${LOG} \
           ./bin/postgres -D ./data
   
  make -sj$(nproc) installcheck
  grep VALGRINDERROR ${LOG}
) 
cd -
```
```bash
cd ~/pgpro/build && (
  export LOG=./data/postgresql.logfile 
  
  make -sj$(nproc) installcheck
  grep VALGRINDERROR ${LOG}
)
cd -
```



```bash
cd ~/pgpro && (
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind build
  grep VALGRINDERROR ci_base/postmaster.log
)
cd -
```


### Valgrind

```bash
export HUB=git.postgrespro.ru PROJECT=pgpro-dev/postgrespro
export SOURCE_CODE_TREE=~/pg-valgrind

test -d ${SOURCE_CODE_TREE} \
        && ( git -C ${SOURCE_CODE_TREE} remote -v | grep "git@${HUB}:${PROJECT}.git") \
	    || ( git clone git@${HUB}:${PROJECT}.git ${SOURCE_CODE_TREE})
```

```bash
export PATCH=/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-16208/pgpro-16208.patch
cd ~/pgpro && (git --no-pager diff > ${PATCH})
cd -
```

```bash
# compile
# ----------------------------------------------------------------------------------------------------------------------

# PGPRO-16208-ent-master
# PGPRO-16208-ent-17

cd ~/pg-valgrind
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout PGPRO-16208-ent-17
#  git checkout PGPRO-16208-ent-master
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
  export PATCH=/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-16208/pgpro-16208.patch
  git apply --check ${PATCH} \
      && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}" ) || echo "[No] git apply patch: ${PATCH}"

  sleep 15

  echo "pwd : $(pwd)"
  echo "configure ... "
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
            --disable-cassert \
            --enable-debug --enable-tap-tests \
            --quiet \
            --prefix=$(pwd)/build
            # если поменять префикс на такой, .ci не отработает, это какая-то ерунда.
            # --prefix=$(pwd)/pgsql

  echo "world-bin ..."
  make -sj$(nproc)
  
  # Patch for CI
  export PATCH=/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-16208/pgpro-16208-ci.patch
  patch .ci/run_test_base < ${PATCH} && echo "[Ok] apply patch: ${PATCH}" || echo "[No] apply patch: ${PATCH}"
           
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

  export LOG=ci_base/postmaster.log
  echo -e "\e[1;35mAnalyze by ${LOG}\e[0m"
  echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m"
  echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\e[0m"
          
  grep VALGRINDERROR ci_base/postmaster.log

cd -
```
```bash
cd ~/pg-valgrind

for i in $(seq 1); do
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery
     
  export LOG=ci_base/postmaster.log
  echo -e "\e[1;35mAnalyze by ${LOG}, $(date)\e[0m" && \
  echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m" && \
  echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\n\e[0m"
          
  grep VALGRINDERROR ci_base/postmaster.log
done;

cd -
```

```bash
cd ~/pg-valgrind && (  
while true; do
  export LOG=ci_base/postmaster.log
  echo -e "\e[1;35mAnalyze by ${LOG}, $(date)\e[0m" && \
  echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m" && \
  echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\n\e[0m"
  sleep 15
done
)
cd -
```

```bash
echo "# +++ regress install-check in src/test/regress +++" && 
../../../src/test/regress/pg_regress 
--inputdir=. 
--bindir='/home/jomikk/pg-valgrind/ci_install/bin'    
--dlpath=. 
--max-concurrent-tests=20  
--schedule=./parallel_schedule 
--max-connections=1 
# +++ regress install-check in src/test/regress +++

```




### 3. Запуск с санитайзерами GCC


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15
BRANCHES=~/.16208
LOGFILE=~/combinator-16208.log

cat > ${BRANCHES} << EOF
origin/PGPRO-16208-ent-master
EOF


export UTILS=~/repo/git.postgrespro.ru/qa/utils/
chmod a+x ${UTILS}/combinator.py
    
cat > ${UTILS}/extra.conf << EOF
fsync = off
client_min_messages = log
log_min_messages = notice
log_min_error_statement = log
log_connections = on
log_disconnections = on
log_line_prefix = '%m|%u|%d|%c|'
log_statement = 'all'
log_autovacuum_min_duration = 0
EOF
    
cd ~/pg-valgrind

for branch in $(cat ${BRANCHES}); do

  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch}
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
  export PATCH=/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-16208/pgpro-16208.patch
  git apply --check ${PATCH} \
      && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}" ) || echo "[No] git apply patch: ${PATCH}"
  
  export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

  echo "pwd : $(pwd)"
  echo "configure ... "
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
  CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
  LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
  ./configure \
            --disable-cassert \
            --enable-debug --enable-tap-tests \
            --quiet \
            --prefix=$(pwd)/build
            # если поменять префикс на такой, .ci не отработает, это какая-то ерунда.
            # --prefix=$(pwd)/pgsql
      
  echo "world-bin ..."
  make -sj$(nproc)
  make -s -k check;
  
  LABEL=$(echo ${branch} | sed -n 's/origin\///p')
    
    for i in $(seq 10); do
      IDATE=$(date +"%Y%m%d_%H%M%S_%3N")
           
      echo -e "\033[31mIteration ${i}\033[0m";
      echo "date: ${IDATE}"
    
      COMBINATOR=${UTILS}/${LABEL}/comb_${IDATE}
      mkdir -p ${COMBINATOR}
      mkdir -p ${COMBINATOR}/log
      
      # Makefile.global
  
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMBINATOR} \
      make check > ${UTILS}/check_${IDATE}.log 2>&1;
        
      cp -f src/test/regress/log/* ${COMBINATOR}/log/
      
      sleep 3;
    done;
done
```


```bash
coredumpctl list | grep 2025-12-30
```




```text
# not ok 293   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
# parallel group (2 tests):  oidjoins event_trigger

sudo coredumpctl list | grep 2025-11-12

coredumpctl gdb 42641
bt

Enable debuginfod for this session? (y or [n]) y
Debuginfod has been enabled.
To make this setting permanent, add 'set debuginfod enabled on' to .gdbinit.
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/lib64/libthread_db.so.1".
Core was generated by `/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/../Server/bin/postgres '' '' '' '' '' '' '''.
Program terminated with signal SIGSEGV, Segmentation fault.
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=86) at crash_queries.c:265
265             crash_write1(queryDesc->sourceText);
(gdb) bt
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=86) at crash_queries.c:265
#1  0x0000000000c21580 in onCrash (fd=86) at crash_info.c:154
#2  0x0000000000c2086e in CrashInfoSignalHandler (sig_num=11, info=0x2bd5a170, ptr=0x2bd5a040) at crash_handler.c:575

```






```sql
-- Session #1

select pg_backend_pid(), version();


drop table if exists test;

create table if not exists test
(
    id int,
    -- Data by Now() it is datetime begin transaction
    ts_now timestamp,
    -- Data by clock_timestamp
    ts_clock timestamp
) with (autovacuum_enabled = off);

drop table if exists trash;

create table if not exists trash
(
    id int,
    -- Data by Now() it is datetime begin transaction
    ts_now timestamp,
    -- Data by clock_timestamp
    ts_clock timestamp
) with (autovacuum_enabled = off);

-- vacuum ;

select * from   test;

-- tr #1
-- Создаем в page=0 небольшой набор данных
begin;

insert into test(id, ts_now, ts_clock)
values (1,now(), clock_timestamp());

insert into test(id, ts_now, ts_clock)
values (2,now(), clock_timestamp());

insert into test(id, ts_now, ts_clock)
values (3,now(), clock_timestamp()),
       (4,now(), clock_timestamp());

commit;
-- ---------------------------------------------------------------------

-- tr #2
-- Т.к. ПГ перекомпилирован с патчем или вручную, подкрутим счетчик транзакций на мусорной табличке:

-- diff --git a/src/include/access/transam.h b/src/include/access/transam.h
-- index 9a39fd6f736..85dde89fc84 100644
-- --- a/src/include/access/transam.h
-- +++ b/src/include/access/transam.h
-- @@ -45,7 +45,7 @@
--  #define FrozenTransactionId                    UINT64CONST(2)
--  #define FirstNormalTransactionId       UINT64CONST(3)
--  #define MaxTransactionId                       UINT64CONST(0xFFFFFFFFFFFFFFFF)
-- -#define MaxShortTransactionId          ((TransactionId) 0x7FFFFFFF)
-- +#define MaxShortTransactionId          ((TransactionId) 0x7FFF)
--
--  /* First TransactionId after upgrade from 32bit xid */
--  #define FirstUpgradedTransactionId  ((TransactionId) 1 << 32)

select 0x7FFF as total, 0x7FFF - txid_current()+806 as diff;

do $$
begin
insert into trash(id, ts_now, ts_clock)
values (1,now(), clock_timestamp());
commit;

for i in 1..795 loop
            insert into trash(id, ts_now, ts_clock)
            values (2,now(), clock_timestamp());
commit;
end loop;

insert into trash(id, ts_now, ts_clock)
values (3,now(), clock_timestamp());
commit;
end
$$;

select txid_current();





```


```sql
-- Session #2
select pg_backend_pid();


create extension if not exists pageinspect;


select * from page_header(get_raw_page('test', 0));;

-- Посмотреть XID на уровне страницы
select
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    t_infomask, --t_infomask::bit(16), 256::bit(9),
    (t_infomask & 256) != 0 as xmin_frozen,    -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed, -- HEAP_XMAX_COMMITTED
    tuple_data_split('test'::regclass, t_data, t_infomask, t_infomask2, t_bits, true)
from heap_page_items(get_raw_page('test', 100))



```


```sql


select version(), pg_backend_pid();


begin;

update test
set ts_now = now(),
    ts_clock = clock_timestamp()
where id = 1;

commit;

vacuum ;


select 0x7FFFFFFF,0x7FFF;


```






















```bash
export TASK=16208 \
       REPO=${PPG_GIT} LINK= \
       BUILD_TREE=${PPG_GIT}/build \
       CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
       CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
export TASK=16208 \
       REPO=~/Development/Repo/git.postgrespro.ru LINK=pgpro-dev/postgrespro \
       BUILD_TREE=${PPG_GIT}/build \
       CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
       CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
# PGPRO-16208-ent-master
# PGPRO-16208-ent-17

if [ "${TASK}" = "16208" ]; 
then
  make -se reset log configure2 do-all \
    BRANCH=PGPRO-16208-ent-master
else 
  echo; echo 'Err - env is not by task !!! '
fi
```


```bash
test "${TASK}" = "16208" && make -se do-install || echo 'Err - env is not by task !!! '
```

```bash
# contrib/pageinspect
test "${TASK}" = "16208" && make -se do-install EXT=contrib/pageinspect || echo 'Err - env is not by task !!! '
```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF


if [ "${TASK}" = "16208" ]; 
then
  make -se initdb start psql-f stop
else 
  echo; echo 'Err - env is not by task !!! '
fi
```


```sql
select version();

select pg_backend_pid();

drop table if exists test;

create table test(
    id serial primary key,
    dat_1 timestamp,
    dat_2 timestamp
) with (autovacuum_enabled = off);

-- Минимальный возраст транзакции xmin, при котором версию строки можно
-- замораживать, определяется параметром vacuum_freeze_min_age.
select current_setting('vacuum_freeze_min_age');
-- 50000000

ALTER SYSTEM SET vacuum_freeze_min_age = 50000;
SELECT pg_reload_conf();


insert into test(dat_1, dat_2)
     values (now(),current_timestamp );


--     1. Системные колонки (System Columns)
-- Каждая таблица имеет скрытые системные колонки:

-- Показать системные колонки для конкретной таблицы
select
    tableoid,   -- OID таблицы
    ctid,       -- Физическое расположение кортежа (page, tuple)
    xmin,          -- XID транзакции, создавшей кортеж
    xmax,          -- XID транзакции, удалившей кортеж (или 0)
    cmin,             -- Command ID внутри транзакции
    cmax,             -- Command ID для удаления
    *
from test;

-- Установите расширение если не установлено
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Посмотреть XID на уровне страницы
select
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    t_infomask,
    (t_infomask & 256) != 0 as xmin_frozen,    -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed -- HEAP_XMAX_COMMITTED
from heap_page_items(get_raw_page('test', 0))  -- страница 0
;







-- 2. Расширенный вывод с человеко-читаемыми данными

-- XID + данные кортежа
SELECT
    xmin::text as creating_xid,
    xmax::text as deleting_xid,
     -- Проверка на замороженность
    (xmin = 2) as is_frozen,
    -- Преобразование в читаемый формат
    age(xmin) as xmin_age,
    --to_timestamp(xid_timestamp(xmin)) as created_at,
    ctid,
    *
FROM test
WHERE xmax = 0  -- только живые кортежи
-- ORDER BY xmin DESC
    LIMIT 10;


-- 3. Для всех таблиц в базе

-- Найти таблицы с самыми старыми XID
SELECT
    schemaname,
    tablename,
    -- Текущий возраст frozenxid
    age(relfrozenxid) as xid_age,
    current_setting('autovacuum_freeze_max_age')::numeric as autovacuum_freeze_max_age,
    -- Сколько осталось до принудительного autovacuum
    2000000000 - age(relfrozenxid) as transactions_until_wraparound,
    -- Процент до срабатывания autovacuum
    round(100.0 * age(relfrozenxid) /
          current_setting('autovacuum_freeze_max_age')::numeric, 2) as percent_to_vacuum
FROM pg_catalog.pg_tables t
         JOIN pg_class c ON c.relname = t.tablename AND c.relnamespace = (SELECT oid FROM pg_namespace WHERE nspname = t.schemaname)
WHERE age(relfrozenxid) > 0
ORDER BY age(relfrozenxid) DESC
;


-- 4. Использование pageinspect (расширение)

-- Установите расширение если не установлено
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Посмотреть XID на уровне страницы
SELECT
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    (t_infomask & 256) != 0 as xmin_frozen,  -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed -- HEAP_XMAX_COMMITTED
FROM heap_page_items(get_raw_page('test', 0))  -- страница 0
    LIMIT 10;


-- 5. Мониторинг wraparound

-- Критические таблицы по XID возрасту
SELECT
    c.oid::regclass as table_name,
    age(c.relfrozenxid) as xid_age,
    -- Когда сработает autovacuum для предотвращения wraparound
    current_setting('autovacuum_freeze_max_age')::bigint - age(c.relfrozenxid) as remaining_xids,
    -- Размер таблицы
    pg_size_pretty(pg_total_relation_size(c.oid)) as total_size,
    -- Статус autovacuum
    c.reloptions as autovacuum_settings
FROM pg_class c
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind = 'r'  -- только обычные таблицы
  AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND age(c.relfrozenxid) > 0
ORDER BY age(c.relfrozenxid) DESC
    LIMIT 10;


-- 6. Поиск конкретных кортежей по XID

-- Найти все кортежи, созданные определенной транзакцией
SELECT xmin, ctid, *
FROM test
WHERE xmin = 786;  -- конкретный XID

-- Найти кортежи в определенном диапазоне XID
SELECT xmin, count(*) as tuple_count
FROM test
WHERE xmin BETWEEN 1000000 AND 2000000
GROUP BY xmin
ORDER BY tuple_count DESC;

-- 7. Проверка видимости кортежей

-- Какие кортежи видны текущей транзакции
SELECT
    xmin,
    xmax,
    CASE
        WHEN xmax = 0 THEN 'alive'
        WHEN xmax > 0 AND xmax < txid_current() THEN 'deleted'
        ELSE 'in progress'
        END as status,
    ctid,
    *
FROM test
         LIMIT 20;


-- 8. Текущие XID и их возраст

-- Текущая транзакция и её контекст
SELECT
    txid_current() as current_xid,
    txid_current_snapshot() as current_snapshot,
    -- Минимальный XID среди активных транзакций
    txid_snapshot_xmin(txid_current_snapshot()) as oldest_active_xid,
    -- Возраст текущей БД
    age(datfrozenxid) as database_xid_age
FROM pg_database
WHERE datname = current_database();
9. Автоматический мониторинг (для скриптов)
sql
-- Проверка на критический wraparound
WITH xid_info AS (
    SELECT
        c.oid::regclass as table_name,
        age(c.relfrozenxid) as xid_age,
        2000000000 - age(c.relfrozenxid) as remaining
    FROM pg_class c
    WHERE c.relkind = 'r'
)
SELECT
    table_name,
    xid_age,
    remaining,
    CASE
        WHEN remaining < 10000000 THEN 'CRITICAL'
        WHEN remaining < 50000000 THEN 'WARNING'
        ELSE 'OK'
        END as status
FROM xid_info
WHERE remaining < 100000000
ORDER BY remaining;
10. Для отладки и анализа
sql
-- Полная информация о кортежах
\x  -- Включить расширенный вывод

SELECT
    ctid,
    xmin,
    txid_status(xmin) as xmin_status,  -- требуется PostgreSQL 10+
    xmax,
    txid_status(xmax) as xmax_status,
    -- Проверка на замороженность
    CASE
        WHEN xmin = 2 THEN 'FROZEN'
        WHEN (xmin::text::xid) < 3 THEN 'SPECIAL'
        ELSE 'NORMAL'
        END as xmin_type,
    *
FROM test
WHERE ctid = '(0,1)'  -- конкретный кортеж
   OR xmin = txid_current();  -- созданные текущей транзакцией
Важные предупреждения:
XID 0-2 - специальные значения:

0 - InvalidTransactionId

1 - BootstrapTransactionId

2 - FrozenTransactionId (замороженные кортежи)

XID оборачиваются - после ~2 млрд транзакций

Только для суперпользователя - некоторые функции требуют прав

Расширение pageinspect - дает низкоуровневый доступ, но требует установки

```


```bash
ss -xlp | grep .s.PGSQL.
```

```bash
# Start
test "${TASK}" = "16208" && make -se start || echo 'Err - env is not by task !!! '
```

```bash
# Stop
test "${TASK}" = "16208" && make -se stop || echo 'Err - env is not by task !!! '
```


```bash
# SQL

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

test "${TASK}" = "16208" && make -se psql-f || echo 'Err - env is not by task !!! '
```



### Пример #1

Вариант до применения переменных окруженя.
```bash
make -s tree-show \
  REPO=/home/jomikk/Development/Repo \
  LINK=git.postgrespro.ru/pgpro-dev/postgrespro \
  BUILD_TREE=/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build \
  BRANCH=PGPRO-16208-ent-master \
  CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

Вариант с контролем при применении переменных окруженя.
```bash
export TASK=16208 \
       REPO=${PPG_GIT} LINK= \
       BUILD_TREE=${PPG_GIT}/build \
       CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
       CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
if [ "${TASK}" = "16208" ]; 
then
  make -se tree-show \
    BRANCH=PGPRO-16208-ent-master  
else 
  echo; echo 'Err - env is not by task !!! '
fi
```




























