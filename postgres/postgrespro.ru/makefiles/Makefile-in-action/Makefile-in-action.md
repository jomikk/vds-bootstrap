[20-11-2025]

### Подготовка

```bash
cd /home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/makefiles/Makefile-in-action
# Сделать чистый репозиторий, показать склонированный только что проект, далее используем тот что будем изменять?!
dolphin --new-window /home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/makefiles/ &
```

![img](./images/step-vert.png)

# Презентация:

![img](./images/begin.png)

![img](./images/step-vert.png)


## Происхождеие Makefile 

### Слайд 1

Корень склонированного репозитория содержит один небольшой Makefile и немного дополнительных файлов.

![img](./images/root-cloned-repo.png)

исполние make требует провести настройку перед использованием утилиты make.

```text
$ make
You need to run the 'configure' program first. Please see
<https://www.postgresql.org/docs/devel/installation.html>
make: *** [Makefile:21: all] Error 1
```

```bash
dolphin --new-window /home/jomikk/a/github.com/postgres/postgres/ &
```


![img](./images/step-vert.png)

### Слайд 2

autoconf - генерирует скрипты оболочки Bourne для настройки пакетов исходного кода с использованием шаблонов и макроса `m4'.

autoheader - генерирует шаблон заголовочного файла, совместимый с C/C++, из различных конструкций в configure.ac.

![autotools](./images/autotools.png)

```bash
dolphin --new-window /home/jomikk/a/github.com/postgres/postgres/ &
```



![img](./images/step-vert.png)


### Слайд 3

automake - генерирует стандартные шаблоны make-файлов (с именем Makefile.in) из файлов высокоуровневых спецификаций сборки (с именем Makefile.am).

libtool - разрешает проблемы собрки разделяемых библиотек на разных платформах *nix.

![img](./images/automake.png)

![img](./images/copyright.png)

```bash
dolphin --new-window /home/jomikk/github.com/postgres/postgres/ &
```

![img](./images/step-vert.png)

### Слайд 4

![img](./images/running-configure.png)

![img](./images/step-vert.png)

### Слайд 5

![img](./images/prefix-variables.png)

![img](./images/step-vert.png)


### Слайд 6

![img](./images/root-configure-repo.png)

![img](./images/root-configure-repo2.png)

![img](./images/step-vert.png)

### Слайд 7

# Rules

![img](./images/rules.png)

# Variables and Macros

# Functions

# Commands

![img](./images/step-vert.png)

### Слайд 8

#### Практика


```bash
make -sf mpg.mk
```

```bash
make -sf mpg.mk REPO=~ 
```

```bash
REPO=~ make -sf mpg.mk 
```

```bash
REPO=~ make -sf mpg.mk -e
```

```bash
make -sf mpg.mk REPO=~/not-exist
```

add clone

```bash
make -sf mpg.mk REPO=~/c
# [Ctrl + C]
```

```bash
make -sf mpg.mk REPO=~ 
```

add log, etc.

```bash
make -sf mpg.mk REPO=~ 
```

```bash
make -sf mpg.mk REPO=~ grep-tag-REL_18
```


```bash
make -sf mpg.mk REPO=~ grep-branch-REL_18
```

add configure

```bash
make -sf mpg.mk REPO=~ CC='/usr/bin/gcc-15' CONFIGURE_PARAMS='--prefix=/home/jomikk//pg_install'
```

```bash
make -sf mpg.mk REPO=~ inst
```

```bash
dolphin --new-window /home/jomikk/pg_install/ &
```


add init, etc.

```bash
make -sf mpg.mk REPO=~ init 
```

```bash
make -sf mpg.mk start REPO=~  
```


```bash
make -sf mpg.mk stop REPO=~ 
```

```bash
make -sf mpg.mk start psql stop REPO=~  PGUSER=test COMMAND='select version();'
```




### Слайд 9

#### Help


```bash
dolphin --new-window /home/jomikk/github.com/postgres/postgres/ &
```

```bash
dolphin --new-window ~/Development/Repo/github.com/torvalds/linux &
```


![img](./images/step-vert.png)

### Слайд 10

![img](./images/end.png)

![img](./images/step-vert.png)


