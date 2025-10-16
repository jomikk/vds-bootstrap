# С lang

Description as work whit [**gcc**](https://gcc.gnu.org) by Windows on Windows and Linux.

## w64devkit

[w64devkit](https://www.mingw-w64.org/downloads/#w64devkit) 
is a portable C and C++ development kit for x64 (and x86) Windows.

Included tools:

+ mingw-w64 **GCC** : compilers, linker, assembler
+ GDB : debugger
+ GNU Make : standard build tool
+ busybox-w32 : standard unix utilities, including sh
+ Vim : powerful text editor
+ Universal Ctags : source navigation
+ NASM : x86 assembler
+ Cppcheck : static code analysis

The toolchain includes pthreads, C++11 threads, and OpenMP. 
All included runtime components are static.

[GitHub](https://github.com/skeeto/w64devkit/releases) releases of installation.

[Folder](..\os\windows\windows-folder-of-apps-by-installation-context.md) of app is **%LocalAppData%\Programs\w64devkit**

For launch **w64devkit** from any folder do it next step.

Empty file **w64devkit.ini** need rename  **~w64devkit.ini**

Create a **bat**  file with the following content:

```cmd
set W64DEVKIT_HOME=%LocalAppData%\Programs\w64devkit

type %W64DEVKIT_HOME%\~w64devkit.ini > %W64DEVKIT_HOME%\w64devkit.ini

echo home=%cd% >> %W64DEVKIT_HOME%\w64devkit.ini

%W64DEVKIT_HOME%\w64devkit.exe
```

## Docker

### PowerShell

Set  user environment variables

CLANG="C:\imikhaylovskiy.job\c-lang"

Первый раз так в PowerShell 

```
docker run -it --name gcc.v13  -v ${env:CLANG}/gcc.docker:/usr/src/c -w /usr/src/c gcc:13.2 
```

потом

```
docker start gcc.v13

docker exec -it gcc.v13 bash

docker stop gcc.v13
```

PS />  Get-Item -Path Env:CLANG

PS />  docker run -it --name gcc.v13  -v C:\imikhaylovskiy.job\c-lang\gcc.docker\src:/usr/src -w /usr/src gcc:13.2

PS />  docker start gcc.v13

PS />  docker exec -it gcc.v13 gcc -std=c89 test1.c -o test1

PS />  docker exec -it gcc.v13 ls
test1  test1.c

PS />  docker exec -it gcc.v13 ./test1

PS />  docker stop gcc.v13

Launch **bash** into powershell:

```powershell
PS />  docker exec -it gcc.v13 bash
```


настройка свойств рабочего пространства VSCode для работы с Си и вомпиляции под виндовс.

```json
{
	"folders": [
		{
			"path": "."
		}
	],
	"settings": {
		
		"terminal.integrated.profiles.windows": {
		    "Gcc.w64devkit": {
                "path": "C:\\fp\\gcc\\w64devkit\\w64devkit.exe",
                "icon": "terminal-cmd"
            }
	    },

	    "terminal.integrated.defaultProfile.windows": "Gcc.w64devkit"
	}



}

```

Под gcc в docker под линукс

```json
{
	"folders": [
		{
			"path": "."
		}
	],
	"settings": {
		
		"terminal.integrated.profiles.windows": {
		    "Gcc.Docker": {
                "path": "docker run -it --name gcc.v13  -v "%CLANG%"/gcc.docker:/usr/src/capp gcc:13.2",
                "icon": "terminal-cmd"
            }
	    },

	    "terminal.integrated.defaultProfile.windows": "Gcc.Docker"
	}



}

```



PS />  Get-Item -Path Env:CLANG

PS />  docker run -it --name gcc.v13  -v C:\imikhaylovskiy.job\c-lang\gcc.docker\src:/usr/src -w /usr/src gcc:13.2

PS />  docker start gcc.v13

PS />  docker exec -it gcc.v13 gcc -std=c89 test1.c -o test1

PS />  docker exec -it gcc.v13 ls
test1  test1.c

PS />  docker exec -it gcc.v13 ./test1

PS />  docker stop gcc.v13


# вариант запустить баш и там все делать.
PS />  docker exec -it gcc.v13 bash


# Let, this your program
```
#include<stdio.h>

int main()
{
    int c;
    printf("Hello c - lang\n");
    while ((c =  getchar()) != EOF)
    {
        printf("%2x ",c);
    }
    return 0;
}

```

# Then, string of compile is it
PS />  docker exec -it gcc.v13 gcc -std=c89 test2.c -o test2

# You need a wrapper in the form of a bash script

```
#!/bin/bash

./test2<test.sqlite
```

# And then run as
PS />  docker exec -it gcc.v13 ./test2.sh


# Компиляция sqlite

```
PS />  docker exec -it gcc.v13 gcc shell.c sqlite3.c -lpthread -ldl -lm -o sqlite3
PS />
PS />  docker exec -it gcc.v13 ./sqlite3 test.sqlite
SQLite version 3.45.1 2024-01-30 16:01:20
Enter ".help" for usage hints.
sqlite>
sqlite> create table tbl1(one text, two int);
sqlite>
sqlite> insert into tbl1 values('hello!',10);
sqlite> insert into tbl1 values('hello!',20);
sqlite>
sqlite>
sqlite> select * from tbl1;
hello!|10
hello!|20
sqlite> .mode columns
sqlite> .headers on
sqlite> select * from tbl1;
one     two
------  ---
hello!  10
hello!  20
sqlite>
sqlite> .exit
PS />
```


 

