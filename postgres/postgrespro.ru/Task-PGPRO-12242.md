
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```

### Repo

[Внутренний](https://git.postgrespro.ru/pgpro-pkg/oracle_fdw/)
[GitHub](https://github.com/laurenz/oracle_fdw)

### Task

#### Creation of a test bench (создание испытательного стенда)

```bash
# Скрипт подготовки БД с доступными расширениями fdw, при условии что все необходимые клиенты установлены.
# ----------------------------------------------------------------------------------------------------------------------
mkdir -p ~/task/12242/

cd ~/task/12242/ && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  test -d oracle_fdw ||git clone git@git.postgrespro.ru:pgpro-pkg/oracle_fdw.git oracle_fdw
  
  cd pgpro && (
  
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout origin/ent-17
  
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    git -C ../oracle_fdw fetch --all
    git -C ../oracle_fdw clean -dfxq
    git -C ../oracle_fdw reset --hard
    git -C ../oracle_fdw checkout master
    
    echo -e "\033[92m repo : $(git -C ../oracle_fdw remote -v) \033[0m"
    echo -e "\033[92m commit : $(git -C ../oracle_fdw rev-parse HEAD) \033[0m"
    
    git -C ../oracle_fdw --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    # Запуск make в репозитории проекта oracle_fdw, это загрузит версию для сборки 
    make -s -C ../oracle_fdw
    
    # Копирование версии для сборки в дерево исходного кода ПГ
    mkdir -p contrib/oracle_fdw
    cp -rp ../oracle_fdw/oracle_fdw/* contrib/oracle_fdw/
    
    # Установка путей к клиенту oracle (необходимо для сборки расширения)
    export PATH=/usr/lib/oracle/19.29/client64/bin:$PATH
    export ORACLE_HOME=/usr/lib/oracle/19.29/client64
    export TNS_ADMIN=$ORACLE_HOME/lib/network/admin    
      
    mkdir -p build
   
    cd build && (
      echo "pwd : $(pwd)"
      echo "configure ... "    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin

      echo "../contrib/oracle_fdw install ..."
      # сборка расширения oracle_fdw      
      make -s -C ../contrib/oracle_fdw install PG_CONFIG=$(pwd)/install/bin/pg_config

      cd install && (
        echo "pwd : $(pwd)"

        ./bin/initdb -D ./data -k --no-locale
 
        # Check options - postgresql.conf
        # --snip--
      
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        # Версия и список доступных fdw расширений в базе данных     
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select version();select * from pg_available_extensions where name like '%fdw';"
        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

cd -
```
```terminaloutput
--snip--
server started
                                                   version                                                   
-------------------------------------------------------------------------------------------------------------
 PostgreSQL 17.7 on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
(1 row)

     name     | default_version | installed_version |                      comment                       
--------------+-----------------+-------------------+----------------------------------------------------
 file_fdw     | 1.0             |                   | foreign-data wrapper for flat file access
 postgres_fdw | 1.1             |                   | foreign-data wrapper for remote PostgreSQL servers
 oracle_fdw   | 1.2             |                   | foreign data wrapper for Oracle access
(3 rows)

waiting for server to shut down.... done
server stopped
```


#### Start, stop, restart.

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'TestPass1'  ssh -Nf -L 1521:localhost:1521 -p 25069 test@tstfrm5.l.postgrespro.ru
```
```bash
# Найти работающий туннель, закрыть используя: kill -9 <pid>
ps aux | grep [1]521
```


```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/12242/pgpro/build/install/ && (

  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)"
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
cd ~/task/12242/pgpro/build/install/ && (

  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```

#### Repeat by the task - [PGPRO-6353](https://jira.postgrespro.ru/browse/PGPRO-6353) .

Ветка origin/6353-ent-17 для postgres_fdw на которой возникала схожая проблема, переключившись на ветку, видим:
```bash
git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
```
```text
debfcf996eff1561c64f031b2681dfe1c354be78
   --> commit date: 2024-11-02 18:03:19 +0300, author date: 2024-10-03 01:12:28 +0300
   --> Koval Dmitry: [PGPRO-6353] Changes for ATX and postgres_fdw compatibility

e8306ec3a01de704649ff458281edb08b2e2b9b3
   --> commit date: 2024-10-22 20:11:41 +0300, author date: 2024-10-22 20:11:41 +0300
   --> Marina Polyakova: Merge remote-tracking branch 'origin/11492-std-17' into 11492-ent-17

cfc41946fb3649f371bcca4744e920eb852f83f5
   --> commit date: 2024-10-22 20:07:44 +0300, author date: 2024-10-22 20:07:44 +0300
   --> Marina Polyakova: Merge remote-tracking branch 'origin/11492-1c-17' into 11492-std-17

b99dbb7ab732469f249540658107850d7cdb2017
   --> commit date: 2024-10-22 20:05:19 +0300, author date: 2024-10-22 20:05:19 +0300
   --> Marina Polyakova: Merge remote-tracking branch 'origin/2024-10-21-std-17.0' into 11492-std-17

a278dd18af535e9c6f1ab1be4638438250666de6
   --> commit date: 2024-10-22 20:00:00 +0300, author date: 2024-10-22 20:00:00 +0300
   --> Marina Polyakova: Merge remote-tracking branch 'origin/10154-ent-17' into 11492-ent-17
```

Следовательно, на коммите e8306ec3a01de704649ff458281edb08b2e2b9b3 можно воспроизвести проблему из https://jira.postgrespro.ru/browse/PGPRO-6353


```bash
# Скрипт подготовки БД с доступными расширениями fdw, при условии что все необходимые клиенты установлены.
# ----------------------------------------------------------------------------------------------------------------------
export item=~/task/6353/ && mkdir -p ${item}

cd ${item} && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  test -d oracle_fdw ||git clone git@git.postgrespro.ru:pgpro-pkg/oracle_fdw.git oracle_fdw
  
  cd pgpro && (
  
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout e8306ec3a01de704649ff458281edb08b2e2b9b3
  
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    git -C ../oracle_fdw fetch --all
    git -C ../oracle_fdw clean -dfxq
    git -C ../oracle_fdw reset --hard
    git -C ../oracle_fdw checkout master
    
    echo -e "\033[92m repo : $(git -C ../oracle_fdw remote -v) \033[0m"
    echo -e "\033[92m commit : $(git -C ../oracle_fdw rev-parse HEAD) \033[0m"
    
    git -C ../oracle_fdw --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    # Запуск make в репозитории проекта oracle_fdw, это загрузит версию для сборки 
    make -s -C ../oracle_fdw
    
    # Копирование версии для сборки в дерево исходного кода ПГ
    mkdir -p contrib/oracle_fdw
    cp -rp ../oracle_fdw/oracle_fdw/* contrib/oracle_fdw/
    
    # Установка путей к клиенту oracle (необходимо для сборки расширения)
    export PATH=/usr/lib/oracle/19.29/client64/bin:$PATH
    export ORACLE_HOME=/usr/lib/oracle/19.29/client64
    export TNS_ADMIN=$ORACLE_HOME/lib/network/admin    
      
    mkdir -p build
   
    cd build && (
      echo "pwd : $(pwd)"
      echo "configure ... "    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin

      echo "../contrib/oracle_fdw install ..."
      # сборка расширения oracle_fdw      
      make -s -C ../contrib/oracle_fdw install PG_CONFIG=$(pwd)/install/bin/pg_config

      cd install && (
        echo "pwd : $(pwd)"

        ./bin/initdb -D ./data -k --no-locale
 
        # Check options - postgresql.conf
        # --snip--
      
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        # Версия и список доступных fdw расширений в базе данных     
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select version();select * from pg_available_extensions where name like '%fdw';"
        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

cd -
```


```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/6353/pgpro/build/install/ && (

  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)"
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
cd ~/task/6353/pgpro/build/install/ && (

  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```

Воспроизведение

```sql
-- В БД postgres:
CREATE TABLE archive (id int);
INSERT INTO archive VALUES (1);
CREATE DATABASE test;

-- bin/psql --pset=pager=off -d 'postgres' -f .pgsql

-- В БД test:
CREATE TABLE t2(id int);

CREATE EXTENSION postgres_fdw;

CREATE SERVER postgres_fdw
   FOREIGN DATA WRAPPER postgres_fdw
   OPTIONS (host '127.0.0.1', port '5432', dbname 'postgres');

CREATE USER MAPPING FOR jomikk
   SERVER postgres_fdw
   OPTIONS (user 'jomikk');

CREATE FOREIGN TABLE archive (
   id int
   )
   SERVER postgres_fdw
   OPTIONS (table_name 'archive');


CREATE OR REPLACE PROCEDURE try_recurs_ext(IN p_level integer)
    LANGUAGE plpgsql
AS 
$procedure$
DECLARE
    doc archive;
BEGIN
    RAISE NOTICE 'уровень %', p_level;

    SELECT *
    INTO DOC
    FROM archive LIMIT 1;

    IF p_level = 1 THEN
        CALL try_crash_ext();
        RAISE NOTICE 'after try_crash_ext';

        RETURN;
    END IF;

    CALL try_recurs_ext((p_level - 1));

EXCEPTION WHEN OTHERS THEN NULL;
END;
$procedure$;

CREATE OR REPLACE PROCEDURE try_crash_ext()
    LANGUAGE plpgsql
AS $procedure$
DECLARE
    doc archive;
    x record;
BEGIN AUTONOMOUS
RAISE NOTICE 'START';

SELECT *
INTO doc
FROM archive LIMIT 1;

BEGIN
    RAISE NOTICE 'Зашли в блок';
EXCEPTION    WHEN no_data_found THEN NULL;
END;

SELECT *
INTO doc
FROM archive a
WHERE a.id=1  LIMIT 1;

INSERT INTO t2 VALUES (1);
RAISE NOTICE 'FINISH';

call try_recurs_ext(1);

--perform postgres_fdw_disconnect_all();
exception
    when others then
        RAISE NOTICE 'УПАЛ!';
END;
$procedure$;


-- bin/psql --pset=pager=off -d 'test' -f .pgsql


-- PANIC into DB test:
call try_recurs_ext(2);

-- bin/psql --pset=pager=off -d 'test' -f .pgsql
```
Лог содержит PANIC
```text
2026-01-19 22:15:37.393 MSK [22071] STATEMENT:  call try_recurs_ext(2)
2026-01-19 22:15:37.393 MSK [22071] WARNING:  AbortSubTransaction while in ABORT state
2026-01-19 22:15:37.393 MSK [22071] CONTEXT:  PL/pgSQL function try_recurs_ext(integer) line 12 during exception cleanup
	SQL statement "CALL try_recurs_ext((p_level - 1))"
	PL/pgSQL function try_recurs_ext(integer) line 18 at CALL
2026-01-19 22:15:37.393 MSK [22071] STATEMENT:  call try_recurs_ext(2)
2026-01-19 22:15:37.393 MSK [22071] WARNING:  AbortSubTransaction while in ABORT state
2026-01-19 22:15:37.393 MSK [22071] CONTEXT:  PL/pgSQL function try_recurs_ext(integer) line 18 during exception cleanup
2026-01-19 22:15:37.393 MSK [22071] STATEMENT:  call try_recurs_ext(2)
2026-01-19 22:15:37.393 MSK [22071] ERROR:  missed cleaning up remote subtransaction at level 3
2026-01-19 22:15:37.393 MSK [22071] CONTEXT:  PL/pgSQL function try_recurs_ext(integer) line 18 during exception cleanup
2026-01-19 22:15:37.393 MSK [22071] STATEMENT:  call try_recurs_ext(2)
2026-01-19 22:15:37.393 MSK [22071] WARNING:  AbortSubTransaction while in ABORT state
2026-01-19 22:15:37.393 MSK [22071] ERROR:  missed cleaning up remote subtransaction at level 3
2026-01-19 22:15:37.393 MSK [22071] WARNING:  AbortSubTransaction while in ABORT state
2026-01-19 22:15:37.393 MSK [22071] ERROR:  missed cleaning up remote subtransaction at level 3
2026-01-19 22:15:37.393 MSK [22071] WARNING:  AbortSubTransaction while in ABORT state
2026-01-19 22:15:37.393 MSK [22071] ERROR:  missed cleaning up remote subtransaction at level 3
2026-01-19 22:15:37.393 MSK [22071] WARNING:  AbortSubTransaction while in ABORT state
2026-01-19 22:15:37.393 MSK [22071] ERROR:  missed cleaning up remote subtransaction at level 3
2026-01-19 22:15:37.393 MSK [22071] PANIC:  ERRORDATA_STACK_SIZE exceeded
```


#### Repeat by the task - [PGPRO-12972](https://jira.postgrespro.ru/browse/PGPRO-12972)

```sql
-- Oracle
drop table oratab;
create table oratab (id int);
insert into oratab(ID) SELECT LEVEL AS generated_number from dual connect by LEVEL <= 51;
commit;
```

```sql
-- Postgres
drop foreign table oratab;

create foreign table oratab (id int)
        server oradb
       options (schema 'C##FDW', table 'ORATAB');

do $$
    declare
        r record;
    begin
        for r in select id from oratab loop
                begin autonomous
                raise notice 'r = %', r;
                end;
            end loop;
    end $$;
```

#### Repeat by the task - this


Фрагмент приложенного лога содержащий сообщение о PANIC (postgresql-2024-12-24_215538.log): 

```text
2024-12-24 21:59:16.302 MSK [3301563] LOG:  connection received: host=10.248.37.212 port=60882
2024-12-24 21:59:16.304 MSK [3301563] LOG:  connection authorized: user=sys_cube database=etran
2024-12-24 21:59:22.158 MSK [3301563] WARNING:  GLOBAL is deprecated in temporary table creation at character 8
2024-12-24 21:59:22.158 MSK [3301563] QUERY:  CREATE GLOBAL TEMP TABLE if not exists get_linkdoc_tab
	      (
	        doc_id bigint,
	        doc_type varchar,
	        link_type varchar,
	        crt_date timestamp(0),
	        doc_type_id integer,
	        state varchar
	      ) ON COMMIT DELETE rows
2024-12-24 21:59:22.158 MSK [3301563] CONTEXT:  PL/pgSQL function "etran.pkg_doc_link".get_linkdocuments_xm(bigint) line 18 at SQL statement
	SQL statement "select "etran.pkg_doc_link".GET_LINKDOCUMENTS_XM($1);
	"
	PL/pgSQL function pkg_doc_app_func.run_linkeddocuments_app_func(bigint) line 25 at EXECUTE
	PL/pgSQL function pkg_xm_shell.getlinkeddocuments(bigint) line 9 at RETURN
2024-12-24 22:01:06.029 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.029 MSK [3301563]CONTEXT:  PL/pgSQL function "etran_stdp.pkg_message_utils".get_msgcnt(integer,integer,integer,integer,integer,character varying,integer) line 141 during exception cleanup
	PL/pgSQL function "etran.pkg_m410".get_u0(bigint,integer,character varying,integer,character varying,integer,integer,integer,integer,character varying,character varying,integer,integer,integer,integer,integer,integer,character varying,character varying,integer,integer,integer,integer,integer,integer,character varying,integer,integer,integer,integer,character varying,character varying,character varying,character varying,integer,timestamp without time zone,timestamp without time zone,integer,character varying,integer,etran.t_invoice) line 104 at assignment
	SQL statement "select x.p_msgnum
	        , x.p_sendtypetvk
	        , x.p_g_msgcnt
	        , x.p_res
	                                                                                     from "etran.pkg_m410".get_u0(
	          p_doc_id
	        , v_firststation_id
	        , v_firststationcode
	        , v_firstrailway_id
	        , v_instationcode
	        , v_inrusst_id
	        , v_groupdoc
	        , v_fromcountry_id
	        , v_contwnet
	        , v_doccode
	        , v_otprcode
	        , p_self_st_id
	        , p_user_workplace_id
	        , v_org_id
	        , p_user_id
	        , p_user_org_type_id
	        , p_msgcnt
	        , v_inv_infr_direction
	        , v_zhdya_tech_works
	        , v_is_motor_transport
	        , v_is_motor_transport_exp
	        , v_is_readr_import
	        , v_is_import_dosyl_inv
	        , v_rw_into_id
	        , v_rw_out_id
	        , v_joint_code_otpr
	        , v_snd_rezident
	        , v_rsv_rezident
	        , v_imtrans
	        , v_sendgroup
	        , v_u0p15z2
	        , v_isremonta_nasobpp
	        , v_fromidle
	        , v_imtrans_st_priem_exp
	        , v_st_code_out_not_empty
	        , v_imtrans_mmt
	        , v_mmt
	        , v_msgnum
	        , v_sendtypetvk
	        , v_g_msgcnt
	        , g_invoice_rec) x"
	PL/pgSQL function "etran.pkg_m410".get_m410(bigint,integer,character varying,integer,integer,integer,integer,integer,integer,character varying) line 1284 at SQL statement
	PL/pgSQL function sys_app_funcs.app_func_899(bigint,integer,integer,integer,integer,integer,integer,integer,integer,character varying) line 113 at assignment
	SQL statement "select t.p_M410             from sys_app_funcs.app_func_899(p_doc_id,"etran.pkg_inv_auto".cAutoUser_ID(),"etran.pkg_inv_auto".cAutoUserOrg_ID(),"etran.pkg_inv_auto".cAutoUserOrgType_ID(),"etran.pkg_inv_auto".cAutoUserWorkplace_ID(),null,null,1,0,null) t"
	PL/pgSQL function "etran.pkg_inv_auto".get_m410(bigint,character varying,integer) line 22 at SQL statement
	SQL statement "select t.p_m410, t.p_m409, t.p_priem_fio, t.p_priem_date, t.p_snd_rw_id
		                                                                     from "etran.pkg_inv_auto".GET_M410(p_doc_id, p_zhdya_tech_works=>v_ZHDYA_tech_works, p_state=>v_state) t"
	PL/pgSQL function "etran.pkg_inv_auto".auto_send_m410(bigint,integer,character varying,integer) line 12 at SQL statement
	SQL statement "SELECT "etran.pkg_inv_auto".AUTO_SEND_M410(cur.doc_id, v_new_load_way_for_410, v_ZHDYA_tech_works, v_state)"
	PL/pgSQL function "etran.pkg_inv_auto".do_aa_departure_send_410_job(integer,integer) line 179 at PERFORM
	SQL statement "CALL "etran.pkg_inv_auto".DO_AA_DEPARTURE_SEND_410_JOB(15, 6)"
	PL/pgSQL function inline_code_block line 3 at CALL
2024-12-24 22:01:06.030 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.030 MSK [3301563] CONTEXT:  PL/pgSQL function "etran.pkg_inv_auto".auto_send_m410(bigint,integer,character varying,integer) line 12 during exception cleanup
	SQL statement "SELECT "etran.pkg_inv_auto".AUTO_SEND_M410(cur.doc_id, v_new_load_way_for_410, v_ZHDYA_tech_works, v_state)"
	PL/pgSQL function "etran.pkg_inv_auto".do_aa_departure_send_410_job(integer,integer) line 179 at PERFORM
	SQL statement "CALL "etran.pkg_inv_auto".DO_AA_DEPARTURE_SEND_410_JOB(15, 6)"
	PL/pgSQL function inline_code_block line 3 at CALL
2024-12-24 22:01:06.030 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.030 MSK [3301563] CONTEXT:  PL/pgSQL function "etran.pkg_inv_auto".do_aa_departure_send_410_job(integer,integer) line 179 during exception cleanup
	SQL statement "CALL "etran.pkg_inv_auto".DO_AA_DEPARTURE_SEND_410_JOB(15, 6)"
	PL/pgSQL function inline_code_block line 3 at CALL
2024-12-24 22:01:06.030 MSK [3301563] ERROR:  missed cleaning up remote subtransaction at level 3
2024-12-24 22:01:06.030 MSK [3301563] CONTEXT:  PL/pgSQL function "etran.pkg_inv_auto".do_aa_departure_send_410_job(integer,integer) line 179 during exception cleanup
	SQL statement "CALL "etran.pkg_inv_auto".DO_AA_DEPARTURE_SEND_410_JOB(15, 6)"
	PL/pgSQL function inline_code_block line 3 at CALL
2024-12-24 22:01:06.030 MSK [3301563] STATEMENT:  do $$
	begin
	  call "etran.pkg_inv_auto".DO_AA_DEPARTURE_SEND_410_JOB(15, 6);
	end; $$
2024-12-24 22:01:06.030 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.030 MSK [3301563] ERROR:  missed cleaning up remote subtransaction at level 3
2024-12-24 22:01:06.030 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.030 MSK [3301563] ERROR:  missed cleaning up remote subtransaction at level 3
2024-12-24 22:01:06.030 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.030 MSK [3301563] ERROR:  missed cleaning up remote subtransaction at level 3
2024-12-24 22:01:06.030 MSK [3301563] WARNING:  AbortSubTransaction while in ABORT state
2024-12-24 22:01:06.030 MSK [3301563] ERROR:  missed cleaning up remote subtransaction at level 3
2024-12-24 22:01:06.030 MSK [3301563] PANIC:  ERRORDATA_STACK_SIZE exceeded

2024-12-24 22:01:26.589 MSK [2754] LOG:  server process (PID 3301563) was terminated by signal 6: Aborted
2024-12-24 22:01:26.589 MSK [2754] DETAIL:  Failed process was running: do $$
	begin
	  call "etran.pkg_inv_auto".DO_AA_DEPARTURE_SEND_410_JOB(15, 6);
	end; $$
2024-12-24 22:01:26.589 MSK [2754] LOG:  terminating any other active server processes

```

По коду находим что

Сообщение вида: PANIC:  ERRORDATA_STACK_SIZE exceeded исходит из кода: src/backend/utils/error/elog.c

```c++
static ErrorData *
get_error_stack_entry(void)
{
--snip--
		/* Wups, stack not big enough */
		errordata_stack_depth = -1; /* make room on stack */
		ereport(PANIC, (errmsg_internal("ERRORDATA_STACK_SIZE exceeded")));
--snip--
}
```

Сообщения вида: ERROR:  missed cleaning up remote subtransaction at level, 
может исходить только из кода: contrib/postgres_fdw/connection.c

```c++
static void
pgfdw_subxact_callback(SubXactEvent event, SubTransactionId mySubid,
					   SubTransactionId parentSubid, void *arg)
{
--snip--

		if (entry->xact_depth > curlevel)
			elog(ERROR, "missed cleaning up remote subtransaction at level %d",
				 entry->xact_depth);

--snip--
}
```

Получается проблема в логе идет от postgres_fdw и 
логи не содержат сведений о том что проблема ERRORDATA_STACK_SIZE exceeded возникает при использовании oracle_fdw.






#### By my makefile


```bash
export TASK=12242 
```


```bash
test "${TASK}" = "12242" && (make -s tree-show BRANCH=ent-master) || (echo; echo 'Err - env is not by task !!! ')
```


```bash
if [ "${TASK}" = "12242" ]; 
then
  make -s reset log configure2 do-install-world \
    BRANCH=origin/ent-17 \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
else 
  echo; echo 'Err - env is not by task !!! '
fi
```



```bash
HOME_MK=$(pwd)

cd $(make -s tree-ls-repo)/contrib && \
rm -rf oracle_fdw && \
git clone git@git.postgrespro.ru:pgpro-pkg/oracle_fdw.git oracle_fdw && \
cd oracle_fdw && \
git checkout master && \
cd ${HOME_MK}


#make -s do-all EXT=contrib/oracle_fdw

#if [ "${TASK}" = "12242" ]; 
#then
#  make -s do-install EXT=contrib/pageinspect
#  make -s do-install EXT=contrib/oracle_fdw
#else 
#  echo; echo 'Err - env is not by task !!! '
#fi
```

```bash
dolphin --new-window $(make -s tree-ls-repo)/contrib/oracle_fdw &
```

```bash
# Запуск make в репозитории проекта, это скачет версию для сборки 
make -s -C $(make -s tree-ls-repo)/contrib/oracle_fdw
```


```bash
# Копирование версии для сборки в дерево сборки ПГ
test -d $(make -s tree-ls-build)/contrib/oracle_fdw && (
  rm -rf $(make -s tree-ls-build)/contrib/oracle_fdw
  mkdir -p $(make -s tree-ls-build)/contrib/oracle_fdw
  cp -rp $(make -s tree-ls-repo)/contrib/oracle_fdw/oracle_fdw/* $(make -s tree-ls-build)/contrib/oracle_fdw/
)
```


```bash
# Установка путей к клиенту oracle
export PATH=/usr/lib/oracle/19.29/client64/bin:$PATH
export ORACLE_HOME=/usr/lib/oracle/19.29/client64
export TNS_ADMIN=$ORACLE_HOME/lib/network/admin
```

```bash
# Сборка расширения, перед сборкой установить путь к pg_config
make -s -C $(make -s tree-ls-build)/contrib/oracle_fdw PG_CONFIG=/home/jomikk/nodes/1/install/bin/pg_config
```



```bash
make -s do-install EXT=contrib/oracle_fdw
```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF


if [ "${TASK}" = "12242" ]; 
then
  make -se initdb start psql-f stop
else 
  echo; echo 'Err - env is not by task !!! '
fi
```



```bash
# Start
# ----------------------------------------------------------------------------------------------------------------------
echo $ORACLE_HOME
test "${TASK}" = "12242" && make -se start || echo 'Err - env is not by task !!! '
```

```bash
# SQL
# ----------------------------------------------------------------------------------------------------------------------
cat > .pgsql << EOF
select version(); 
select * from pg_config;
select * from oratab;
EOF

test "${TASK}" = "12242" && make -se psql-f || echo 'Err - env is not by task !!! '
```

```bash
# Stop
# ----------------------------------------------------------------------------------------------------------------------
test "${TASK}" = "12242" && make -se stop || echo 'Err - env is not by task !!! '
```

/home/jomikk/nodes/1/build/contrib/oracle_fdw/README.md


```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/nodes/1/ && (

  export LOG=./pgdata/postgresql.logfile 
  export CONF=./pgdata/postgresql.conf

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  
  ./install/bin/pg_ctl $(test -f ./pgdata/postmaster.pid && echo 'restart' || echo 'start' ) -D ./pgdata -l ${LOG}
) 
cd -
```

```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd ~/nodes/1/ && (
  test -f ./pgdata/postmaster.pid && ./install/bin/pg_ctl stop -D ./pgdata
)
cd -
```



#### Console of Postgres

```sql

-- Create extensions --------------------------------------------------------------------------------------------------
    
-- Показать все доступные расширения в базе данных
select * from pg_available_extensions;

create extension if not exists oracle_fdw;

-- Показать все установленные расширения в базе данных
select * from pg_extension;

-- Drop server by oracle_fdw ----------------------------------------------------------------------------------------

drop server if exists oradb cascade;

-- Create server by oracle_fdw ----------------------------------------------------------------------------------------
     
-- ok
create server oradb foreign data wrapper oracle_fdw
    options (dbserver 'conn1');

-- ok
-- create server oradb foreign data wrapper oracle_fdw
--     options (dbserver 'localhost:1521/free');

-- err
-- create server oradb foreign data wrapper oracle_fdw
--     options (dbserver 'conn1 as sysdba');

-- err
-- create server oradb foreign data wrapper oracle_fdw
--     options (dbserver '//localhost:1521/free as sysdba');


grant usage on foreign server oradb to jomikk;

create user mapping for jomikk
     server oradb
    options (user 'C##FDW', password '123456');

-- не работает, хотя команда отрабатывает
-- [HV00N] ERROR: connection for foreign table "oratab" cannot be authenticated
--   Detail: ORA-01017: invalid credential or not authorized; logon denied
-- create user mapping for jomikk
--      server oradb
--     options (user 'sys as sysdba'  , password '123456');
```

```sql

-- Create object database ---------------------------------------------------------------------------------------------

drop foreign table if exists ora_test;

create foreign table ora_test
(
  id        integer           options (key 'true')  not null,
  text      character varying(30),
  floating  double precision  not null
) server oradb options (schema 'C##FDW', table 'TEST');

-- Data ---------------------------------------------------------------------------------------------------------------

-- PostgreSQL: Генератор 1000 строк
insert into ora_test (id, text, floating)
select
    -- id от 1 до 1000
    g.id,
    -- текст случайной длины (до 30 символов)
    substr(md5(random()::text), 1, (random() * 30)::int),
    -- число с плавающей точкой от 0.0 до 100000.0
    (random() * 100000)::double precision
from
    generate_series(1, 1000) as g(id);


select * from ora_test;





```





#### Console of Oracle

```sql
-- В Oracle 23c появилась поддержка IF EXISTS
drop table if exists test;

create table test
(
    id       number(5) not null ,
    text     varchar2(30),
    floating number(7,2) not null
);

select * from test;


```







```text

function sys_utils.writelog(integer, integer, integer, text, bigint, vdocdescr => unknown) does not exist
 ������������ �������������������� �������������� 16911
 #{#
 "processid": 0,
 "messid": 74,
 "addtext": 
 " @ PL/pgSQL function \"etran.pkg_invoice_docflow_xm\".trg_app_func_16911(bigint,integer) line 49 at PERFORM
SQL statement \"select \"etran.pkg_invoice_docflow_xm\".trg_app_func_16911($2, $1)\"
PL/pgSQL function docs.triggerexecute(bigint,bigint,integer,integer,integer,integer,integer,integer,character varying,timestamp without time zone,bigint,integer,integer,bigint) line 46 at EXECUTE
SQL statement \"SELECT docs.triggerexecute(pdocid
 , vOper_ID
 , porgtypeid
 , porgid
 , ppostid
 , puserid
 , pworkplaceid
 , pvalue
 , vRemark
 , COALESCE(pfact_date, vCurTime/*sysdate()*/)
 , pnode
 , pAfterQuery => 1
 , pNewOperID => NULL)\"
PL/pgSQL function docs.f_stateecpsetdocoper(bigint,integer,integer,integer,integer,integer,integer,character varying,timestamp without time zone,bigint,character varying) line 238 at PERFORM
SQL statement \"SELECT poperid FROM docs.f_stateecpsetdocoper(pdocid, porgtypeid, porgid, ppostid, puserid, pworkplaceid, pvalue, premark, pfact_date, pnode, ptoken)\"
PL/pgSQL function docs.f_setdocoper(bigint,integer,integer,integer,integer,integer,integer,character varying,timestamp without time zone,bigint,character varying) line 5 at SQL statement
PL/pgSQL function docs.f_setdocflow(bigint,integer,integer,character varying,character varying,integer,integer,integer,integer,integer,timestamp without time zone,bigint) line 25 at assignment
SQL statement \"SELECT * FROM docs.f_setdocflow(pdocid => p_doc_id
                              , presultid => p_result_id
                              , popertypeid => p_oper_type_id
                              , pdoctoken => p_token
                              , premark => p_remark
                              , pfact_date => p_factdate)\"
PL/pgSQL function sys_app_funcs.app_func_23001(bigint,integer,character varying,character varying,timestamp without time zone) line 10 at SQL statement",
     "errortype": "2",
     "params":
     [
     "function sys_utils.writelog(integer, integer, integer, text, bigint, vdocdescr => unknown) does not exist
","16911"
     ]
 #}#

```
S




















