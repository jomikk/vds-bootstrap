
[Сайт PGBuildFarm](https://buildfarm.postgresql.org/) 
[Исходный код PGBuildFarm](https://github.com/PGBuildFarm)

ППГ
[pgfarm-server](https://git.postgrespro.ru/pgpro-dev/pgfarm-server)
[pgfarm-client](https://git.postgrespro.ru/pgpro-dev/pgfarm-client)

[Confluence: Тестирование](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=228069586)
[Confluence: PostgreSQL Buildfarm](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=3735945)


[PostgreSQL Build Farm Client](https://github.com/PGBuildFarm/client-code)

For Repo
```bash
   cd \
&& cd Development/Repo/github.com/ \
&& git clone git@github.com:PGBuildFarm/client-code.git ./PGBuildFarm/client-code
```

For launch
```bash
cd && git clone git@github.com:PGBuildFarm/client-code.git ~/bf/client
```
[PostgreSQL Build Farm Server](https://github.com/PGBuildFarm/server-code)

For Repo
```bash
   cd \
&& cd Development/Repo/github.com/ \
&& git clone git@github.com:PGBuildFarm/server-code.git ./PGBuildFarm/server-code
```

For launch
```bash
cd && git clone git@github.com:PGBuildFarm/server-code.git ~/bf/server
```

### Client

```bash
cd ${PG_GIT}
git fetch --all
git checkout REL_18_STABLE
git status

cd ~/bf/client && cp build-farm.conf.sample build-farm.conf

#add to build-farm.conf:
#	git_keep_mirror => 0,              # manage a git mirror in the build root
#
#	scmrepo => "~/Development/Repo/github.com/postgres/postgres",   # default is community repo for either type

cd ~/bf/client && ./run_build.pl --nosend --nostatus --verbose
```

### Server

```bash
sudo dnf install httpd -y
```



```text
jomikk@fedora:~$ sudo systemctl enable httpd
[sudo] password for jomikk: 
Created symlink '/etc/systemd/system/multi-user.target.wants/httpd.service' → '/usr/lib/systemd/system/httpd.service'.
jomikk@fedora:~$ sudo systemctl start httpd
jomikk@fedora:~$ 
jomikk@fedora:~$ 
jomikk@fedora:~$ sudo systemctl status httpd
● httpd.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/httpd.service; enabled; preset: disabled)
    Drop-In: /usr/lib/systemd/system/service.d
             └─10-timeout-abort.conf
     Active: active (running) since Thu 2025-11-13 12:08:03 MSK; 3s ago
 Invocation: 05d009720e7042758415a0bfbd7767f1
       Docs: man:httpd.service(8)
   Main PID: 214708 (httpd)
     Status: "Started, listening on: port 80"
      Tasks: 177 (limit: 37703)
     Memory: 13.9M (peak: 15M)
        CPU: 46ms
     CGroup: /system.slice/httpd.service
             ├─214708 /usr/sbin/httpd -DFOREGROUND
             ├─214711 /usr/sbin/httpd -DFOREGROUND
             ├─214712 /usr/sbin/httpd -DFOREGROUND
             ├─214713 /usr/sbin/httpd -DFOREGROUND
             └─214714 /usr/sbin/httpd -DFOREGROUND

Nov 13 12:08:02 fedora systemd[1]: Starting httpd.service - The Apache HTTP Server...
Nov 13 12:08:03 fedora (httpd)[214708]: httpd.service: Referenced but unset environment variable evaluates to an empty string: OPTIONS
Nov 13 12:08:03 fedora httpd[214708]: AH00558: httpd: Could not reliably determine the server's fully qualified domain name, using fe80::c88f:5802:8171:b46e%wlp0s20f3. Set the 'ServerNam>
Nov 13 12:08:03 fedora httpd[214708]: Server configured, listening on: port 80
Nov 13 12:08:03 fedora systemd[1]: Started httpd.service - The Apache HTTP Server.
jomikk@fedora:~$ 


sudo cp -f ~/bf/server/htdocs/* /var/www/html/

sudo systemctl start httpd

localhost:80




sudo vi /etc/httpd/conf/httpd.conf
c
cp /etc/httpd/conf/httpd.conf /home/jomikk/bf/server/sample-web-configs/httpd~.conf

cp -f /home/jomikk/bf/server/sample-web-configs/httpd.conf /etc/httpd/conf/httpd.conf

sudo cp -f /home/jomikk/bf/server/sample-web-configs/httpd~.conf /etc/httpd/conf/httpd.conf
```


/home/pgbuildfarm/website/bfrest/script/bfrest_fastcgi.pl -processes 3 -user pgbuildfarm-web -group pgbuildfarm-web -initial-env
BFConfDir=/home/pgbuildfarm/website

~/bf/server/website/bfrest/script/bfrest_fastcgi.pl -processes 3 -user pgbuildfarm-web -group pgbuildfarm-web -initial-env BFConfDir=~/bf/server/website


perl -I/home/jomikk/bf/server/perl5/ show_status.pl

```txt
jomikk@fedora:github.com$ cd postgres/postgres
jomikk@fedora:postgres$ 
jomikk@fedora:postgres$ 
jomikk@fedora:postgres$ git fetch --allc
remote: Enumerating objects: 9692, done.
remote: Counting objects: 100% (6234/6234), done.
remote: Compressing objects: 100% (54/54), done.
remote: Total 9692 (delta 6203), reused 6206 (delta 6180), pack-reused 3458 (from 1)
Receiving objects: 100% (9692/9692), 17.43 MiB | 603.00 KiB/s, done.
Resolving deltas: 100% (8228/8228), completed with 1839 local objects.
From github.com:postgres/postgres
   8fbd1f8ea2e..89df812eb89  REL_13_STABLE -> origin/REL_13_STABLE
   db900ec358b..4ef048f34d2  REL_14_STABLE -> origin/REL_14_STABLE
   c8ed1605056..608566bf17c  REL_15_STABLE -> origin/REL_15_STABLE
   97527a5e68d..ecb884b58ef  REL_16_STABLE -> origin/REL_16_STABLE
   f7f9c5d6581..a00c9618bf2  REL_17_STABLE -> origin/REL_17_STABLE
   176002c5bfa..f024dee6619  REL_18_STABLE -> origin/REL_18_STABLE
   8e5b92928d2..d36acd6f5c9  master        -> origin/master
 * [new tag]                 REL_13_23     -> REL_13_23
 * [new tag]                 REL_14_20     -> REL_14_20
 * [new tag]                 REL_15_15     -> REL_15_15
 * [new tag]                 REL_16_11     -> REL_16_11
 * [new tag]                 REL_17_7      -> REL_17_7
 * [new tag]                 REL_18_0      -> REL_18_0
 * [new tag]                 REL_18_1      -> REL_18_1
jomikk@fedora:postgres$ git branch 
  1
  2
  REL_15_STABLE
  REL_17_5
  REL_18_STABLE
* build
  global-unique-index
  master
jomikk@fedora:postgres$ git checkout REL_18_STABLE
Switched to branch 'REL_18_STABLE'

mv to /home/jomikk/bf/client

build-farm.conf:
	git_keep_mirror => 0,              # manage a git mirror in the build root

	scmrepo => '/home/jomikk/Development/Repo/github.com/postgres/postgres',   # default is community repo for either type


cd ~/bf/client && ./run_build.pl --nosend --nostatus --verbose

Wed Nov 12 22:24:38 2025: buildfarm run for CHANGEME:HEAD starting
CHANGEME:HEAD          [22:24:38] checking out source ...
CHANGEME:HEAD          [22:24:39] checking if build run needed ...
CHANGEME:HEAD          [22:24:39] copying source to pgsql.build ...
CHANGEME:HEAD          [22:24:39] running configure ...
CHANGEME:HEAD          [22:24:53] running build ...
CHANGEME:HEAD          [22:29:23] running basic regression tests ...
CHANGEME:HEAD          [22:29:58] running make contrib ...
CHANGEME:HEAD          [22:30:27] running make testmodules ...
CHANGEME:HEAD          [22:30:32] running install ...
CHANGEME:HEAD          [22:30:34] running make contrib install ...
CHANGEME:HEAD          [22:30:34] running testmodules install ...
CHANGEME:HEAD          [22:30:35] running make check miscellaneous modules ...
CHANGEME:HEAD          [22:30:46] setting up db cluster (C)...
CHANGEME:HEAD          [22:30:47] starting db (C)...
CHANGEME:HEAD          [22:30:48] running installcheck (C)...
CHANGEME:HEAD          [22:32:14] restarting db (C)...
CHANGEME:HEAD          [22:32:16] running make isolation check ...
CHANGEME:HEAD          [22:32:50] restarting db (C)...
CHANGEME:HEAD          [22:32:52] running make PL installcheck (C)...
CHANGEME:HEAD          [22:32:55] restarting db (C)...
CHANGEME:HEAD          [22:32:57] running make contrib installcheck (C)...
CHANGEME:HEAD          [22:33:20] restarting db (C)...
CHANGEME:HEAD          [22:33:22] running make test-modules installcheck (C)...
CHANGEME:HEAD          [22:33:29] stopping db (C)...
CHANGEME:HEAD          [22:33:29] running make ecpg check ...
CHANGEME:HEAD          [22:33:39] OK
Branch: HEAD
All stages succeeded

```
