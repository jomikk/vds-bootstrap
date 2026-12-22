

```bash
{
  mkdir -p ${HOME}/pgpro
  cd ent && {
    pwd
    git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git .
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    CPPFLAGS="-DUSE_VALGRIND -DTRACE_BGFREEZER=1" \
    ./configure --prefix="/dev/shm/tmp_install" \
      --enable-debug --enable-cassert --enable-tap-tests --enable-injection-points --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C contrib/pageinspect install
    make -sj$(nproc) -C src/test/modules/injection_points install
    make -sj$(nproc) -C src/test/modules/test_slru install
    make -sj$(nproc) -C contrib/postgres_fdw
    make -sj$(nproc) -C contrib/pgpro_gbtree
  }
}
```





а как узнать из config что в корне репозитория, какие настройки сделаны, скажем prefix или надо использовать make?


Узнать все точные настройки сборки можно напрямую из файла config.log (в каталоге сборки) или через утилиту pg_config — make для этого не нужен.

1. Из файла config.log (самый быстрый способ в папке сборки)

В первых строках файла config.log (в корне репозитория или в каталоге VPATH-сборки, где запускался configure) записана точная команда вызова со всеми флагами:
bash
head -n 15 config.log | grep -E '\$ .*configure'
Use code with caution.
(Также в config.log или config.status можно посмотреть конкретные переменные, например prefix или CFLAGS:)
bash
grep -E "^(prefix|CFLAGS|CPPFLAGS|CC)=" config.log
Use code with caution.

2. Через config.status (позволяет даже перезапустить configure с теми же флагами)

Скрипт config.status хранит все аргументы, с которыми был сконфигурирован проект:
bash
./config.status --config
Use code with caution.
Эта команда выведет в одну строку все переданные опции (например: '--prefix=/usr/local/pgsql' '--enable-debug' '--enable-cassert').

3. Через уже установленный бинарник pg_config

Если make install уже выполнен, полную сводку по путям, компилятору и флагам сборки покажет утилита pg_config:
bash
/usr/local/pgsql/bin/pg_config
Use code with caution.
(Либо точечно: pg_config --bindir, pg_config --configure, pg_config --cflags, pg_config --cc).
Нужно ли переконфигурировать текущую сборку с другим --prefix или перенести её в отдельный каталог VPATH-сборки (${build})?


-----

что то пусто s$ ./config.status --config
но есть же значения по умолчанию

Команда ./config.status --config вывела пустую строку именно потому, что при запуске ./configure не было передано ни одного пользовательского аргумента, и сработали значения по умолчанию.
Посмотреть итоговые вычисленные значения по умолчанию (включая prefix, пути установки и флаги компилятора) можно из уже сгенерированных файлов config.log или src/Makefile.global:

1. Из src/Makefile.global (самый наглядный способ без установки)

После выполнения ./configure все итоговые настройки и значения по умолчанию записываются в src/Makefile.global:
bash
grep -E '^(prefix|exec_prefix|bindir|libdir|datadir|CC|CFLAGS|CPPFLAGS) *=' src/Makefile.global
Use code with caution.

2. Из config.log

В разделе выходных переменных (Output variables) в нижней части config.log лежат все значения по умолчанию:
bash
grep -E "^(prefix|bindir|libdir|CC|CFLAGS|CPPFLAGS)='" config.log
Use code with caution.

3. Базовые значения по умолчанию в PostgreSQL

Если ./configure запускался без флагов:
• prefix: /usr/local/pgsql
• bindir: /usr/local/pgsql/bin
• libdir: /usr/local/pgsql/lib
• datadir: /usr/local/pgsql/share
• --with-pgport: 5432
• Отладка и ассерты (--enable-debug, --enable-cassert): выключены (no).
Нужна ли помощь в переконфигурации текущей сборки с нужными флагами разработки (--enable-debug, --enable-cassert, --enable-tap-tests) или в настройке VPATH-сборки в отдельном каталоге?


-----

а как посмотреть
Базовые значения этих переменных по умолчанию в PostgreSQL


Посмотреть базовые значения по умолчанию можно как в самом скрипте ./configure (до запуска сборки), так и в уже собранных или заголовочных файлах.

1. В справке скрипта ./configure --help (до сборки)

В выводе ./configure --help явно указаны значения по умолчанию для директорий, порта и размеров блоков:
bash
./configure --help | grep -E '\[.*\]'
Use code with caution.
(В квадратных скобках [...] там указаны именно дефолтные значения, например [PREFIX=/usr/local/pgsql], [5432], [8]).

2. Напрямую в коде скрипта configure

Сам скрипт configure задаёт базовые значения переменных в самом начале файла:
bash
grep -E '^(ac_default_prefix|default_port|enable_debug|enable_cassert)=' configure
Use code with caution.
• ac_default_prefix=/usr/local/pgsql — корневой каталог установки;
• default_port=5432 — порт сервера по умолчанию.

3. В сгенерированных заголовках и Makefile.global (после запуска ./configure)

Если ./configure уже отработал, все вычисленные значения (включая порт DEF_PGPORT, размер блока BLCKSZ, пути и флаги) лежат в двух местах:
bash
# Пути установки и флаги компиляции:
grep -E '^(prefix|bindir|libdir|datadir|sysconfdir|CC|CFLAGS) *=' src/Makefile.global

# Константы сборки (порт по умолчанию, размер блока и т.д.):
grep -E '^(#define (DEF_PGPORT|BLCKSZ|XLOG_BLCKSZ|USE_ASSERT_CHECKING))' src/include/pg_config.h
Use code with caution.

4. После установки — через утилиту pg_config

Если make install уже выполнен, команда pg_config без аргументов выведет полный список всех итоговых путей и параметров, с которыми собраны бинарники:
bash
/usr/local/pgsql/bin/pg_config
Use code with caution.
Нужна ли помощь в настройке скрипта или функции для запуска ./configure с нужным набором флагов или в настройке альтернативной системы сборки meson?


-----


из списка
export PGHOME="/usr/local/pgsql"
export PGDATA="${HOME}/pgdata"
export PATH="${PGHOME}/bin:${PATH}"
export LD_LIBRARY_PATH="${PGHOME}/lib:${LD_LIBRARY_PATH:-}"
export MANPATH="${PGHOME}/share/man:${MANPATH:-}"
export PGHOST="/tmp"
export PGPORT="5432"
важными для системы будут только PATH, LD_LIBRARY_PATH, MANPATH, где может понадобится PGDATA?


PGDATA читают исключительно серверные и административные утилиты PostgreSQL — операционной системе и клиентским программам (вроде psql или pg_dump) эта переменная не нужна.
Вот конкретный список утилит, которые используют PGDATA автоматически, если не передать им флаг -D:
• pg_ctl: для запуска, остановки, перезагрузки и проверки статуса сервера (pg_ctl start, pg_ctl stop, pg_ctl status, pg_ctl reload).
• initdb: для создания нового кластера базы данных в указанной директории без явного -D.
• postgres: при прямом запуске главного серверного процесса из консоли (удобно при отладке под gdb или valgrind).
• pg_rewind / pg_resetwal / pg_checksums: сервисные утилиты обслуживания кластера принимают PGDATA как целевой каталог по умолчанию.
• pg_upgrade: использует PGDATA (или -d/-D) как путь к старому/новому кластеру.

Когда PGDATA лучше НЕ задавать глобально в ~/.bashrc

Если на одной машине вы регулярно работаете с несколькими разными кластерами (например, для разных задач, веток или тестов), глобальная переменная PGDATA может стать источником случайных ошибок — если вы забудете передать -D, pg_ctl stop или pg_resetwal сработает по умолчанию на основной кластер из PGDATA.
В этом случае в ~/.bashrc лучше оставить только PATH, LD_LIBRARY_PATH и MANPATH, а PGDATA задавать точечно под конкретный стенд или в функциях-обёртках.
Нужна ли помощь в написании удобных shell-функций для быстрого переключения между разными кластерами и сборками PostgreSQL в ~/.bashrc?



-----


есть ли случаи когда PGDATA устанавливается каким то этапом подготовки ПГ конфигурация, сборка, инсталяция, инициализация через -D ?


Нет — ни один из этапов (configure, make, make install или initdb -D) не записывает и не экспортирует переменную PGDATA в окружение.

Как каждый этап относится к PGDATA

• Конфигурация (./configure) и сборка (make): на этих этапах задаются только пути для исполняемых файлов и библиотек (--prefix, --bindir, --libdir). Путь к данным кластера в компилируемые бинарники не вшивается, поэтому одна и та же сборка PostgreSQL может одновременно обслуживать сколько угодно разных каталогов с данными.
• Установка (make install): копирует только бинарники, библиотеки, заголовки и документацию в --prefix (например, /usr/local/pgsql). Никакой каталог данных (data) при установке не создаётся.
• Инициализация (initdb -D /путь/к/папке): создаёт физическую структуру файлов кластера по указанному пути и единоразово использует значение из -D (или из текущей переменной окружения PGDATA, если -D не передан), но не сохраняет эту переменную в .bashrc, /etc/environment или конфиги системы.

Единственное исключение — готовые системные пакеты и Docker-образы

Переменная PGDATA автоматически прописывается только при использовании сторонних обёрток над PostgreSQL:
• Системные юниты systemd (RHEL / Fedora / CentOS / РЕД ОС): в файле службы /usr/lib/systemd/system/postgresql.service прописано Environment=PGDATA=/var/lib/pgsql/data.
• Официальный Docker-образ postgres: внутри образа по умолчанию задано ENV PGDATA=/var/lib/postgresql/data.
Нужна ли помощь в написании небольшого скрипта или функции для быстрой инициализации и переключения тестовых кластеров без глобальной фиксации PGDATA?































