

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



