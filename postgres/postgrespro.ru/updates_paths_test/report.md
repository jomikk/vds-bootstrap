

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
* 9 11
ent, ext :  11 1.8
* 11 13
ent, ext :  13 1.9.1
* 13 17
ent, ext :  17 1.9.2
* 17 18
Traceback (most recent call last):
  File "/home/jomikk/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/PgPro.py", line 188, in __execute
    result = subprocess.run(
        self.command,
    ...<4 lines>...
        check=True
    )
    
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