
`git init`
Если переменная среды GIT_DIR установлена, то она задаёт путь, 
который будет использоваться вместо .git в качестве базового пути для создания репозитория.

```bash
# 
unset GIT_DIR

# Сброс переменных git для текущей сессии терминала, 
# метод рекомендуется сообществом Git для предотвращения ошибок при работе с чужими репозиториями в хуках или скриптах.
unset $(git rev-parse --local-env-vars)
```


```bash
cd ~/sandbox/git/test-2/
unset $(git rev-parse --local-env-vars)

git init --initial-branch=test

git branch --show-current

# накопировали кода в инициализированный репозиторий, можно было и наоборот, инициализировать папку с кодом
git add .

git commit -m "add code to repo"


```

```bash
cd ~/sandbox/git/
git clone --no-local --no-hardlinks ~/sandbox/git/test-2/ test-3

cd test-3
echo "test str" >> README.md
git status
git add .

git commit -m "add code 2 to repo"

# Сделать 2 "голым" (это удалит рабочую директорию, но сохранит историю) git config core.bare true
# Примечание: Если вы только создаёте такой репозиторий, правильнее сразу использовать git init --bare.
cd ~/sandbox/git/test-2/
git config core.bare true

cd ~/sandbox/git/test-3/
git push


cd ~/sandbox/git/
git clone --no-local --no-hardlinks ~/sandbox/git/test-2/ test-4
 
cd test-4
git log --oneline
echo "test str 2" >> README.md
git status
git add .

git commit -m "add code 2 to repo"
git commit --amend -m "add code 3 to repo"
```



```bash
#  ############################################################################
#  Каждая команда выполняется отдельно в одном терминале. Не скрипт
#  ############################################################################

export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"

cd ~/sandbox/git/

# Создаем голый локальный репозиторий из удаленного pgpro
unset $(git rev-parse --local-env-vars)
git clone --no-local --no-hardlinks --bare git@git.postgrespro.ru:pgpro-dev/postgrespro.git postgrespro/bare

cd postgrespro/bare/

# Узнать что репозиторий - баре
git rev-parse --is-bare-repository

# Узнать ветку на которую смотрит указатель HEAD
git symbolic-ref HEAD
# Переключить указатель HEAD в баре репозитории на другую ветку
# т.к. команда `git checkout ent-master` не отработает 
# т.к. предполагает после переключения указателя на ветку изменение содержимого рабочей директории, которой у баре нет.
git symbolic-ref HEAD refs/heads/ent-master

git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
# > 04e9b91cf427fbe93512f6d3355eb65aee248d96  (HEAD -> ent-master)
# >    --> commit date: 2026-10-22 15:48:16 +0300, author date: 2026-10-22 15:15:58 +0300
# >    --> Ekaterina Gololobova: [DOC][PGPRO-21292] Add a step to update biha-utils manually

# Выполнить команду в каталоге bare-репозитория:
git remote -v
# -> origin  git@git.postgrespro.ru:pgpro-dev/postgrespro.git (fetch)
# -> origin  git@git.postgrespro.ru:pgpro-dev/postgrespro.git (push)
# Если вывод не пустой, это означает, что URL источника был записан 
# (даже если при клонировании не была настроена полная конфигурация). 
# и можно попробовать `git push origin <branch>` напрямую.
#
# Если вывод пуст: это означает, что Git не сохранил никакой информации об удалённом репозитории, 
# и необходимо вручную указать адрес назначения, например:
git push <URL или путь> <branch>

# Если вывод `git remote -v` не пустой т.е. возможен fetch, делаем:
# Обновляем по одной ссылке свой баре репозиторий
git fetch origin ent-master
# В bare-репозитории после `git fetch` создаётся только временная ссылка FETCH_HEAD, 
# и не создаётся (или не обновляется) удалённая ветка origin/master.
git update-ref refs/heads/ent-master FETCH_HEAD

# При выполнении git clone --bare Git не настраивает автоматически правило отслеживания удалённых веток (refspec). 
# Это означает, что когда вы выполняете git fetch origin, Git загружает данные и записывает их в FETCH_HEAD, 
# но не создаёт ветку refs/remotes/origin/master

# Без данной настройки на баре репозитории не работает `git fetch --all`, 
# объяснение следует из описания что это за настройка.
git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
git fetch --all

git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
# > 04e9b91cf427fbe93512f6d3355eb65aee248d96  (HEAD -> ent-master, origin/ent-master)
# >    --> commit date: 2026-10-22 15:48:16 +0300, author date: 2026-10-22 15:15:58 +0300
# >    --> Ekaterina Gololobova: [DOC][PGPRO-21292] Add a step to update biha-utils manually


# Клонируем локальный репозиторий баре 
unset $(git rev-parse --local-env-vars)
git clone --no-local --no-hardlinks --bare . ../clone

cd ../clone

git remote -v
# > origin  /home/jomikk/sandbox/git/postgrespro/bare/. (fetch)
# > origin  /home/jomikk/sandbox/git/postgrespro/bare/. (push)

# Добавляем оригинальный upstream репозиторий
git remote add upstream git@github.com:postgres/postgres.git
git remote -v
# > origin  /home/jomikk/sandbox/git/postgrespro/bare/. (fetch)
# > origin  /home/jomikk/sandbox/git/postgrespro/bare/. (push)
# > upstream        git@github.com:postgres/postgres.git (fetch)
# > upstream        git@github.com:postgres/postgres.git (push)

git fetch upstream

git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" master
# > 1910daf98317bc321562e7d7436a791538825d0e  (upstream/master, upstream/HEAD, master)
# >    --> commit date: 2026-10-23 16:21:54 +0900, author date: 2026-10-23 16:21:54 +0900
# >    --> Michael Paquier: Fix handling of some SQL/JSON locations in query jumbling

#  ############################################################################
#  Ожидаем когда наши баре и клон отстанем от апстрима.
#  ############################################################################

git fetch upstream

git --no-pager log -n 2 --date=iso --pretty=format:"${gitmsg}" upstream/master
# > 896246ea10cb9d20f69d0442223ce5fa9b365636  (upstream/master, upstream/HEAD)
# >    --> commit date: 2026-10-23 10:29:45 -0400, author date: 2026-10-23 10:29:45 -0400
# >    --> Tom Lane: Remove faulty Asserts added by 1999fe227.
# > 
# > 1910daf98317bc321562e7d7436a791538825d0e  (master)
# >    --> commit date: 2026-10-23 16:21:54 +0900, author date: 2026-10-23 16:21:54 +0900
# >    --> Michael Paquier: Fix handling of some SQL/JSON locations in query jumbling


cd ../bare

git --no-pager log -n 2 --date=iso --pretty=format:"${gitmsg}" origin/master
# > 1910daf98317bc321562e7d7436a791538825d0e  (origin/master, origin/HEAD, master)
# >    --> commit date: 2026-10-23 16:21:54 +0900, author date: 2026-10-23 16:21:54 +0900
# >    --> Michael Paquier: Fix handling of some SQL/JSON locations in query jumbling
# > 
# > f52d405113c83f691fffac261bfec297209c21b4 
# >    --> commit date: 2026-10-23 08:02:18 +0900, author date: 2026-10-23 08:00:13 +0900
# >    --> Amit Langote: Temporarily remove a test case that hits an unfixed bug

cd ../clone

# Обновите локальную ветку master, чтобы она указывала на upstream/master:
# git update-ref refs/heads/master refs/remotes/upstream/master
#
# Эта команда принудительно перемещает локальную ветку master на тот же коммит, что и upstream/master (1910daf...). 
# Это аналог git reset --hard upstream/master, но работает в bare-репозитории 
git for-each-ref --format='%(refname:short)' refs/remotes/upstream/ \
  | sed 's|^upstream/||' \
  | while read b; do
      if git rev-parse --verify --quiet "refs/heads/$b" >/dev/null; then
        echo "update $b"
        git update-ref "refs/heads/$b" "refs/remotes/upstream/$b"
      else
        echo "skip $b (нет локальной ветки)"
      fi
    done
# > Не все ветки из апстрима сохраняются в ЕЕ репозитории, но ветка только указатель на коммит. 

git --no-pager log -n 2 --date=iso --pretty=format:"${gitmsg}" upstream/master
# > 896246ea10cb9d20f69d0442223ce5fa9b365636  (upstream/master, upstream/HEAD, master)
# >    --> commit date: 2026-10-23 10:29:45 -0400, author date: 2026-10-23 10:29:45 -0400
# >    --> Tom Lane: Remove faulty Asserts added by 1999fe227.
# > 
# > 1910daf98317bc321562e7d7436a791538825d0e 
# >    --> commit date: 2026-10-23 16:21:54 +0900, author date: 2026-10-23 16:21:54 +0900
# >    --> Michael Paquier: Fix handling of some SQL/JSON locations in query jumbling


git push origin +master:master
# или
git for-each-ref --format='%(refname:short)' refs/remotes/upstream/ \
  | sed 's|^upstream/||' \
  | while read b; do
      if git rev-parse --verify --quiet "refs/heads/$b" >/dev/null; then
        echo "update $b"
        git push --force-with-lease origin "+$b:$b" || echo "FAILED: $b"
      else
        echo "skip $b (нет локальной ветки)"
      fi
    done


cd ../bare

git --no-pager log -n 2 --date=iso --pretty=format:"${gitmsg}" master
# > 896246ea10cb9d20f69d0442223ce5fa9b365636  (master)
# >    --> commit date: 2026-10-23 10:29:45 -0400, author date: 2026-10-23 10:29:45 -0400
# >    --> Tom Lane: Remove faulty Asserts added by 1999fe227.
# > 
# > 1910daf98317bc321562e7d7436a791538825d0e  (origin/master, origin/HEAD)
# >    --> commit date: 2026-10-23 16:21:54 +0900, author date: 2026-10-23 16:21:54 +0900
# >    --> Michael Paquier: Fix handling of some SQL/JSON locations in query jumbling

# остается отправить в оригинальный git push --force-with-lease origin master
# После этого origin/master в bare-репозитории обновится до 896246e, и вывод git log покажет обе метки на одном коммите. 

```

```markdown
**Вопрос:** 
что означает эта настройка
git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
для баре и обычного репозитория?

Эта настройка — **refspec** (спецификация ссылок) — является ключевым механизмом, определяющим, 
как Git при выполнении `fetch` сопоставляет ветки удалённого репозитория с локальными ссылками.

Её значение: `+refs/heads/*:refs/remotes/origin/*`

### 🔍 Разбор значения

- **`+` (знак плюс)**: означает «принудительное обновление». 
  Даже если обновление не является fast-forward (т.е. перезаписывает существующую историю), 
  оно всё равно будет выполнено. Без него Git отклонил бы не-fast-forward обновления.
- **`refs/heads/*` (источник)**: шаблон ссылок на стороне удалённого репозитория. `*` — это подстановочный знак, 
  соответствующий **всем веткам** удалённого репозитория (например, `master`, `dev`, `cast-master` и т.д.).
- **`refs/remotes/origin/*` (назначение)**: шаблон локальных ссылок. Он указывает 
  Git сохранять полученные ветки в локальное пространство имён `refs/remotes/origin/`, 
  создавая так называемые «ветки удалённого отслеживания» (remote-tracking branches), 
  например `origin/master`, `origin/dev` и т.д..

Проще говоря, эта настройка означает: 
**«при выполнении `git fetch` скачать все ветки из удалённого репозитория `origin` 
и сохранить их локально в виде `origin/имя-ветки`»**.

### 🎯 Различия в поведении: обычный репозиторий vs. bare-репозиторий

**1. Обычный репозиторий (с рабочим каталогом)**
Обычно вам **не нужно** вручную настраивать эту строку. При выполнении `git clone` (без `--bare`) 
Git автоматически создаёт эту конфигурацию refspec. Поэтому ваш `git fetch origin` или `git fetch --all` 
работает нормально и автоматически обновляет `origin/master`, `origin/dev` и другие ссылки удалённого отслеживания, 
позволяя вам просматривать или объединять изменения.

**2. Bare-репозиторий (без рабочего каталога)**
Это как раз причина ваших предыдущих проблем. При выполнении `git clone --bare` Git **не создаёт** 
эту конфигурацию `remote.origin.fetch`. Поэтому:
- Хотя URL `origin` сохранён, `git fetch origin` (без указания конкретной ветки) не знает, 
  «какие ветки скачивать и куда их сохранять», и в итоге может только записать `FETCH_HEAD` или ничего не сделать.
- `git branch -r` всегда будет пустым, потому что `origin/*` вообще не существует.
- Инструменты (например, LazyGit или интеграция с редактором), которым нужно читать удалённые ветки,
  «не увидят» никаких удалённых веток.

Вручную настроив эту строку, вы фактически «дополняете» для bare-репозитория то, что `git clone --bare` 
не сделал автоматически, восстанавливая стандартную логику `fetch`. 
После настройки `git fetch origin` будет нормально создавать и обновлять `origin/*`, 
и ваши последующие команды `git update-ref` смогут напрямую использовать эти ссылки удалённого отслеживания.

```





```bash
git rev-list --all --parents | grep "8d66a95f0211f5ea33b68c799d8a6a251dd16036"

```

```bash
# Разбор флагов и логики
#  --graph: Рисует ASCII-граф истории, визуально показывая линии веток и слияний.
#  
#  --first-parent: Это ключевой флаг для вашей задачи. Он заставляет git log 
#  при проходе по истории игнорировать коммиты, пришедшие из слияний вторых родителей, 
#  и показывать только цепочку «первых родителей». Для master это означает, 
#  что вы увидите прямую линию его основной истории, без боковых ответвлений от слияний.
#  
#  master..А: Диапазон, который означает «показать коммиты, которые есть в А, но нет в master». 
#  В сочетании с --first-parent это даст вам коммиты, которые «наросли» на А после того, как она ответвилась от основной линии master.
#  
#  --boundary: Добавляет к выводу граничный коммит — тот самый коммит в master, от которого ответвилась А (он будет помечен знаком -). 
git log --graph --oneline --decorate --first-parent origin/ent-master..origin/20065-ent-master --boundary

```

```bash
export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"

git --no-pager log  -n 50 --date=iso --pretty=format:"${gitmsg}" --graph --decorate --first-parent origin/ent-master --boundary origin/20065-ent-master

# Точку ответвления А можно найти отдельно:
git merge-base origin/ent-master origin/20065-ent-master
```


```bash
# Получить список всех проектов
# Используйте эндпоинт GET /projects. Он вернёт список проектов, к которым у вас есть доступ, с их числовыми id .
# 
# bash
curl -k -v "https://git.postgrespro.ru/api/v4/projects?per_page=100"

# Запрос информации о пользователе
 "https://git.postgrespro.ru/api/v4/user"
 "https://git.postgrespro.ru/api/v4/projects?per_page=100"
 "https://git.postgrespro.ru/api/v4/projects/pgpro-dev%2Fpostgrespro"
 "https://git.postgrespro.ru/api/v4/projects/2/pipelines?status=failed"
 "https://git.postgrespro.ru/api/v4/projects/2/pipelines/1503682/jobs?status=failed"
 "https://git.postgrespro.ru/api/v4/projects/2/pipelines/1503682/jobs/1503682/trace"

```

















