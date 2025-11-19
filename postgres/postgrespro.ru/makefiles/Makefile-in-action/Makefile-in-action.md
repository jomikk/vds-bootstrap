[20-11-2025]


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

![img](./images/step-vert.png)

### Слайд 2

autoconf - генерирует скрипты оболочки Bourne для настройки пакетов исходного кода с использованием шаблонов и макроса `m4'.

autoheader - генерирует шаблон заголовочного файла, совместимый с C/C++, из различных конструкций в configure.ac.

![autotools](./images/autotools.png)

![img](./images/step-vert.png)


### Слайд 3

automake - генерирует стандартные шаблоны make-файлов (с именем Makefile.in) из файлов высокоуровневых спецификаций сборки (с именем Makefile.am).

libtool - разрешает проблемы собрки разделяемых библиотек на разных платформах *nix.

![img](./images/automake.png)

![img](./images/copyright.png)

```bash
# Сделать чистый репозиторий, показать склонированный только что проект, далее используем тот что будем изменять?!
dolphin --new-window /home/jomikk/github.com/postgres/postgres/ &
```

![img](./images/step-vert.png)

### Слайд 4

![img](./images/running-configure.png)

![img](./images/step-vert.png)

### Слайд 5

![img](./images/prefix-variables.png)

![img](./images/step-vert.png)





