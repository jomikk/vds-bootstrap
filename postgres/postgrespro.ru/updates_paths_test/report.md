

### 1

```text
-- Test K --
thread : 1174 -> count points = 5
Trek:
  * e-9(1.6)
  * [1] ->  e-11(1.8)
  * [2] ->  e-12(1.9)
  * [3] ->  e-14(1.9.2)
  * [4] ->  e-18(1.13.1)
Unexpected error: CalledProcessError 

Command:
['/home/jomikk/work_dir/pg30/bin/psql', '--pset=pager=off', '-d', 'postgres', '-tAc', "alter extension pageinspect update to '1.13.1';"]
Output:

ERROR:  function hash_bitmap_info(regclass, bigint) does not exist
CONTEXT:  SQL statement "ALTER FUNCTION hash_bitmap_info(regclass, int8) PARALLEL RESTRICTED"
extension script file "pageinspect--1.10.1--1.11.1.sql", near line 23


The server was stopped by error or is was not running.

Launching a faulty version as :
/home/jomikk/work_dir/pg30/bin/pg_ctl -D /home/jomikk/work_dir/process_dir/data30 -l /home/jomikk/work_dir/pg30/data30/logfile start

Error by extension - - - - - - - - - - - - - - - - - - - - - - - - - -

-- End --
```

Запускаем,
```bash
/home/jomikk/work_dir/pg30/bin/pg_ctl -D /home/jomikk/work_dir/process_dir/data30 -l /home/jomikk/work_dir/pg30/data30/logfile start
```


```sql
select version();

select extversion from pg_extension where extname = 'pageinspect';

select *
  from pg_extension_update_paths('pageinspect')
 where source in ('1.9.2')
   and path is not null;


-- Err
alter extension pageinspect update to '1.13.1';

-- Ok
alter extension pageinspect update to '1.10.1';

-- Err
alter extension pageinspect update to '1.11.1';
alter extension pageinspect update to '1.13.1';

-- But, that OK !!!
drop extension pageinspect;
create extension pageinspect version '1.9.2';
alter extension pageinspect update to '1.10.1';
alter extension pageinspect update to '1.11.1';
alter extension pageinspect update to '1.13.1';
```

```bash
/home/jomikk/work_dir/pg30/bin/psql postgres -c '\x' -c "SELECT p.proname, p.pronamespace, p.proowner, p.prolang, p.procost,
        p.prorows, p.provariadic, p.prosupport, p.prokind, p.prosecdef,
        p.proleakproof, p.proisstrict, p.proretset, p.provolatile,
        p.proparallel, p.pronargs, p.pronargdefaults, p.prorettype,
        p.proargtypes, p.proallargtypes, p.proargmodes, p.proargnames,
        p.proargdefaults, p.protrftypes, p.prosrc, p.probin,
        pg_get_functiondef(p.oid), p.proconfig, p.proacl
 FROM pg_catalog.pg_extension AS e INNER JOIN
      pg_catalog.pg_depend AS d ON (d.refobjid = e.oid) INNER JOIN
      pg_catalog.pg_proc AS p ON (p.oid = d.objid)
 WHERE d.deptype = 'e' AND e.extname = 'pageinspect' ORDER BY proname;"  > pageinspect_1_13_1_functions_18_new_ok.txt

```



### 2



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
# cp -r  ~/work_dir/pg16/data16 ~/work_dir/process_dir/data16
# cp -r  ~/work_dir/pg17/data17 ~/work_dir/process_dir/data17
# cp -r  ~/work_dir/pg18/data18 ~/work_dir/process_dir/data18
# ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data17 -B ~/work_dir/pg18/bin -b ~/work_dir/pg17/bin
# ~/work_dir/pg18/bin/pg_upgrade -D ~/work_dir/process_dir/data18 -d ~/work_dir/process_dir/data16 -B ~/work_dir/pg18/bin -b ~/work_dir/pg16/bin
```


```bash
old=9 
new=15

rm -rf ~/work_dir/process_dir/data${old} && cp -r  ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
rm -rf ~/work_dir/process_dir/data${new} && cp -r  ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}

~/work_dir/pg${new}/bin/pg_upgrade -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin
```

```text
jomikk@fedora:updates_paths_test$ old=9 
jomikk@fedora:updates_paths_test$ new=15
jomikk@fedora:updates_paths_test$ rm -rf ~/work_dir/process_dir/data${old} && cp -r  ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
jomikk@fedora:updates_paths_test$ rm -rf ~/work_dir/process_dir/data${new} && cp -r  ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}
jomikk@fedora:updates_paths_test$ ~/work_dir/pg${new}/bin/pg_upgrade -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin
Performing Consistency Checks
-----------------------------
Checking cluster versions                                   ok
...                                                         ok

ICU locale values for database "template1" do not match:  old "en_US.UTF-8", new "en-US"
Failure, exiting
```

```text
-- Test --
STDOUT: 
20251023_091344_196936; 15d40086-e244-4a68-8057-81166494937c
ent, ext :  9 1.6
         *  9  ->  15
Traceback (most recent call last):
  File "/home/jomikk/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/PgPro.py", line 188, in __execute
    result = subprocess.run(
        self.command,
    ...<4 lines>...
        check=True
    )
  File "/usr/lib64/python3.13/subprocess.py", line 577, in run
    raise CalledProcessError(retcode, process.args,
                             output=stdout, stderr=stderr)
subprocess.CalledProcessError: Command '['/home/jomikk/work_dir/pg15/bin/pg_upgrade', '-D', '/home/jomikk/work_dir/process_dir/data15', '-d', '/home/jomikk/work_dir/process_dir/data9', '-B', '/home/jomikk/work_dir/pg15/bin', '-b', '/home/jomikk/work_dir/pg9/bin']' returned non-zero exit status 1.                                                                                                                 

During handling of the above exception, another exception occurred:
```



