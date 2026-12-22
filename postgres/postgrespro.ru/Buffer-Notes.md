
```bash
# $ cl [1] 5707
kill -9 5707
```

Сначала они пришли за коммунистами, и я молчал — я не был коммунистом.
Потом они пришли за социал-демократами, я молчал — я не был социал-демократом.
Потом они пришли за профсоюзными деятелями, я молчал — я не был профсоюзным деятелем.
Потом они пришли за социалистами, и я молчал — я не был социалистом.
Потом они пришли за евреями, и я молчал — я не был евреем.
Потом они пришли за мной — и уже не осталось никого, кто мог бы заступиться за меня.

Это исповедь немецкого пастора, который признаёт, что его пассивность и молчание 
в условиях нарастающего террора позволили нацистам уничтожать группы людей одну за другой. 
Фраза «я молчал — я не был…» подчёркивает, что он не считал эти группы своей проблемой, 
пока репрессии не коснулись его лично. Это стало одной из самых сильных аллегорий опасности безразличия, 
пассивного согласия и молчаливого попустительства, а также напоминанием о том, 
что несправедливость, которую мы игнорируем, в конце концов настигнет и нас.

## CV
PGPRO-18976
Техническое интервью

Инженер исследовательского тестирования (Департамент разработки продуктов)

Всем привет!
Делюсь форматом обратной связи. Вот моменты, которые важно отражать в фидбеке:

1. Сильные стороны/плюсы и слабые стороны/минусы относительно заявленного профиля.

2. Общее впечатление: Какое впечатление произвел кандидат? Подойдет ли он конкретно для вашей команды?
   Для руководителя: видишь ли ты какие-либо риски (и если да, то как будешь их решать/проверять во время ИС)?

3. Если кандидату давалось какое-либо тестовое задание, важно дать больше инфы о том, что оно из себя представляло, 
   на проверку какого навыка.

4. Вывод, который однозначно трактуется (отправляем на следующий этап / отказываем / делаем оффер) + ориентировочная 
   оценка уровня специалиста (джун / миддл / сеньор / ведущий).

Преамбула:

## Наша IT-команда и ее место в мире.

Наша команда называется - dev0 (оригинальное название /dev/null, не приняли), текущая численность 19 человек.
Команда dev0 это нанятая группа специалистов, объединённая для разработки, поддержки и развития ядра ПГ 
и некоторых расширений (например pgpro_stats).

Команда входит в департамент разработки продуктов, 
под руководством ее директора он же держатель бюджета департамента и, следовательно, нашей команды.
? Директор департамента - Василий Чепцов (он же держатель бюджета департамента разработки продуктов). 

Ключевая цель – создание ценности для бизнеса/пользователей нашими продуктами, 
наша команда отвечает за enterprise версию (издание - edition) ПГ.

Для команды - заказчик/бизнес-спонсор, который определяет цели и бюджет - владельцы и руководство компании.

Стратегические цели декомпозируются до уровня департамента менеджерами команд, утверждаются владельцами и руководством.
Заказчиками определяющими цели для департамента является руководство компании, 
дальше это декомпозируется в соответствии с зонами ответственности конкретных команд в рамках департамента. 


## Кто входит в IT-команду (роли)

Нет - Scrum Master / Agile-коуч
Нет - Аналитиков.

Руководитель - Заместитель директора департамента (Пучков Алексей Анатольевич)
Менеджер - Старший технический менеджер продукта (Падун Алексей Сергеевич)
Тим Лид - Ведущий разработчик программного обеспечения (Орлов Максим Геннадьевич)
Разработчики - (Старшие, обычные, младшие - они же просто специалисты)
Исследовательское тестирования - (куда вакансия - пока трое)
(QA расшифровывается как Quality Assurance (в переводе с англ. — Обеспечение качества).)

Руководитель + Менеджер - управляет сроками, ресурсами, коммуникацией (межвидовой).

? Жизненного цикла продукта: Идея → Требования → Проектирование → Разработка → Тестирование → Релиз → Поддержка.

## Методология управления работой.

Римская республика. 

Фактически - Kanban - методология управления работой, которая визуализирует поток задач на доске 
и ограничивает количество одновременно выполняемых задач для оптимизации потока.
Спринтов нет, непрерывный поток, можно сказать существуют вехи - даты выпуска мажорных минорных версий продукта команды.
Нет строгих ролей, планирование	- по мере необходимости (как отличие в Scrum - в начале спринта), 
изменения - можно почти в любой момент (как отличие в Scrum - только между спринтами)
Метрики, типичные - Lead Time, Cycle Time, Velocity:
> Lead Time — время от появления задачи до её завершения
> Cycle Time — время от начала работы до завершения
> Throughput — количество завершённых задач за период
> WIP — количество одновременно выполняемых задач


## Коммуникация и инструменты

Daily-митинги (ежедневные в 12:00, примерно 30 - 40 минут, по ЧТ груминг до часа).
Ретроспектива на очной встрече команды 2 - 3 раза в год в одном из городов присутствия (МСК, СПб)

Инструменты:
> Jira — система управления задачами и отслеживания прогресса
> Confluence — документирование архитектурных решений и техдокументации
> Git/GitLab — система контроля версий кода - источник кодовой базы, утилит и инструментария, CI/CD
> Инструменты сборки и отладки: gcc и gbd
> Proxmox (Proxmox Virtual Environment) — это бесплатная серверная платформа для виртуализации с открытым исходным кодом.
> Инструменты администрирования и работы с базами данных (не часто, в ППГ исторически предпочитают консоль и psql): DBeaver, pgAdmin
> Фреймворк тестирования и создания ВМ, может многое: https://git.postgrespro.ru/automation/pg-tests
> Утилиты профилирования и анализа утечек памяти: Valgrind, Asan и .т.п.
> Утилиты фазинга: https://git.postgrespro.ru/qa/utils
> Утилиты Linux: bash, curl, dd, и прочие.
> Сборка пакетов и т.д. Jenkins
Фермы ВМ

Вопросы:

[1]
Какую последнюю книжку по тематике IT читали?

[2]
Выполняем команду `cat initdb.log`, видим такое сообщение
```bash  
cat initdb.log
# output
# bash: ./bin/initdb: No such file or directory
```
Что оно означает, что можно проверить?
Подвох, это содержимое файла которое путает. 

[3]
# Все символьные устройства в системе
ls -la /dev/ | grep "^c"

# Информация о конкретном устройстве
stat /dev/null

# Какие процессы используют устройство
lsof /dev/null

# Номера устройства (major, minor)
ls -l /dev/null
# crw-rw-rw- 1 root root 1, 3 ...
# major=1, minor=3

Почему так работает echo "hello" | > /dev/null а так не echo "hello" | /dev/null
Разница в том, что > — это оператор перенаправления, 
а просто указание /dev/null без оператора — это попытка выполнить /dev/null как команду.
(echo "hello" выводит строку в stdout, далее | (pipe) передает вывод команде справа, это 
`> /dev/null`, а >  оператор перенаправления, перенаправление (без команды)

Вывод просто перенаправляется в /dev/null

[4] 
Что такое функция в Bash? И изходя из этого чего от них нельзя ожидать?
Ответ: Функции в Bash - это то способ группировки команд для многократного использования,
       позволяют структурировать скрипты, делать их читаемыми и уменьшать дублирование кода.
       Нет явного определения аргументов.
       Проверка существования/просмотр функции `declare -f my_func`
       Удаление функции `unset -f my_func`

[5]
Что делает команда `git checkout <commit> <filename>`?
Ответ `git checkout` имеет два основных режима работы:
1. Switch branches, with git checkout <branch>
2. Restore a different version of a file, for example with git checkout <commit> <filename> or git checkout <filename>

[6]
Почему не нужен export и переменная x будет напечатана в : local x="value"; (echo "$x")
Переменная видна в subshell и не нужен export local x="value"; (echo "$x")	✅ Да (через подстановку)

[7]
Вопрос: какую опасность несет конструкция `cd ${repo} && ( actions ... )`
Ответ: Если ${repo} пустая строка, то cd выполнит переход в домашний каталог пользователя и выполнит в нем все действия из субшелл
правильней подход: `test -d ${repo} && ( actions ... )`

[8] Самый просто пример протестировать time.
Ответ: `time { sleep 1;}` - пробел перед sleep и ; после команды

[9] 
# Создадим файлы для демонстрации
touch file1.txt file2.txt file3.txt
MY_VAR="*"

# БЕЗ кавычек - раскроется в список файлов
echo $MY_VAR
# Вывод: file1.txt file2.txt file3.txt

# С кавычками - выведет звёздочку
echo "$MY_VAR"

[10]
{ time { ls -l .; sleep 2; } } 2> ~/timetest

```bash
token_time=$(date +%s.%6N)

# Ваши команды
ls -l
sleep 2

# Вычисляем прошедшее время
elapsed="$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)"

echo "elapsed: ${elapsed}"
```


Каляев Георгий Константинович
Инженер по нагрузочному тестированию, Июль 2019 — апрель 2020 (10 месяцев)
? Анализировал Oracle через execution plan (был ли опыт ДБА?)
? Провёл нагрузочную валидацию банковских систем с аудиторией более 30 млн клиентов (что валидировалось?)
? Написал bash-скрипт для сбора метрик очередей в CSV и ...

IBS Старший инженер по нагрузочному тестированию, Май 2020 — январь 2025 (4 года 9 месяцев)
? Гонял прогоны на базе данных увеличенного объёма, моделируя 2–3 года эксплуатации. (как и откуда данные?)
? Согласовал методику НТ с заказчиком, построил профиль нагрузки на основе статистики территориальных органов 
(рассказать об этом процессе кратко и по существу)

Филатов Михаил

? Создал общую библиотеку математических и геометрических алгоритмов. 
На С++ (OpenMP, Intel MKL, Intel TBB) реализованы программы фильтрации, интерполяции, статистики, задействованные в модулях системы;
(Проприетарная или есть какая-то история опенсоурс?)
? разработка послойных 3D геологических и гидродинамических (факт/прогноз) математических моделей залежей нефти
(совмещали авторство или отдельный коллега?)
? проектирование и автоматизация рабочего места геологов (проект был датабейз фест?)
?  движок содержит богатый набор инструментов для отображения информации из базы данных и модели.
(т.е. была плоская БД? написано и модели т.е. не в БД?)
Плоская база данных — это простейший тип базы данных, 
где вся информация хранится в виде одной таблицы (или одного файла), 
и связи между отдельными записями явно не определяютс
? Git ( В ключевых навыках git как то далеко от начала, как устроены репозитории исходного кода в вашем проекте?)
? Oracle DB, PostgreSQL (оракл перед постгрес, т.е. больше экспириенс в оракл? почему так расположили навыки?)


## Ключевые фразы для ответов:

- читается вполне определенный карьерный и технический трек, не/ специфичен для dev0.

## Link

комната : https://jitsi.postgrespro.ru/jomikk

[Ежедневный канбан-митинг - 12:00 МСК](https://jitsi.postgrespro.ru/dev0)

Еженедельно: (совещания должны быть профильными и не быть партсобраниями)

[Планерка отдела QA, каждый вторник - 10:30 МСК](https://jitsi.postgrespro.ru/QAtalks)

> [Еженедельная встреча QA, описание, артефакты](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249676099)


[ЕИИ (Единый источник истины о продуктах компании) о выпускаемых продуктах](https://git.postgrespro.ru/delivery/ssot)


Добрый вечер! 
Завтра в 14 часов пройдёт общая планёрка технического департамента, 
на которой руководители отделов поделятся новостями по своим отделам и направлениям и расскажут о планах на следующую неделю. 
Подключиться можно будет по ссылке - https://jitsi.postgrespro.ru/TechDep
https://confluence.postgrespro.ru/display/TechDep/calendars


Найднен Assert на расширении plpython3u когда отсутвовал вызов exit, т.е. после выполнения блока plpgsql остаётся активный snapshot.
Продолжаем исследовать пгпро-стат 2-ноль.
Нашли утечку памяти в atx, задачу еще не завели. 
Продолжаем модифицировать pgpro_rp для нужд pgpro_axe.
Закончили пару задач по gbtree. 
Продолжаем перенимать pgpro_pwr, рефакторили CI. 
В планах ещё один подход к предотвращению поломок ABI (у Ильи)
Выяснили падение теста replica_identity.sql при включенном wal_level=logical
от старого коммита commit date: 2025-12-16 07:00:37 +0300, author date: 2023-01-11 16:55:52 +0700
Продолжаем разбираться с assert во время pgplsql, на SELECT autopart..., есть на стандарте, есть подозрение на ванильный код, но 
там нет нашего расширения на котором нашли.
На подходе - convert_page после переосмысления архитектуры и добавления AIO в ent-master.


Занимаемся задачами High, Highest (btree_gist, gbtree, knn) для релизов, включая тестирование перед выпуском pgpro_stats_2.

Основая работа над задачами High, Highest и pgpro_stats_2.0 для релизов, прошла встреча отдела, обсудили предстоящее ревью команды, 
обсудили опыт использования ИИ в задачах разработки, ревью, слияния веток репозитория, тестирования.

На прошедшей и предстоящей недели в преддверии Stop merge 19.0.1 до 16.12.2026, в работе только задачи в статусе Highest.
По результатам тестирования, выявлены сегфолты и ассерты в pgpro_stats_2, такие же проблемы с gbtree. 
Проверяем исправления по pg_upgrade и pg_transfer после ванильных изменений. 
— 
▪️ 19.01.2027 — 19.0.1 Core
▪️ 20.01.2027 — 19.0.1 Ent/Std/Ent-for-1C/Trials
▪️ 10.02.2027 — PostgreSQL-for-1С  19.0


Продолжаем работать только над задачами в статусе Highest для предстоящего релиза. 
Продолжаем тестирование pgpro_stats_2 выявлено много функциональных багов, ассерты, сегфолты и даже обнаружили deadlock.
Совместно со "slonik" найден баг в старом коде pg_upgrade - неверная логика конвертации relminmxid/datminmxid 
при переходе с 32 на 64 бита, в новом кластере данным в таблице по ошибке присваивалась следующая эпоха (epoch = 1), 
хотя реальные данные в ней относились к эпохе 0. Для выпускаемой, экспериментальной фичи pgpro_redefinition на основе логической репликации
завели задачу на исследовательское тестирование. 



Завершили основную работу над задачами в статусе Highest для текущего релиза.
Тестируем исправления по gbtree после ванильного влива, патч для исправления обновления frozenxid,
фикс падения tap-теста 006_group_limits в pgpro_rp на CI, исправление TAP-тестов на macOS в PostgreSQL::Test::TimeoutScale.

Из ближайших планов тестирование экспериментальной фичи pgpro_redefinition на основе логической репликации.



наден баг в нашем старом коде - сломана логика простановки datfrozenxid при
pg_upgrade и в новом кластере присваивалась следующая эпоха (epoch = 1), хотя для данных в таблице была эпоха 0.

По результатам тестирования, выявлены сегфолты и ассерты в pgpro_stats_2, такие же проблемы с gbtree.
Проверяем исправления по pg_upgrade и pg_transfer после ванильных изменений, по pg_upgrade и из-за перехода в ваниле на 64-битные оффсеты.

Общий график выпуска релизов 2026Q4 + Major можно найти здесь — https://confluence.postgrespro.ru/x/J7qwFg

- Вообще команды в последнее время до 75% времени тратят на баги и поддержку старого, влив ванилы.
- А каковы причины этого, понятно?
- Ну факторов всегда несколько, на мой взгляд с одной стороны постоянно растущая сложность системы, а с другой уменьшение команд. Сошлись вместе
- А мне кажется дело не в этом

Стартап обычно общность людей с горизонтальными отношениями, в корпорации отношения всегда вертикальные. 
Переход первого во второе иногда становиться фатальным для первого.

Новая функциональность разрабатывается без постановок. В ядре реализовано довольно много сложных алгоритмов обработки и представления данных,
нет предварительных описаний как работает сейчас, как будет потом, нет блок-схем описывающих текущий или предстоящий процесс обработки данных.
Задача решается так - посмотрю, погружусь, что-то сделаю, контексты происходящего чаще в головах, а не на бумаге.
Имплементирован подход кто больше знает тот и решает.



Virtual Machine 602 (dev0-deb-amd32) on node 'asusnode5'
возможно root, а пароль packer-pass

$ ssh test@10.5.60.116
test@10.5.60.116's password: TestPass1
Linux devci-debian-12-amd32-runner-template 6.1.0-30-686-pae #1 SMP PREEMPT_DYNAMIC Debian 6.1.124-1 (2025-01-12) i686

The programs included with the Debian GNU/Linux system are free software;
the exact distribution terms for each program are described in the
individual files in /usr/share/doc/*/copyright.

Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent
permitted by applicable law.
test@devci-debian-12-amd32-runner-template:~$
test@devci-debian-12-amd32-runner-template:~$
test@devci-debian-12-amd32-runner-template:~$
test@devci-debian-12-amd32-runner-template:~$


[Офис в БЦ Геолог](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=298799619)

[Общий обзор для непрограммистов](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=176788197)

[Полезные приёмы и методы запуска регрессионных тестов](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=74123451)

[Актуальный полный список фич](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=53444618)

[Доска текущих задач](https://jira.postgrespro.ru/secure/RapidBoard.jspa?rapidView=14&selectedIssue=PGPRO-12287&quickFilter=90#)

https://git.postgrespro.ru/qa/utils
https://git.postgrespro.ru/automation/pg-tests

## Расписание релизов

[Релизы PostgresPro 1C, Std и Ent](https://confluence.postgrespro.ru/spaces/DEV/pages/206221461)

> [Планы развития продуктов — 2026](https://confluence.postgrespro.ru/spaces/DEV/pages/298783719)
> [[2026Q2] График выпуска минорных релизов](https://confluence.postgrespro.ru/spaces/DEV/pages/336625939)
> [[2026Q3] График выпуска минорных релизов](https://confluence.postgrespro.ru/spaces/DEV/pages/350947881)

[Релизный процесс](https://confluence.postgrespro.ru/spaces/RELEASES/pages/228066076/)
[Внутренний репозиторий с пакетами, исходниками, инструментами и литературой.](https://localrepo.l.postgrespro.ru)

## Инструменты QA, по иерархии:

JIRA — система управления задачами и отслеживания прогресса

Confluence — документирование архитектурных решений и техдокументации

Git — система контроля версий кода - источник кодовой бази и доп утилит и инструментария

Инструменты сборки и отладки: gcc и gbd

Инструменты администрирования и работы с базами данных (не часто, в ППГ исторически предпочитают консоль и psql): DBeaver, pgAdmin

Фреймворк тестирования в основном для создания ВМ на фермах, но может многое: https://git.postgrespro.ru/automation/pg-tests

Утилиты для профилирования и анализа утечек памяти: Valgrind, Asan и .т.п.

Утилиты фазинга: https://git.postgrespro.ru/qa/utils

Утилиты Linux: bash, curl, dd, и прочие.

Фермы ВМ

[Памятка для менеджеров разработки](https://confluence.postgrespro.ru/pages/diffpagesbyversion.action?pageId=101909955&selectedPageVersions=83&selectedPageVersions=82)

Познакомься с содержимым репозиториев Gitlab:
проекты devops направлений - https://git.postgrespro.ru/devops
проекты автоматизации тестирования - https://git.postgrespro.ru/test-automation
инструменты автоматизации - https://git.postgrespro.ru/automation
инструменты для тестирования - https://git.postgrespro.ru/qa


```bash
ssh -t tstfrm5 "cd /pgpro/i.mikhaylovskiy/pg-tests && bash"
```

## Postgresql.org / message-id

[Add 64-bit XIDs into PostgreSQL 15](https://www.postgresql.org/message-id/CACG=ezZe1NQSCnfHOr78AtAZxJZeCvxrts0ygrxYwe=pyyjVWA@mail.gmail.com)


## Repo

artifactory.d.postgrespro.ru

Текущее состояние инфраструктуры

На данный момент действуют хранилища и сервисы:

🔹Зеркала пакетных репозиториев на dist.l.postgrespro.ru
🔹Python-модули, npm,Go, Maven, Terraform и бинарные файлы, которые хранятся на artifactory.d.postgrespro.ru
🔹Реестр докеров docker-registry.d.postgrespro.ru
🔹Отдельное хранилище ISO-образов dist-iso.d.postgrespro.ru
🔹Внутренние сервисы электронной почты и синхронизации времени

🔗 На портале рассказали про планы: разворачивание платформы SolidLab и закрытие старых хранилищ

🔗 Коллеги собирают готовые решения в базе знаний, а в чате Tech_support каждую неделю проводят учения с временным отключением интернета.



## Info

Коллеги по ДРП!

Как вы могли заметить, в Jira-проектах PGPRO, PBCKP, SHRDM,
при переводе задачи из статуса NEED QA в IN QA стал автоматически появляться комментарий "Отчёт о проведённом тестировании".
Описание здесь: https://confluence.postgrespro.ru/spaces/hardwaretest/pages/333219707

Если у вас есть обратная связь по использованию этого шаблона - пожалуйста, напишите мне в личку.

## ISO

https://localrepo.l.postgrespro.ru/cert/iso/

## VM

[devci01](https://devci01.l.postgrespro.ru/#v1:0:18:4:10::::9::)

Можно делать из шаблонов путем копирования, Login/Pass (часто packer/packer) в примечании,

Hardware -> Network Device -> unticket Firewall  

[task](https://jira.postgrespro.ru/browse/SPPT-10268)

user,pass:test,123456

alt-sp-8.4-01-server-20211221-x86_64.iso


()
RTNETLINK answers: Cannot allocate memory
can't create interface fwln701i0 - command '/sbin/ip link add name fwln701i0 mtu 1500 type veth peer name fwpr701p0 mtu 1500' failed: exit code 2

kvm: -netdev type=tap,id=net0,ifname=tap701i0,script=/var/lib/qemu-server/pve-bridge,downscript=/var/lib/qemu-server/pve-bridgedown: network script /var/lib/qemu-server/pve-bridge failed with status 512
TASK ERROR: start failed: QEMU exited with code 1

## Предотвращение поломок ABI

https://jira.postgrespro.ru/browse/PGPRO-19049

<!-- =============================================================================================================== -->
## In planned ...
<!-- --------------------------------------------------------------------------------------------------------------- -->

on 2026 
gen big data
https://jira.postgrespro.ru/browse/IDEA-246

Максимально учесть нюансы обновления, проблемы как PGPRO-12968
https://jira.postgrespro.ru/browse/IDEA-288

Добавил контекста в https://jira.postgrespro.ru/browse/PGPRO-16485


-- --------------------------------------------------------|
Отчёт о проведённом тестировании.
-- --------------------------------------------------------|
1. Статус
2. Все ветки указанные в mGit
3. Debian 13, 8Gb, AMD EPYC 9654: 8 cores, gcc version 14.2.0
4. Прогнал тесты с асаном и валгриндом
5. Проверил: варианты значения опции allow_nulls, корректность поиска NULL/NOT NULL, DML при allow_nulls=false, 
перемещение между секциями, составные ключи, UNIQUE(был найден баг), ALTER INDEX ... allow_nulls=on/off (был найден баг), 
REINDEX, CREATE INDEX CONCURRENTLY, VACUUM, prepare-оператор (был найден баг, но признан как ожидаемое поведение), 
много переходов NULL/NOT NULL и REINDEX, посторонние на 2 млн строк (1 млн NULL-ключей и 1 млн NOT NULL), 
совместимость с btree-опциями
6. Фаззинг: в regress/sql заменил все индексы на gbtree, а все таблицы сделал партицированными + загнал это в комбинатор
7. Результат:
   Тесты - ок
   Сценарии - ок
   Фаззинг - ок
-- --------------------------------------------------------|
-- --------------------------------------------------------|

<!-- =============================================================================================================== -->
## In process ... issue 
<!-- --------------------------------------------------------------------------------------------------------------- -->

PGPRO-20627

https://jira.postgrespro.ru/browse/PGPRO-19293

#### PGPRO-19650 - Valgrind генерирует ошибки на ent-master
[PGPRO-19650](https://jira.postgrespro.ru/browse/PGPRO-19650)

#### PGPRO-19468 - [ЦОКР (Казначейство)] Параллельное использование ATX с REINDEX CONCURRENTLY может привести к порче нового индекса
[PGPRO-19468](https://jira.postgrespro.ru/browse/PGPRO-19468)
> На 2026-07-01, найдено самое короткое воспроизведение - 19468-v4-test2_pkey.sh и получен кордамп.

#### PGPRO-7219 - Снять ограничение 2^53 на максимальный размер 64-битного GUC.
[PGPRO-7219](https://jira.postgrespro.ru/browse/PGPRO-7219)
> 

#### PGPRO-16485 - Регрессионный тест prepared_xacts упал в src/test/recovery/t/027_stream_regress.pl в CI
[PGPRO-16485](https://jira.postgrespro.ru/browse/PGPRO-16485)
> 
> git cherry -v origin/18335-std-18 origin/REL_18_STABLE | grep OldestMemberMXactId
> ничего не показывает значит + подливать из ваниллы его не надо, ищем коммит:
> $ git log origin/18335-std-18 --oneline --grep="OldestMemberMXactId"
> 0a50ef09438 Fix OldestMemberMXactId and OldestVisibleMXactId array usage
> $ git log origin/std-18 --oneline --grep="OldestMemberMXactId"
> 0a50ef09438 Fix OldestMemberMXactId and OldestVisibleMXactId array usage
> коммит ванилы есть https://github.com/postgres/postgres/commit/0a50ef0943824d9eca83a5dd454cb18349069814 из 
> https://jira.postgrespro.ru/browse/PGPRO-17346

#### PGPRO-18241 - [ЦФТ] Долгая вставка в таблицу с глобальным индексом
[PGPRO-18241](https://jira.postgrespro.ru/browse/PGPRO-18241)
> Ошибка восстановления дампа, требуется уточнение у клиента.

#### PGPRO-8937 - Тест src/test/recovery/t/007_sync_rep.pl периодически падает
[PGPRO-8937 ](https://jira.postgrespro.ru/browse/PGPRO-8937)
> 

<!-- =============================================================================================================== -->
## In waiting and me ...
<!-- --------------------------------------------------------------------------------------------------------------- -->

#### PGPRO-18942 - Падение теста plpython_test при запуске под Valgrind
[PGPRO-18942](https://jira.postgrespro.ru/browse/PGPRO-18942)
> 

#### SPPT-10268 - Помощь в освоении кластера DevCI
[SPPT-10268](https://jira.postgrespro.ru/browse/SPPT-10268)
> Фермы отдают другим.

<!-- =============================================================================================================== -->
## Done
<!-- --------------------------------------------------------------------------------------------------------------- -->

[2026]
20270, 20015

#### PGPRO-19063 - Вернуть правки из PGPRO-15002
[PGPRO-19063](https://jira.postgrespro.ru/browse/PGPRO-19063)
> Ok, 2026-07-20

#### PGPRO-19108 - [gbtree] падение на select из таблицы при part_by_ref
[PGPRO-19108](https://jira.postgrespro.ru/browse/PGPRO-19108)
> Ok, 2026-07-09

#### PGPRO-19584 - Проверить сообщения в коде background freezer и поправить оформление
[PGPRO-19584](https://jira.postgrespro.ru/browse/PGPRO-19584)
> Ok, 2026-07-09, Issues-Other.md

#### PGPRO-19555 - GUC: поправить значения vacuum_failsafe_age и autovacuum_freeze_max_age после переноса в guc_parameters.dat
[PGPRO-19555](https://jira.postgrespro.ru/browse/PGPRO-19555)
> Ok, 2026-07-08, Issues-Other.md

#### PGPRO-19370 - ent-master - после переконфигурирования получается дубликат PGLICDIR
[PGPRO-19370](https://jira.postgrespro.ru/browse/PGPRO-19370)
> Ok, 2026-07-08, Issues-Other.md

#### PGPRO-18666 - Добавление новой (специальной) группы для GUCификации
[PGPRO-18666](https://jira.postgrespro.ru/browse/PGPRO-18666)
> Ok, 2026-06-29

#### PGPRO-19291 - [part_by_ref] Проблема с pg_dump для EE18 при миграции данных c EE9.6.8
[PGPRO-19291](https://jira.postgrespro.ru/browse/PGPRO-19291)
> Ok, 2026-06-23

#### PGPRO-18463 - [background_freezer] BGFreezer на тестах 1с висит на CPU в методе GetOldestMultXactId
[PGPRO-18463](https://jira.postgrespro.ru/browse/PGPRO-18463)
>

#### PGPRO-19190 - После PGPRO-16750, при std/1c -> ent, на unlogged table - ERROR: invalid line pointer storage
[PGPRO-19190](https://jira.postgrespro.ru/browse/PGPRO-19190)
> Ok, 2026-06-16

#### PGPRO-18065 - [background_freezer] Добавить GUC-переменную, задающую максимальный размер пакета
[PGPRO-18065](https://jira.postgrespro.ru/browse/PGPRO-18065)
> Ok, 2026-06-11

#### PGPRO-19148 - Segmentation fault после upgrade из-за PGPRO-16750
[PGPRO-19148](https://jira.postgrespro.ru/browse/PGPRO-19148)
> Ok, 2026-06-11

#### PGPRO-18976 - [Cвязьтранснефть] Чрезмерное использование памяти запросами при работе с расширением in_memory
[PGPRO-18976](https://jira.postgrespro.ru/browse/PGPRO-18976)
> Ok, 2026-06-10

#### PGPRO-18152 - GUC на фичу fk_scalability
[PGPRO-18152](https://jira.postgrespro.ru/browse/PGPRO-18152)
> Ok, 2026-06-01

#### PGPRO-18813 - GUC на ATX (autonomous transactions)
[PGPRO-18813](https://jira.postgrespro.ru/browse/PGPRO-18813)
> Ok, 2026-05-28

#### PGPRO-18151 - GUC на фичу append_optimized
[PGPRO-18151](https://jira.postgrespro.ru/browse/PGPRO-18151)
> Ok, 2026-05-28

#### PGPRO-18828 - Поломка ABI после PGPRO-15002
[PGPRO-18828](https://jira.postgrespro.ru/browse/PGPRO-18828)
> Ok, 2026-05-28

#### PGPRO-18154 - GUCификация на фичу bree_bulk_extension
[PGPRO-18154](https://jira.postgrespro.ru/browse/PGPRO-18154)
> Ok, 2026-05-26

#### PGPRO-18174 - GUCификация на фичу part_by_ref
[PGPRO-18174](https://jira.postgrespro.ru/browse/PGPRO-18174)
> Попросить комментарий, что проверить, как тестировать
```bash
# Из https://jira.postgrespro.ru/browse/PGPRO-18174 предложение Максима.
cat temp.conf
# enable_part_by_ref = false
TEMP_CONFIG=/home/orlov/proj/18174/build/temp.conf make check
# initializing database system by copying initdb template
```
> Ok, 2026-05-25

#### PGPRO-16750 - Переосмыслить архитектуру convert_page после добавления AIO
[PGPRO-16750](https://jira.postgrespro.ru/browse/PGPRO-16750)
> Ok, 2026-05-22

#### PGPRO-18711 - поломка ABI после PGPRO-15645
[PGPRO-18711](https://jira.postgrespro.ru/browse/PGPRO-18711)
> Ok, 2026-05-19

#### PGPRO-18625 - Фикс проблемы параметризация запросов в pgpro_stats
[PGPRO-18625](https://jira.postgrespro.ru/browse/PGPRO-18625)
> Ok, 2026-05-14

#### PGPRO-18000 - Создать форк расширения pg_stat_kcache
[PGPRO-18000](https://jira.postgrespro.ru/browse/PGPRO-18000)
> Ok, 2026-05-13

#### PGPRO-15002 - [ЦОКР (Казначейство)] SVAP. Ситуация с подменой данных через FDW
[PGPRO-15002](https://jira.postgrespro.ru/browse/PGPRO-15002)
> Даниил [2025-12-11]: До НГ (2026) мы гарантированно ничего с ней не сделаем
> Ok, 2026-05-12

#### PGPRO-17384 - [background_freezer] Реализовать два варианта поведения при проблемах с UDP-сокетом
[PGPRO-17384](https://jira.postgrespro.ru/browse/PGPRO-17384)
> Ok, 2026-05-04

#### PGPRO-18189 - [gbtree] Большое потребление памяти на операции update на секционированной таблице с глобальным индексом.
[PGPRO-18189](https://jira.postgrespro.ru/browse/PGPRO-18189)
> Ok, 2026-05-04

#### PGPRO-17912 - [gbtree] Возможность создания глобального индекса по столбцу, входящему в PK
[PGPRO-17912](https://jira.postgrespro.ru/browse/PGPRO-17912)
> Highest,
> Ok: 2026-04-15

#### PGPRO-16206 - [gbtree] Поддержка ON CONFLICT action
[PGPRO-16206](https://jira.postgrespro.ru/browse/PGPRO-16206)
> Ok, 2026-04-21

#### PGPRO-14980 - [part_by_ref] Секционирование по ссылке на глобальный уникальный индекс
[PGPRO-14980](https://jira.postgrespro.ru/browse/PGPRO-14980)
> Ok, 2026-04-14

#### PGPRO-17144 - [Налог-Сервис ФНС России] Ошибки could not find block containing chunk при выполнении функции
[PGPRO-17144](https://jira.postgrespro.ru/browse/PGPRO-17144)
> Нет результата. Воспроизведение получить не удалось.
> None: 2026-04-10, новая гипотеза - не используется ASLR
> (Address Space Layout Randomization) — это рандомизация размещения адресного пространства.

#### PGPRO-7219 - Снять ограничение 2^53 на максимальный размер 64-битного GUC.
[PGPRO-7219](https://jira.postgrespro.ru/browse/PGPRO-7219)
> Ok: 2026-03-26

#### PGPRO-17318 - [ЦБ, ЦФТ] autovacuum launcher process was terminated by signal 11: Segmentation fault
[PGPRO-17318](https://jira.postgrespro.ru/browse/PGPRO-17318)
> Highest, Ok: 2026-02-27

#### PGPRO-17234 - [Банк ДОМ.РФ] Рост утилизации памяти процессом background freezer при ошибках с сокетом
[PGPRO-17234](https://jira.postgrespro.ru/browse/PGPRO-17234)
> Highest, 
> Ok: 2026-02-25

#### PGPRO-17133 - [gbtree] Поправить работу команды ALTER COLUMN ... TYPE ... для столбца глобального индекса
[PGPRO-17133](https://jira.postgrespro.ru/browse/PGPRO-17133)
> Ok, 2026-02-24

#### PGPRO-17165 - [РАЙФФАЙЗЕНБАНК] Высокое потребление оперативной памяти при выполнении запроса из-за pgpro_stats.track = all
[PGPRO-17165](https://jira.postgrespro.ru/browse/PGPRO-17165)
> Ok, 2026-02-19

#### PGPRO-16416 - Переосмыслить архитектуру page_repair после добавления AIO
[PGPRO-16416](https://jira.postgrespro.ru/browse/PGPRO-16416)
> Highest, 
> Ok: 2026-02-13

#### PGPRO-16857 - Сделать вызов HeapTupleGetUpdateXid возможным в критической секции
[PGPRO-16857](https://jira.postgrespro.ru/browse/PGPRO-16857)
> Highest, Postgres ProPGPRO-13227
> Ok: 2026-02-10

#### PGPRO-15685 - Ускорить TRUNCATE в local temp buffers большого размера
[PGPRO-15685](https://jira.postgrespro.ru/browse/PGPRO-15685)
> По мотивам PGPRO-16534, только ускорение, ждет хаестов.
> Хотел поживится идяеми на PGPRO-14014, но обозначилась дополнительная проблема для той же PGPRO-14014.
> Ok: 2026-02-04

#### PGPRO-16751 - [Транснефть] Segfault при INSERT
[PGPRO-16751](https://jira.postgrespro.ru/browse/PGPRO-16751)
> Highest, Ok: 2026-02-04
> Падения которые иногда ловим на src/test/recovery для PGPRO-16751 это видимо тоже что и в https://jira.postgrespro.ru/browse/PGPRO-16485
> Встретилось падение для PGPRO-16540

#### PGPRO-16534 - Отложенное создание страниц временных таблиц и aio
[PGPRO-16534](https://jira.postgrespro.ru/browse/PGPRO-16534)
> Ok: 2026-02-02

#### PGPRO-12242 - [РЖД] PANIC: ERRORDATA_STACK_SIZE exceeded при использовании oracle_fdw
[PGPRO-12242](https://jira.postgrespro.ru/browse/PGPRO-12242)
> Заявленного бага нет (излечили под 6353, до правок воспроизведение дает тот же лог клиента под текущей задачей),
> 2026-01-20
> Представленные клиентом артефакты говорят о проблеме с postgres_fdw, которые исправлены в [PGPRO-6353](https://jira.postgrespro.ru/browse/PGPRO-6353), 
> аналогичных проблем на oracle_fdw не обнаружено. Уточнить у клиента почему он связывает предоставляемые артефакты с oracle_fdw нет возможности.
> У клиента версия ПГ на которой есть проблема с postgres_fdw обозначенные в PGPRO-6353.

#### PGPRO-16341 - Конфликт опций mox в initdb с фиксом мультиксидов из апстрима
[PGPRO-16341](https://jira.postgrespro.ru/browse/PGPRO-16341)
> Highest, Ok: 2026-01-19

#### PGPRO-16208 - Упростить freeze_single_heap_page до heap_page_prune_and_freeze
[PGPRO-16208](https://jira.postgrespro.ru/browse/PGPRO-16208)
> Поймана - https://jira.postgrespro.ru/browse/PGPRO-16485
> Ok: 2026-01-12

[2025]

#### PGPRO-16579 - plv8 не собирается в Ent-18.1.1
[PGPRO-16579](https://jira.postgrespro.ru/browse/PGPRO-16579)
> Highest, Ok: 2025-12-24

#### PGPRO-11599 - rum: Индекс с WITH (order_by_attach) теряет строки при SELEC
[PGPRO-11599](https://jira.postgrespro.ru/browse/PGPRO-11599)
> на 2025-11-12 ждет проверки ent-master
> задача на влив 18 ванилы в энт мастер это PGPRO-15125 - влив сделан. Собирает - 2025-12-09
> Ok: 2025-12-22

#### PGPRO-15782 - [СЕВЕРСТАЛЬ] Разные типы дисков по-умолчанию в pgpro_tune
[PGPRO-15782](https://jira.postgrespro.ru/browse/PGPRO-15782)
> 2025-12-04 на Свете - ошибка
> недовлитая PGPRO-15763. GUC enable_sorted_merge_join есть во всех ветках 1с-*, кроме 1c-master.
> Я спросила Марину Полякову, в чём тут дело, но с текущей задачей ошибка не
> Псевдо-SATA через QEMU/KVM, сделано (описание: postgrespro.ru/_qemu.md), но было не нужно
> > Светлана Деревянко (19.12.2025 16:12):
> > использует значение для более популярного типа, а оставшиеся два остаются закомментированными,
> > чтобы DBA было проще настроить точнее, если у него тип диска другой.
> Ok: 2025-12-19

#### PGPRO-16481 - Ошибка чтения блока при создании индекса на большой временной таблице
[PGPRO-16481](https://jira.postgrespro.ru/browse/PGPRO-16481)
> Highest, Ok: 2025-12-19

#### PGPRO-16263 - Разобраться с кодом page_repair в функции WaitReadBuffers после вливания master до 7 апреля в ent-master
[PGPRO-16263](https://jira.postgrespro.ru/browse/PGPRO-16263)
> Highest, Ok: 2025-12-18

#### PGPRO-16357 - pg_upgrade --swap и vm_rewrite
[PGPRO-16357](https://jira.postgrespro.ru/browse/PGPRO-16357)
> Highest, Ok: 2025-12-15

#### PGPRO-15402 - Соединение нельзя оставлять в состоянии PGRES_TUPLES_CHUNK после выполнения запроса
[PGPRO-15402](https://jira.postgrespro.ru/browse/PGPRO-15402)
> Ok: 2025-12-01

#### PGPRO-11700 - Добавить тест для multixact members
[PGPRO-11700](https://jira.postgrespro.ru/browse/PGPRO-11700)
> ждет чека от девелопера по падению теста на ent-15
> заасанить на Максима Орлова, переведено 2025-11-24

#### PGPRO-15901 - Ревью фикса: Make gbtbeginscan() as a wrapper around btbeginscan().
[PGPRO-15901](https://jira.postgrespro.ru/browse/PGPRO-15901)
> Ok: 2025-11-18

#### PGPRO-12968 - pageinpect: начать новую жизнь в Ent 18
[PGPRO-12968](https://jira.postgrespro.ru/browse/PGPRO-12968)
> менеджер бланБ Бернштейн для проблем задачи PGPRO-12968
> замечаения 2025-10-30, передал Карине Л.
> Ok: 2025-11-12

#### PGPRO-14028 - pg_pathman: починить тесты travis-ci на GitHub
[PGPRO-14028](https://jira.postgrespro.ru/browse/PGPRO-14028)
> ? непотребовалось

#### PGPRO-15430 - Обновить rum к PostgreSQL 18
[PGPRO-15430](https://jira.postgrespro.ru/browse/PGPRO-15430)
> Ok: 2025-10-23

#### PGPRO-14886 - Глобальные индексы: поддержка внешних ссылок на глобальный индекс
[PGPRO-14886](https://jira.postgrespro.ru/browse/PGPRO-14886)
> Тестил, странно что не на мерже, проверить. Не было мердж девелопера и забыл хо-хо
> Ok: 2025-10-21

#### PGPRO-13785 - Секционирование по ссылке (PARTITION BY REFERENCE)
[PGPRO-13785](https://jira.postgrespro.ru/browse/PGPRO-13785)
> Ok: 2025-10-21

#### PGPRO-14650 - Глобальные индексы: не работает блокировка на уровне строк
[PGPRO-14650](https://jira.postgrespro.ru/browse/PGPRO-14650)
> на Артеме, уточнить в связи с готовностью PGPRO-14886 и PGPRO-13785.


<!-- =============================================================================================================== -->
## Error is not problem PG
<!-- --------------------------------------------------------------------------------------------------------------- -->

[1]
t/002_pg_upgrade.pl ..... 15/?
#   Failed test 'pg_upgrade_output.d/ removed after pg_upgrade success'
#   at t/002_pg_upgrade.pl line 505.
t/002_pg_upgrade.pl ..... 20/? # Looks like you failed 2 tests of 21.
t/002_pg_upgrade.pl ..... Dubious, test returned 2 (wstat 512, 0x200)
Failed 2/21 subtests

2025-11-13 10:08:48.902 MSK [131610] LOG:  starting PostgreSQL 18devel on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
2025-11-13 10:08:48.902 MSK [131610] LOG:  Unix-domain socket path "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check/.s.PGSQL.20343" is too long (maximum 107 bytes)
2025-11-13 10:08:48.902 MSK [131610] WARNING:  could not create Unix-domain socket in directory "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check"

Note: move repo to 

[2]


<!-- =============================================================================================================== -->
## ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/
<!-- --------------------------------------------------------------------------------------------------------------- -->

```bash
CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
--enable-debug \
--enable-tap-tests \
--quiet \
--prefix=$(pwd)/debug-install


make -sj$(nproc) install && make -sj$(nproc) -C contrib/pgpro_gbtree install

./debug-install/bin/initdb -k -D ./debug-install/data --no-locale

./debug-install/bin/pg_ctl -D ./debug-install/data -l logfile start
./debug-install/bin/pg_ctl -D ./debug-install/data -l logfile stop


cat > statment.sql << EOF
select version();
EOF

./debug-install/bin/psql --pset=pager=off -d 'postgres' -f statment.sql


```

[3]

variable PG_TEST_NOCLEAN is set, the data directories will be retained
regardless of test status.  This environment variable also prevents the
test's temporary directories from being removed.

[PG_TEST_NOCLEAN](https://git.postgresql.org/gitweb/?p=postgresql.git;a=commitdiff;h=4b15868b69)

[4]

не по задаче, может пригодится сообщение в консоль из таб теста выводится вот так ( принты идут в лог или требуют отдельной настройки )
diag("Сообщение в консоль");



Петька спрашивает: "Василий Иванович! А какой экзамен ты в академию не
смог сдать?" "Математику, Петька. Они меня попросили разложить
квадратный трехчлен. А я его не только разложить - я его представить
себе не могу!"

[5]

```sql
-- Можно проверить что что-то из conf не может быть применено
select * from pg_file_settings where error is not null;
```

[6]

Основные навигационные действия
1. Навигация назад/вперёд
   Windows/Linux: Ctrl + Alt + ← (назад) / Ctrl + Alt + → (вперёд)

2. Последние просмотренные файлы
   Windows/Linux: Ctrl + E

3. Последние изменения в коде
   Windows/Linux: Ctrl + Shift + Backspace

4. Навигация по истории курсора
   Windows/Linux: Ctrl + Shift + E

[7]

В IT (и особенно в разработке ПО, GUI, графике) правильный термин зависит от контекста:

Opacity — самый точный и технический термин. Означает степень непрозрачности.

Пример: setOpacity(0.5f);

Transparency — свойство прозрачности (антоним Opacity).

Пример: Enable transparency.

Alpha (канал) — используется для описания прозрачности в цветовых моделях (RGBA).

Пример: Alpha blending, Alpha channel.

Какой термин выбрать?
Форма / Окно (Window/Form): Чаще используют Opacity (например, Window Opacity).

Изображение (Image/Texture): Используют Alpha или Transparency.

Web (CSS): Используют opacity (свойство) или transparent (значение).

[8]

Быстрое решение (для текущего проекта)
File → Settings (Windows/Linux) или CLion → Preferences (macOS)

Build, Execution, Deployment → Python Interpreter

В выпадающем списке выберите System Interpreter:

Нажмите на шестерёнку ⚙ → Add

Выберите System Interpreter

Укажите путь /usr/bin/python или выберите из списка

[9]
https://www.vishnevskogo.ru/patients/enciclopedia-pacient/abdominalnaya-khirurgiya/gastrointestinalnaya-stromalnaya-opukhol-gist

Гастроинтестинальная стромальная опухоль (GIST)

Гастроинтестинальная стромальная опухоль (GIST) составляет примерно 1% от всех 
злокачественных опухолей желудочно-кишечного тракта, но 80% от сарком данной локализации. 
В последние два десятилетия заболеваемость в странах Европы и Северной Америки выросла в 2-3 раза.

Сегодня основным методом лечения GIST является хирургический, 

[10]


В контексте сравнения кода *Tree Diff* и *Hamming Distance* решают фундаментально разные задачи, 
хотя обе используются для измерения "расстояния" между структурами данных.

Вот ключевое различие:

*   **Hamming Distance** работает с **плоскими последовательностями фиксированной длины** (например, строки или хеши). 
Она считает количество позиций, в которых символы различаются. 
Это простой и быстрый способ оценить различия, но он не учитывает структуру (вставки или удаления смещают позиции) 
и не подходит для сравнения кода как иерархической структуры .
*   **Tree Diff** работает с **иерархическими древовидными структурами** (например, AST). Она вычисляет минимальное количество операций (вставка, удаление, перемещение, обновление узлов) для преобразования одного дерева в другое . Именно этот подход лежит в основе современных инструментов сравнения кода, так как он учитывает синтаксическую структуру программы.

### 🌳 Tree Diff: Сравнение кода на уровне синтаксиса

Идея Tree Diff заключается в том, чтобы представить код в виде **Abstract Syntax Tree (AST)** — дерева, 
которое отражает синтаксическую структуру программы. Различия между двумя версиями кода ищутся путем сравнения этих деревьев.

*   **Как это работает**: Вместо сравнения строк (как классический `diff`), 
алгоритмы Tree Diff ищут наибольшие общие поддеревья (mapping) и затем вычисляют **edit script** — набор операций 
для преобразования одного AST в другой. 
Например, инструмент **GumTree** использует для этого двухфазный подход: сначала находит идентичные поддеревья, 
а затем сопоставляет оставшиеся узлы на основе схожести их дочерних элементов.
*   **Преимущества**: Tree Diff может точно определять перемещения (`Move`) целых блоков кода, которые при текстовом сравнении выглядят как удаление и вставка . Как показывают исследования, для поиска перемещений кода AST-инструменты значительно превосходят текстовые `diff` .
*   **Применение**: Используется в инструментах для анализа изменений кода, поиска клонов, автоматического слияния веток и обратного проектирования .

### ➕ Hamming Distance vs. Levenshtein Distance

Часто Tree Diff путают не только с Hamming, но и с Levenshtein distance. Важно понимать разницу:

*   **Hamming Distance**: Работает только со строками **одинаковой длины**. Сравнивает символы на одинаковых позициях.
*   **Levenshtein Distance**: Также работает со строками, но позволяет вставки, удаления и замены символов. 
Таким образом, она может сравнивать строки разной длины . Это более гибкий, но все еще "плоский" подход.

### 💎 Итог

Хотя **Hamming Distance** является базовой метрикой для сравнения данных фиксированной длины, для анализа кода она малопригодна. 
**Tree Diff**, сравнивая синтаксические деревья, является наиболее точным подходом для измерения расстояния между программами, 
так как учитывает их иерархическую структуру. 
Однако, это сложная вычислительная задача, и на практике многие инструменты используют эвристики для ускорения работы, 
приближаясь к оптимальному результату.

[11]

```bash
git checkout -f origin/master 

git cherry -v origin/ent-master origin/master | grep 9a60f295bcb186a729d04e76377b7f122b2a1dd9
# out
# + 9a60f295bcb186a729d04e76377b7f122b2a1dd9 Strip removed-relation references from PlaceHolderVars at join removal

git show 9a60f295bcb186a729d04e76377b7f122b2a1dd9
# out
# commit 9a60f295bcb186a729d04e76377b7f122b2a1dd9 (HEAD, origin/master, origin/HEAD)
# Author: Richard Guo <rguo@postgresql.org>
# Date:   Mon Jun 22 10:40:40 2026 +0900
# ...


cd ~/ent/
git checkout -f origin/ent-master

cd ~/pgpro/
git checkout -f origin/master

git checkout -f origin/ent-master

./gumtree webdiff ~/pgpro/src/backend/optimizer/plan/analyzejoins.c ~/ent/src/backend/optimizer/plan/analyzejoins.c

```

[12]

Для локального запуска GitHub Actions workflows, в том числе `ci.yml`, используется утилита `act`. Она эмулирует окружение GitHub Actions у вас на машине, позволяя тестировать изменения до отправки в репозиторий.

### Шаг 1: Установите `act`

**Основное требование**: на вашей машине должен быть установлен и запущен **Docker**, так как `act` использует его для изоляции окружений.

Самый простой способ установки — использовать скрипт:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/nektos/act/master/install.sh | sudo bash
```

> Для других способов (например, `brew install act` на macOS или установка из релизов) обратитесь к [официальной документации act](https://nektosact.com/installation/index.html).

### Шаг 2: Запустите ваш workflow

Перейдите в корневую директорию вашего проекта (ту, где находится папка `.github`) и выполните одну из команд:

*   **Запустить workflow по умолчанию (обычно на событие `push`)**:
    ```bash
    act
    ```
    Эта команда найдет и выполнит все подходящие workflows.

*   **Запустить конкретный workflow-файл (`ci.yml`)**:
    ```bash
    act -W .github/workflows/ci.yml
    ```
    Это полезно, если в репозитории несколько файлов.

*   **Запустить конкретную job (например, `test`) из вашего `ci.yml`**:
    ```bash
    act -j test
    ```
    Так вы запустите только указанную задачу, что удобно для быстрой проверки.

*   **Симулировать конкретное событие (например, `pull_request`)**:
    ```bash
    act pull_request
    ```
    Это запустит workflow, как если бы он был инициирован созданием pull request'а.

### Шаг 3: Учтите важные нюансы

*   **Docker-образы:** По умолчанию `act` использует образ `catthehacker/ubuntu:act-latest`, который хорошо соответствует `ubuntu-latest` от GitHub. Вы можете задать свой образ с помощью флага `-P`:
    ```bash
    act -P ubuntu-latest=ghcr.io/catthehacker/ubuntu:act-latest
    ```

*   **Секреты (Secrets):** Ваш workflow почти наверняка использует секреты (например, `GITHUB_TOKEN`). Чтобы передать их `act`, создайте файл `.secrets` в корне проекта (и **никогда не коммитьте его!**) в формате `KEY=VALUE` и передайте его в `act`:
    ```bash
    act --secret-file .secrets
    ```
    Или передайте один секрет прямо в команде: `act -s GITHUB_TOKEN=ваш_токен`.

*   **Матрицы (Matrix Strategy):** `act` умеет обрабатывать матрицы. Чтобы запустить конкретную комбинацию (например, для Python 3.12), используйте флаг `--matrix`:
    ```bash
    act -j test --matrix python-version:3.12
    ```


*   **Список всех jobs:** Чтобы увидеть, какие workflows и jobs доступны для запуска, выполните:
    ```bash
    act --list
    ```
    
[13]
This is an internal inconsistency rather than a user-facing bug.
Это внутреннее несоответствие, а не ошибка, видимая пользователю.


[14]

Не работать JaCarta, что делаю, запускаю ОС, логинюсь под пользователем, втыкаю аппаратный токен, 
нажимаю кнопочку, очень долго интенсивно моргает? но никакого кода нужного для двухфазной аутоидентификации нет. 
Однако если запустить хром - браузер по умолчанию, то после этого токен начинает работать и выдавать коды. 
В чем может быть дело SELinux отключен.


$ ps aux | grep [p]cscd
pcscd       8871  0.0  0.0 340012  8964 ?        Ssl  09:50   0:00 /usr/bin/pcscd --foreground --auto-exit
$ ps -o ppid= -p 8871
1
$ cat /proc/8871/cgroup
0::/system.slice/pcscd.service
$ systemctl status pcscd.socket
● pcscd.socket - PC/SC Smart Card Daemon Activation Socket
Loaded: loaded (/usr/lib/systemd/system/pcscd.socket; enabled; preset: enabled)
Active: active (running) since Thu 2026-10-29 09:40:55 MSK; 27min ago
Invocation: 4b47e8a4072046db90d4883369253f9d
Triggers: ● pcscd.service
Listen: /run/pcscd/pcscd.comm (Stream)
Tasks: 0 (limit: 37856)
Memory: 0B (peak: 512K)
CPU: 1ms
CGroup: /system.slice/pcscd.socket

Oct 29 09:40:55 fedora systemd[1]: Starting pcscd.socket - PC/SC Smart Card Daemon Activation Socket...
Oct 29 09:40:55 fedora systemd[1]: Listening on pcscd.socket - PC/SC Smart Card Daemon Activation Socket.


Вывод systemctl status pcscd.socket подтверждает нашу предыдущую догадку: сокет активирован и работает нормально, 
но сам демон pcscd запускается только по требованию. Ваш pcscd (PID 8871) запущен с параметром --auto-exit, 
что означает его автоматическое завершение при отсутствии клиентов. 
Нажатие кнопки на токене не является запросом на подключение к сокету, поэтому pcscd не "просыпается" и код не генерируется. 
Только когда Chrome или плагин JC-WebClient подключаются к сокету, systemd запускает pcscd, и токен начинает работать.

Решение: отключить --auto-exit и держать pcscd постоянно работающим
Это именно тот метод, который рекомендуется в документации Astra Linux для решения проблемы "плавающих" ошибок с токенами, вызванных автоматическим выходом pcscd.

Шаги следующие:

$ sudo tee /etc/systemd/system/pcscd.service.d/override.conf > /dev/null <<'EOF'
[Service]
ExecStart=
ExecStart=/usr/sbin/pcscd --foreground
EOF
$ sudo systemctl daemon-reload
$ sudo systemctl restart pcscd.service
$ systemctl cat pcscd.service
... в конце файла появится
# /etc/systemd/system/pcscd.service.d/override.conf
[Service]
ExecStart=
ExecStart=/usr/sbin/pcscd --foreground


daemon-reload — systemd перечитывает юниты (включая ваш drop-in из systemctl edit). 
Без него restart может запустить старую версию ExecStart с --auto-exit, потому что systemd ещё не знает об изменениях.

restart — перезапускает pcscd уже с новой командной строкой (без --auto-exit).

После перезагрузки
$ ps aux | grep [p]cscd
$ sudo systemctl enable pcscd.service

$ sudo systemctl start pcscd.service
$ ps aux | grep [p]cscd
pcscd       5488  0.2  0.0  28024  6336 ?        Ssl  11:49   0:00 /usr/sbin/pcscd --foreground
$ и тогда токен работает без хрома

То, что после ручного запуска `pcscd` токен работает без Chrome, подтверждает, что направление решения было верным. Проблема «не запускается автоматически после перезагрузки» возникает потому, что **вы включили `pcscd.service`, но `pcscd.socket` по-прежнему участвует в активации, а механизм сокет-активации Fedora имеет более высокий приоритет, из-за чего служба не запускается активно при загрузке системы**.

### Почему после перезагрузки всё возвращается в исходное состояние

В Fedora `pcscd` по умолчанию использует механизм **сокет-активации**: systemd сначала создаёт сокет `/run/pcscd/pcscd.comm`, и только когда какая-либо программа (например, Chrome) пытается подключиться к этому сокету, systemd запускает `pcscd.service`. Хотя вы выполнили `systemctl enable pcscd.service`, если `pcscd.socket` также включён, systemd при загрузке может отдать приоритет сокету и не запускать службу активно.

Вы можете проверить текущее состояние обеих служб:

```bash
systemctl is-enabled pcscd.service pcscd.socket
systemctl status pcscd.socket
```

Если `pcscd.socket` также `enabled`, это и есть причина.

### Решение: отключить активацию через сокет и использовать только автозапуск службы

Выполните следующую команду, чтобы `pcscd.service` стал единственным способом запуска:

```bash
# 1. Остановить и отключить сокет (предотвратить перехват запуска через сокет)
sudo systemctl stop pcscd.socket
sudo systemctl disable pcscd.socket

# 2. Убедиться, что служба включена
sudo systemctl enable pcscd.service

# 3. Перезагрузить систему для проверки
sudo reboot
```

После перезагрузки проверьте:

```bash
ps aux | grep [p]cscd
```

Если вы увидите `pcscd` в состоянии `Ssl` **до** запуска Chrome, это означает, что автозапуск вступил в силу. 
В этот момент нажатие кнопки на токене должно генерировать код без необходимости открывать браузер.

### Дополнительная проверка

Если после перезагрузки `pcscd` всё ещё не работает, проверьте, не заблокирована ли служба:

```bash
systemctl status pcscd.service
systemctl list-unit-files | grep pcscd
```

Убедитесь, что `pcscd.service` отображается как `enabled`, а не `masked` или `disabled`. 
Согласно документации Fedora, некоторые версии `pcscd` могут требовать одновременно `systemctl enable pcscd` 
и `systemctl enable pcscd.socket` для работы, но это противоречит вашему текущему подходу «ручной запуск работает нормально, автозапуск не работает». 
Поэтому в первую очередь попробуйте описанный выше способ с отключением сокета — это позволит избежать неопределённости, связанной с сокет-активацией.

Современные токены (и JaCarta WebPass в том числе) — это составные USB-устройства. Один и тот же физический токен может одновременно предоставлять несколько интерфейсов:

CCID — «смарт-карточный» интерфейс, с которым работает pcscd;

HID — «клавиатурный» интерфейс, через который токен «печатает» OTP-код.

Эти интерфейсы — разные каналы, но они принадлежат одному устройству и управляются одной прошивкой. И вот ключевой момент: прошивка токена может требовать, чтобы CCID-канал был инициализирован (то есть pcscd запущен и «взял» устройство под управление), прежде чем она начнёт нормально обслуживать HID-канал и обрабатывать нажатия кнопки.

Иными словами, pcscd не «передаёт код» и не «участвует в HID» — он инициализирует ту часть токена, которая отвечает за CCID, и тем самым переводит устройство в полностью рабочее состояние. После этого HID-канал начинает отдавать коды при нажатии кнопки.


Понимаю ваше разочарование. То, что вы сделали всё по инструкции, а после перезагрузки сервис не стартовал, указывает на то, что в Fedora у `pcscd.service` есть скрытая зависимость от сокета, которую нужно обойти.

### 🔍 Почему это произошло

Даже после `systemctl disable pcscd.socket`, служба `pcscd.service` может содержать директиву `Requires=pcscd.socket` или `Also=pcscd.socket` в своём оригинальном юните. Если сокет отключён, systemd может посчитать, что зависимость не выполнена, и не запустить службу при загрузке, хотя ручной `systemctl start` сработает (он игнорирует некоторые зависимости).

### 🛠️ Решение: принудительно переопределить зависимости

Вам нужно создать (или отредактировать) файл переопределения для `pcscd.service`, чтобы разорвать связь с сокетом и заставить службу запускаться самостоятельно.

Выполните:
```bash
sudo systemctl edit pcscd.service
```

В открывшемся редакторе добавьте следующие строки:
```ini
[Unit]
# Убираем зависимость от сокета
Requires=
After=
# Убеждаемся, что служба запускается в обычном режиме
DefaultDependencies=yes

[Install]
# Убираем привязку к сокету при установке
Also=
WantedBy=multi-user.target
```

Сохраните файл и выполните:
```bash
sudo systemctl daemon-reload
sudo systemctl enable pcscd.service
sudo reboot
```

После перезагрузки проверьте статус:
```bash
systemctl status pcscd.service
```
Теперь он должен быть в состоянии `active (running)` **до** того, как вы запустите Chrome или вставите токен.

### 💡 Альтернативный (менее элегантный) способ

Если возиться с зависимостями не хочется, можно просто создать пользовательскую службу-обёртку, которая будет запускать `pcscd` при старте системы, игнорируя все проблемы с оригинальным юнитом. Но первый способ чище и правильнее с точки зрения архитектуры systemd.

Если и это не поможет, пришлите вывод `systemctl cat pcscd.service` (именно `cat`, а не `status`) — я посмотрю, какие именно зависимости прописаны в вашем конкретном дистрибутиве.
