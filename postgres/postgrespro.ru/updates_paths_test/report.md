

```text

-- Test --
STDOUT: 
[1] ent, ext :  10 1.6
[1] ent, ext :  18 1.7
[1] ent, ext :  18 1.12
[1] ent, ext :  18 1.12
[1] ent, ext :  18 1.13.1
❌ Найдены различия:
1033,1035c1033,1035
< proallargtypes     | {17,3220,21,21,23,23,23,23,21,28}
< proargmodes        | {i,o,o,o,o,o,o,o,o,o}
< proargnames        | {page,lsn,checksum,flags,lower,upper,special,pagesize,version,prune_xid}
---
> proallargtypes     | {17,3220,21,21,23,23,23,23,21,28,28,28}
> proargmodes        | {i,o,o,o,o,o,o,o,o,o,o,o}
> proargnames        | {page,lsn,checksum,flags,lower,upper,special,pagesize,version,xid_base,multi_base,prune_xid}
1040c1040
< pg_get_functiondef | CREATE OR REPLACE FUNCTION public.page_header(page bytea, OUT lsn pg_lsn, OUT checksum smallint, OUT flags smallint, OUT lower integer, OUT upper integer, OUT special integer, OUT pagesize integer, OUT version smallint, OUT prune_xid xid)                                                                                                                                                            +
---
> pg_get_functiondef | CREATE OR REPLACE FUNCTION public.page_header(page bytea, OUT lsn pg_lsn, OUT checksum smallint, OUT flags smallint, OUT lower integer, OUT upper integer, OUT special integer, OUT pagesize integer, OUT version smallint, OUT xid_base xid, OUT multi_base xid, OUT prune_xid xid)                                                                                                                      +


-- End --

```

```text

$ python3 TestingExt.py

-- Test --
STDOUT: 
ent, ext :  9 1.6
* 9 18
ent, ext :  18 1.6
* 18 18
ent, ext :  18 1.7
* 18 18
ent, ext :  18 1.10
* 18 18
ent, ext :  18 1.10.1
* 18 18
ent, ext :  18 1.11
* 18 18
ent, ext :  18 1.11.1
* 18 18
ent, ext :  18 1.12.1
* 18 18
ent, ext :  18 1.13
✅ Файлы идентичны
* 18 18

-- End --

-- Test --
STDOUT: 
ent, ext :  9 1.6
* 9 11
ent, ext :  11 1.5
* 11 16
ent, ext :  16 1.6
* 16 16
ent, ext :  16 1.6
* 16 16
ent, ext :  16 1.9
* 16 16
ent, ext :  16 1.9.2
* 16 16
ent, ext :  16 1.12.2
* 16 16
ent, ext :  16 1.12.2
* 16 18
ent, ext :  18 1.13
✅ Файлы идентичны
* 18 18

-- End --

-- Test --
STDOUT: 
ent, ext :  9 1.6
* 9 10
ent, ext :  10 1.6
* 10 18
ent, ext :  18 1.11.1
* 18 18
ent, ext :  18 1.12.1
* 18 18
ent, ext :  18 1.12.1
* 18 18
ent, ext :  18 1.13
✅ Файлы идентичны
* 18 18

-- End --

-- Test --
STDOUT: 
ent, ext :  9 1.6
* 9 11
ent, ext :  11 1.7
* 11 18
ent, ext :  18 1.13
✅ Файлы идентичны
* 18 18

-- End --

-- Test --
STDOUT: 
ent, ext :  9 1.6
* 9 18
ent, ext :  18 1.6
* 18 18
ent, ext :  18 1.10
* 18 18
ent, ext :  18 1.13
✅ Файлы идентичны
* 18 18

-- End --
```

```text
-- Test --
STDOUT: 
ent, ext :  9 1.6
 * 9 -> 11
ent, ext :  11 1.8
 * 11 -> 13
ent, ext :  13 1.9.1
 * 13 -> 17
ent, ext :  17 1.9.2
 * 17 -> 18

    
/work_dir/process_dir/data18/pg_upgrade_output.d/20251020T230903.537/log/
2025-10-20 23:09:06.264 MSK [301473] LOG:  checkpoint starting: immediate force wait
2025-10-20 23:09:06.268 MSK [301473] LOG:  checkpoint complete: wrote 81 buffers (0.5%), wrote 3 SLRU buffers; 0 WAL file(s) added, 0 removed, 0 recycled; write=0.003 s, sync=0.001 s, total=0.004 s; sync files=0, longest=0.000 s, average=0.000 s; distance=340 kB, estimate=340 kB; lsn=0/C055360, redo lsn=0/C0552F0
2025-10-20 23:09:06.299 MSK [301473] LOG:  checkpoint starting: immediate force wait
2025-10-20 23:09:06.305 MSK [301473] LOG:  checkpoint complete: wrote 18 buffers (0.1%), wrote 1 SLRU buffers; 0 WAL file(s) added, 0 removed, 0 recycled; write=0.005 s, sync=0.001 s, total=0.006 s; sync files=0, longest=0.000 s, average=0.000 s; distance=2 kB, estimate=306 kB; lsn=0/C055C98, redo lsn=0/C055C20
2025-10-20 23:09:06.316 MSK [301489] ERROR:  ICU locale cannot be specified unless locale provider is ICU
2025-10-20 23:09:06.316 MSK [301489] STATEMENT:  CREATE DATABASE "template1" WITH TEMPLATE = template0 OID = 1 STRATEGY = FILE_COPY ENCODING = 'SQL_ASCII' LOCALE_PROVIDER = libc LOCALE = 'C' ICU_LOCALE = 'C';

```

```text
-- Test --
STDOUT: 
ent, ext :  9 1.6
* 9 13
ent, ext :  13 1.7
* 13 17
ent, ext :  17 1.10
* 17 17
ent, ext :  17 1.12
* 17 17
ent, ext :  17 1.12
* 17 18
Traceback (most recent call last):
  File "/home/jomikk/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/PgPro.py", line 188, in __execute
    result = subprocess.run(
        self.command,
    ...<4 lines>...
```

### Karina

```text
$ cp -r  ~/work_dir/pg17/data17 ~/work_dir/process_dir/data17
$ cp -r  ~/work_dir/pg18/data18 ~/work_dir/process_dir/data18
$ ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data17 -B ~/work_dir/pg18/bin -b ~/work_dir/pg17/bin
Performing Consistency Checks
-----------------------------
Checking cluster versions                                     ok
Checking cluster editions                                     ok
Checking database connection settings                         ok
Checking database user is the install user                    ok
Checking for prepared transactions                            ok
Checking for contrib/isn with bigint-passing mismatch         ok
Checking for valid logical replication slots                  ok
Checking for subscription state                               ok
Checking data type usage                                      ok
Creating dump of global objects                               ok
Creating dump of database schemas                             
                                                              ok
Checking for presence of required libraries                   ok
Checking database user is the install user                    ok
Checking for prepared transactions                            ok
Checking for new cluster tablespace directories               ok

If pg_upgrade fails after this point, you must re-initdb the
new cluster before continuing.

Performing Upgrade
------------------
Setting locale and encoding for new cluster                   ok
Analyzing all rows in the new cluster                         ok
Freezing all rows in the new cluster                          ok
Deleting files from new pg_xact                               ok
Copying old pg_xact to new server                             ok
Setting oldest XID for new cluster                            ok
Setting next transaction ID and epoch for new cluster         ok
Deleting files from new pg_multixact/offsets                  ok
Copying old pg_multixact/offsets to new server                ok
Deleting files from new pg_multixact/members                  ok
Copying old pg_multixact/members to new server                ok
Setting next multixact ID and offset for new cluster          ok
Resetting WAL archives                                        ok
Setting frozenxid and minmxid counters in new cluster         ok
Restoring global objects in the new cluster                   ok
Restoring database schemas in the new cluster                 
  template1                                                   
*failure*

Consult the last few lines of "~/work_dir/process_dir/data18/pg_upgrade_output.d/20251021T121556.952/log/pg_upgrade_dump_1.log" for
the probable cause of the failure.
Failure, exiting


file: [~/work_dir/process_dir/data18/pg_upgrade_output.d/20251021T121556.952/log/pg_upgrade_dump_1.log]

command: "/home/jomikk/work_dir/pg18/bin/pg_dump" --host /home/jomikk/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test --port 50432 --username jomikk --schema-only --quote-all-identifiers --binary-upgrade --format=custom  --no-sync --file="/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251021T121556.952/dump/pg_upgrade_dump_1.custom" 'dbname=template1' >> "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251021T121556.952/log/pg_upgrade_dump_1.log" 2>&1


command: "/home/jomikk/work_dir/pg18/bin/pg_restore" --host /home/jomikk/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test --port 50432 --username jomikk --clean --create --exit-on-error --verbose --transaction-size=1000 --dbname postgres "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251021T121556.952/dump/pg_upgrade_dump_1.custom" >> "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251021T121556.952/log/pg_upgrade_dump_1.log" 2>&1
pg_restore: connecting to database for restore
pg_restore: connected to "postgres" database of Postgres Pro cluster with version: Postgres Pro (enterprise) 18devel.1 on x86_64-pc-linux-gnu, compiled by gcc (GCC) 13.4.0, 64-bit
pg_restore: connected to "postgres" database of Postgres Pro cluster with edition: enterprise
pg_restore: dropping DATABASE PROPERTIES template1
pg_restore: dropping DATABASE template1
pg_restore: creating DATABASE "template1"
pg_restore: while PROCESSING TOC:
pg_restore: from TOC entry 4511; 1262 1 DATABASE template1 jomikk
pg_restore: error: could not execute query: ERROR:  ICU locale cannot be specified unless locale provider is ICU
Command was: CREATE DATABASE "template1" WITH TEMPLATE = template0 OID = 1 STRATEGY = FILE_COPY ENCODING = 'SQL_ASCII' LOCALE_PROVIDER = libc LOCALE = 'C' ICU_LOCALE = 'C';




$ cp -r  ~/work_dir/pg16/data16 ~/work_dir/process_dir/data16
$ rm -rf ~/work_dir/process_dir/data18
$ cp -r  ~/work_dir/pg18/data18 ~/work_dir/process_dir/data18
$ ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data16 -B ~/work_dir/pg18/bin -b ~/work_dir/pg16/bin
Performing Consistency Checks
-----------------------------
Checking cluster versions                                     ok
Checking cluster editions                                     ok
Checking database connection settings                         ok
Checking database user is the install user                    ok
Checking for prepared transactions                            ok
Checking for contrib/isn with bigint-passing mismatch         ok
Checking data type usage                                      ok
Creating dump of global objects                               ok
Creating dump of database schemas                             
                                                              ok
Checking for presence of required libraries                   ok
Checking database user is the install user                    ok
Checking for prepared transactions                            ok
Checking for new cluster tablespace directories               ok

If pg_upgrade fails after this point, you must re-initdb the
new cluster before continuing.

Performing Upgrade
------------------
Setting locale and encoding for new cluster                   ok
Analyzing all rows in the new cluster                         ok
Freezing all rows in the new cluster                          ok
Deleting files from new pg_xact                               ok
Copying old pg_xact to new server                             ok
Renaming files in pg_xact directory                           ok
Setting oldest XID for new cluster                            ok
Setting next transaction ID and epoch for new cluster         ok
Deleting files from new pg_multixact/offsets                  ok
Copying old pg_multixact/offsets to new server                ok
Renaming files in pg_multixact/offsets directory              ok
Deleting files from new pg_multixact/members                  ok
Copying old pg_multixact/members to new server                ok
Renaming files in pg_multixact/members directory              ok
Setting next multixact ID and offset for new cluster          ok
Resetting WAL archives                                        ok
Setting frozenxid and minmxid counters in new cluster         ok
Restoring global objects in the new cluster                   ok
Restoring database schemas in the new cluster                 
                                                              ok
Copying user relation files                                   
                                                              ok
Setting next OID for new cluster                              ok
Sync data directory to disk                                   ok
Creating script to delete old cluster                         ok
Checking for extension updates                                ok

Upgrade Complete
----------------
Optimizer statistics are not transferred by pg_upgrade.
Once you start the new server, consider running:
    /home/jomikk/work_dir/pg18/bin/vacuumdb --all --analyze-in-stages
Running this script will delete the old cluster's data files:
    ./delete_old_cluster.sh
    
    
подниму посмотрю что в pg_settings есть, полуается надо посмотреть что от версии к версии было при CREATE DATABASE "template1" и клю



```









