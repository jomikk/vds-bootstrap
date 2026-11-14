
## Link

[Как устроена CI, где хранится и как запускается](https://git.postgrespro.ru/pgpro-dev/ci/gitlab-profile)
[GitLab CI в Postgres Pro](https://git.postgrespro.ru/pgpro-dev/ci)

[Внутренние и внешние семинары](https://confluence.postgrespro.ru/spaces/LIFE/pages/2654408)

Проблемы 
[Чем полезна билдфарма для разработки](https://confluence.postgrespro.ru/spaces/DEV/pages/319798239/2026-01-16+%E2%80%94+%D0%A0%D0%B5%D1%82%D1%80%D0%BE%D1%81%D0%BF%D0%B5%D0%BA%D1%82%D0%B8%D0%B2%D0%B0+%D1%80%D0%B5%D0%BB%D0%B8%D0%B7%D0%BE%D0%B2+2025?focusedCommentId=329747878#comment-329747878)

Послушав (Октябрь 2023)
[CI/CD в Postgres Pro — ч. 1. Jira и GitLab CI](https://nextcloud.postgrespro.ru/f/1391885)
[CI/CD в Postgres Pro — ч. 2. Buildfarm и жизнь после Done](https://nextcloud.postgrespro.ru/f/1392075)

[Автопроверка мердж реквестов](https://nc.postgrespro.ru/f/2353494)

Мысль:

... И вянет, как цветок, решимость наша
В бесплодье умственного тупика,
Так погибают замыслы с размахом,
В начале обещавшие успех
От промедленья долгого ... 

## Подготовка

Создаем в GitLab персональный токен доступа:
[User Settings]/[Preferences] -> [Access] -> [Personal access tokens]
достаточно Legacy token, помещаем токен в файл, копия которого доступна только один раз при создании.

```bash
# Создаём пустой файл ~/.gitlab_token с правами доступа 600 (только владелец может читать и писать).
test -f ~/.gitlab_token || install -m 600 /dev/null ~/.gitlab_token
```

Вырианты применения.

Вариант 1: 
Не экспортировать, а читать по требованию через функцию или алиас, который читает файл в момент вызова,
поместив функции в `~/.bashrc`:

```bash
# Function
# ---------------------------------------------------------------------------------------------------------------------
gl-token() {
    cat ~/.gitlab_token
}
gl-curl() {
    curl  --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
}
```

Вариант 2: 
Читать и не экспортировать
```bash
# в ~/.bashrc
if [ -r ~/.gitlab_token ]; then
    IFS= read -r GITLAB_TOKEN < ~/.gitlab_token
    # без export — переменная только в текущей shell
fi
```
- `IFS= read -r` — читает строку целиком, без интерпретации обратных слэшей и без обрезки пробелов.
- `< ~/.gitlab_token` — читает из файла, не с терминала.
- без `export` - переменная не попадёт в окружение дочерних процессов. 
- Она будет доступна только в текущей оболочке (и в функциях/скриптах, которые вы явно запустите через `source`, но не в отдельных `bash -c`).
- `-s` не нужен: в `.bashrc` ввод не эхоится, потому что он не с терминала.

Вариант 3:
Через `TOKEN=$(cat ~/.gitlab_token)` в этом случае, если токен нужен именно как экспортируемая переменная для дочерних процессов, 
учесть нюансы: 
- использовать `export` только если действительно нужно;
- токен будет виден в `ps e`, `/proc/*/environ` и наследоваться всеми потомками.

Учесть, что `.bashrc` читается для интерактивных не-login shell. 
Если скрипты запускаются через `bash script.sh` или cron, `.bashrc` там не подхватывается и токен надо читать в самом скрипте. 


## Примеры использования

```bash
# Проверяем статусы джоб на пайплайне
export job=13515166
export pipeline=1509658
export project="https://git.postgrespro.ru/api/v4/projects/2"

gl-curl --request GET "${project}/pipelines/${pipeline}/jobs?include_retried=true" | \
jq -r '.[] | "\(.name): \(.status)"' | grep 'AMD64 Debian 13 (extra flags):'
```

```bash
# Статус по джобе
export job=13515166
export project="https://git.postgrespro.ru/api/v4/projects/2"

gl-curl --request GET "${project}/jobs/${job}" | \
jq -r '"Job \(.id) (\(.name)): \(.status)\nstage: \(.stage)\nref: \(.ref)\nduration: \(.duration)s\n\(.web_url)"'
```

```bash
# Повторить джобу
export job=13515166
export project="https://git.postgrespro.ru/api/v4/projects/2"

retry_job=$(gl-curl --request POST "${project}/jobs/${job}/retry" | jq -r '.id')
```

```bash
export job=13516224
export project="https://git.postgrespro.ru/api/v4/projects/2"

status=$(gl-curl --request GET "${project}/jobs/${job}" | jq -r '.status')
echo "job : ${job}, status : ${status}"
```

```bash
{
  # Получить для джобы статус, данные о ранере и трейс исполнения
  {
    export job=13469667
    export project="https://git.postgrespro.ru/api/v4/projects/2"
    export cilog=~/sandbox/ci-tests
  }
  {
    gl-token() {
      cat ~/.gitlab_token
    }
    gl-curl() {
      curl  --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
    }
  
    for func in gl-token gl-curl; do
      export -f "${func}"
    done
  }
  {
    mkdir -p ${cilog} ${cilog}/tmp ${cilog}/failed
    
    resp=${cilog}/tmp/response-${job}
    trace=${cilog}/trace-by-job-${job}.log
    
    for attempt_status in {1..10}; do
      gl-curl --request GET "${project}/jobs/${job}" > ${resp}
      status=$(jq -r '.status' ${resp})
      status=${status:-null}
      if [ -z "${status}" ] || [ "${status}" = "null" ]; then
        sleep 2
      else
        break
      fi
    done
      
    for attempt_runner in {1..10}; do
      gl-curl --request GET "${project}/jobs/${job}/trace" > ${trace}
      runner=$(sed -n 's/.*CI_RUNNER_ID="\([0-9]*\)".*/\1/p' "${trace}" | head -n1)
      runner=${runner:-null}
      if [ -z "${runner}" ] || [ "${runner}" = "null" ]; then
        sleep 2
      else
        break
      fi
    done
    
    {
      echo '# ================================================================'
      echo "job : ${job}, status (${attempt_status}) : ${status}, runner id (${attempt_runner}) : ${runner}"
      echo "trace : ${trace}"
      echo
      grep 'CI_RUNNER' ${trace}
    }
  }
}
```
```bash
{
  # Посмотреть лог CI
  export cilog=~/sandbox/ci-tests
  export job=13469667
  sed -E 's/\[([0-9;]+m)/\x1b[\1/g' ${cilog}/trace-by-job-${job} 
}
```

```bash
{
  {
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    
    pipelines-check-gl 0 && echo "Ok" || echo "Err"
    pipelines-check-gl 1509658 && echo "Ok" || echo "Err"
    
    # filter='.[] | "pipeline : \(.id), iid : \(.iid), status : \(.status), ref: \(.ref), sha: \(.sha[0:8]), created: \(.created_at // "null")"'
    # pipelines-gl "${filter}" 150
  }
}
```

```bash
{
  {
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    
    filter='.[] | "pipeline : \(.pipeline.id), job : \(.id), status : \(.status), name : \(.name), stage : \(.stage), duration : \(.duration), created: \(.created_at // "null"), runner_id: \(.runner.id // "null"), started: \(.started_at // "null")"'
    jobs-gl 1509658 "${filter}" 1
    # jobs-gl 0 "${filter}"
  }
}
```

```bash
{
  # Создание БД недавнего CI
  {
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    
#    filter='.[] | [
#        .id, .iid, .status, .ref, (.sha[0:8]), (.created_at // "")
#      ] | @tsv'
#    pipelines-gl "${filter}" 2000
    
    filter='.[] | [
        .pipeline.id,
        .id,
        .status,
        .name,
        .stage,
        (.duration // ""),
        (.created_at // ""),
        (.runner.id // ""),
        (.started_at // "")
      ] | @tsv'
    rm -f ${cilog}/jobs-gl-filter.log
    for pipeline in {1510000..1508000}; do
    # while IFS=$'\t' read -r pipeline iid status ref sha created; do
      # echo "pipeline=${pipeline}"
      # ... используем ${pipeline}, ${iid}, ${status}, ${ref}, ${sha}, ${created}
      
      pipelines-check-gl ${pipeline} && jobs-gl ${pipeline} "${filter}"
    done
    # done < "${cilog}/pipelines-gl-filter.log"
  }
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
#  {
#    ccache --clear --zero-stats
#    wait
#    ccache -s
#  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ${cilog}/pgpro
    git-pg 'origin/ent-master'
    install-pg
    init-pg
    start-pg
  }
  {
    psql-f ${ppg}/ci/ci-database-ddl-v1.sql
    # psql-c "\copy gitlab_pipelines (id, iid, status, ref, sha, created_at) 
    #   from '${cilog}/pipelines-gl-filter.log' 
    #   with (format text, NULL '');"
    # psql-c "\copy gitlab_jobs (pipeline_id, id, status, name, stage, duration, created_at, runner_id, started_at) 
    #   from '${cilog}/jobs-gl-filter.log' 
    #   with (format text, NULL '')"
  }
  cd ${home}
}

```


```bash
{
  # Создание БД недавнего CI
  {
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    
    filter='.[] | [
        .id, .iid, .status, .ref, (.sha[0:8]), (.created_at // "")
      ] | @tsv'
    pipelines-gl "${filter}" 2000
    
    filter='.[] | [
        .pipeline.id,
        .id,
        .status,
        .name,
        .stage,
        (.duration // ""),
        (.created_at // ""),
        (.runner.id // ""),
        (.started_at // "")
      ] | @tsv'
    rm -f ${cilog}/jobs-gl-filter.log
    while IFS=$'\t' read -r pipeline iid status ref sha created; do
      # echo "pipeline=${pipeline}"
      # ... используем ${pipeline}, ${iid}, ${status}, ${ref}, ${sha}, ${created}
      jobs-gl ${pipeline} "${filter}"
    done < "${cilog}/pipelines-gl-filter.log"
  }
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
#  {
#    ccache --clear --zero-stats
#    wait
#    ccache -s
#  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ${cilog}/pgpro
    git-pg 'origin/ent-master'
    install-pg
    init-pg
    start-pg
  }
  {
    psql-f ${ppg}/ci/ci-database-ddl-v1.sql
    # psql-c "\copy gitlab_pipelines (id, iid, status, ref, sha, created_at) 
    #   from '${cilog}/pipelines-gl-filter.log' 
    #   with (format text, NULL '');"
    # psql-c "\copy gitlab_jobs (pipeline_id, id, status, name, stage, duration, created_at, runner_id, started_at) 
    #   from '${cilog}/jobs-gl-filter.log' 
    #   with (format text, NULL '')"
  }
  cd ${home}
}

```




```bash
{
  # Для одного пайплайна находим все джобы соответствующие фильтру.
  {
    export pipeline=1509658
    export project="https://git.postgrespro.ru/api/v4/projects/2"
    export cilog=~/sandbox/ci-tests
  }
  {
    gl-token() {
      cat ~/.gitlab_token
    }
    gl-curl() {
      curl  --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
    }
  
    for func in gl-token gl-curl; do
      export -f "${func}"
    done
  }
  {

    filter=${cilog}/pipeline-${pipeline}-filter.log
    buffer=${cilog}/tmp/buffer.log
    header=${cilog}/tmp/header.log
    
    rm -f ${filter}
    mkdir -p ${cilog} ${cilog}/tmp
    
    page=1
    while [ "$page" -ne 0 ]; do
      echo -n "Request of page : ${page} ... "
      for attempt in {1..10}; do
        # Выполняем запрос и сохраняем заголовок и фильтр в файл
        {
          gl-curl \
            --request GET "${project}/pipelines/${pipeline}/jobs?include_retried=true&page=${page}" \
            --dump-header ${header} |
          jq -r '.[] | "\(.name): \(.status) [job : \(.id), started: \(.started_at // .created_at // "n/a")]"' |
          grep -F 'AMD64 Debian 13 (extra flags):'
        } > ${buffer}
        
        # Извлекаем номер следующей страницы (если заголовка нет, будет пусто)
        next_page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' ${header})
        # Если файл существует и его размер > 0
        if [ -s ${header} ]; then
          cat ${buffer} >> ${filter}
          page=${next_page}
          break
        fi
      done
      echo "number of attempts to request : ${attempt}"
      # Если страница пустая или 0, цикл завершится
      [ -z "$page" ] && page=0
    done
  }
}
```


```bash
{
  # Для всех найденных по фильтру джобах определяем статус окончания и идентификатор ранера.
  {
    export pipeline=1509658
    export project="https://git.postgrespro.ru/api/v4/projects/2"
    export cilog=~/sandbox/ci-tests
  }
  {
    gl-token() {
      cat ~/.gitlab_token
    }
    gl-curl() {
      curl  --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
    }
  
    for func in gl-token gl-curl; do
      export -f "${func}"
    done
  }
  {
    filter=${cilog}/pipeline-${pipeline}-filter.log
    runners=${cilog}/ci-runners.log
    
    rm -f ${runners}
    mkdir -p ${cilog} ${cilog}/tmp ${cilog}/failed
    
    while IFS= read -r line; do
      job=$(printf '%s\n' "$line" | sed -n 's/.*job *: *\([0-9]\+\).*/\1/p')
      
      resp=${cilog}/tmp/response-${job}
      trace=${cilog}/tmp/trace-${job}
      
      for attempt_status in {1..10}; do
        gl-curl --request GET "${project}/jobs/${job}" > ${resp}
        status=$(jq -r '.status' ${resp})
        status=${status:-null}
        if [ -z "${status}" ] || [ "${status}" = "null" ]; then
          sleep 2
        else
          break
        fi
      done
      
      for attempt_runner in {1..10}; do
        gl-curl --request GET "${project}/jobs/${job}/trace" > ${trace}
        runner=$(sed -n 's/.*CI_RUNNER_ID="\([0-9]*\)".*/\1/p' "${trace}" | head -n1)
        runner=${runner:-null}
        if [ -z "${runner}" ] || [ "${runner}" = "null" ]; then
          sleep 2
        else
          break
        fi
      done
      
      if [ "${status}" = "failed" ]; then
        cat ${trace} > ${cilog}/failed/trace-failed-${job}.log
        cat ${resp} > ${cilog}/failed/resp-failed-${job}.log
      fi
      
      {
        # echo '# ================================================================'
        echo "job : ${job}, status (${attempt_status}) : ${status}, runner id (${attempt_runner}) : ${runner}"
      } | tee -a ${runners}
      
    done <  ${filter}
  }
}
```
```bash
cat /tmp/trace-13538820 | grep 'CI_RUNNER'
```
```bash
{
  # Посмотреть лог CI
  export cilog=~/sandbox/ci-tests
  export job=13609861
  sed -E 's/\[([0-9;]+m)/\x1b[\1/g' ${cilog}/trace-failed-${job} # | less -R 
}
```



```bash
{
  {
    export job=13626450
    export pipeline=1509658
    export project="https://git.postgrespro.ru/api/v4/projects/2"
  }
  {
    gl-token() {
      cat ~/.gitlab_token
    }
    gl-curl() {
      curl  --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
    }
  
    for func in gl-token gl-curl; do
      export -f "${func}"
    done
  }
  {
    while true; do
      test -f ~/stop && break
      status=$(gl-curl --request GET "${project}/jobs/${job}" | jq -r '.status')
      echo "[$(date +'%Y-%m-%d %H:%M:%S')] job : ${job}, status : ${status}"
      case "$status" in
        running|pending|created)
          sleep 5
          ;;
        success|failed|canceled|skipped)
          {
            echo "=== [$(date +'%Y-%m-%d %H:%M:%S')] ====================================================="
            gl-curl --request GET "${project}/pipelines/${pipeline}/jobs?include_retried=true" \
              | jq -r '.[] | "\(.name): \(.status) [job : \(.id), started: \(.started_at // .created_at // "n/a")]"' \
              | grep -F 'AMD64 Debian 13 (extra flags):'
            echo
          } >> ~/pipeline.log
  
          response=$(gl-curl --request POST "${project}/jobs/${job}/retry")
          retry_job=$(echo "${response}" | jq -r '.id // empty')

          if [ -z "${retry_job}" ] || [ "${retry_job}" = "null" ]; then
            echo "retry failed !!!"
            echo "${response}" >> response.log
            sleep 5
            continue
          fi
          
          job=${retry_job}
          sleep 5
          ;;
        *)
          echo "unexpected status: ${status}" >&2
          sleep 5
          ;;
      esac
    done
    rm -f ~/stop
  }
}
```


```bash
# список уникальных стадий в пайплайне.
gl-curl .../pipelines/${pipeline}/jobs | jq -r '.[].stage' | sort -u
```


## prepared_xacts
Была задача - https://jira.postgrespro.ru/browse/PGPRO-16485

https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13415490
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13415490/viewer
+++ regress check in src/test/regress +++
origin/21128-ent-15.20
5a5bc65d04719fdb4c0d0f0f300362da8daef1aa
```text
diff -U3 /gr-builds/y-4MUacxX/3/pgpro-dev/postgrespro/src/test/regress/expected/prepared_xacts.out /gr-builds/y-4MUacxX/3/pgpro-dev/postgrespro/build/src/test/regress/results/prepared_xacts.out
--- /gr-builds/y-4MUacxX/3/pgpro-dev/postgrespro/src/test/regress/expected/prepared_xacts.out	2026-11-02 11:03:24.898582197 +0300
+++ /gr-builds/y-4MUacxX/3/pgpro-dev/postgrespro/build/src/test/regress/results/prepared_xacts.out	2026-11-02 11:07:22.519477788 +0300
@@ -129,17 +129,12 @@
 
 BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 SELECT * FROM pxtest1;
- foobar 
---------
- aaa
- ddd
-(2 rows)
-
--- This should fail, because the two transactions have a write-skew anomaly
-INSERT INTO pxtest1 VALUES ('fff');
 ERROR:  could not serialize access due to read/write dependencies among transactions
-DETAIL:  Reason code: Canceled on identification as a pivot, during write.
+DETAIL:  Reason code: Canceled on conflict out to old pivot.
 HINT:  The transaction might succeed if retried.
+-- This should fail, because the two transactions have a write-skew anomaly
+INSERT INTO pxtest1 VALUES ('fff');
+ERROR:  current transaction is aborted, commands ignored until end of transaction block
 PREPARE TRANSACTION 'foo5';
 SELECT gid FROM pg_prepared_xacts;
  gid  
```
```text
Этот diff показывает, что регрессионный тест `prepared_xacts` упал из-за **изменения поведения при обнаружении конфликта сериализации** 
в вашей сборке PostgreSQL (вероятно, в форке Postgres Pro).

Вместо ожидаемой ошибки сериализации при выполнении `INSERT` (которая должна была произойти *после* успешного `SELECT`), 
транзакция получила ошибку **раньше** — при выполнении `SELECT`.

Давайте разберём diff по шагам:

**1. Ожидаемое поведение (левая часть, `expected`)**

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM pxtest1;
-- Успешно возвращает 2 строки: 'aaa', 'ddd'
INSERT INTO pxtest1 VALUES ('fff');
-- ОШИБКА: could not serialize access ...
-- DETAIL: Reason code: Canceled on identification as a pivot, during write.

Логика теста: транзакция читает данные, а затем при попытке записи обнаруживается аномалия write-skew, и `INSERT` отменяется.

**2. Фактическое поведение (правая часть, `results`)**

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM pxtest1;
-- СРАЗУ ОШИБКА: could not serialize access ...
-- DETAIL: Reason code: Canceled on conflict out to old pivot.
-- (результат SELECT не выводится, транзакция прерывается)
INSERT INTO pxtest1 VALUES ('fff');
-- ОШИБКА: current transaction is aborted, commands ignored...

Здесь транзакция **аварийно завершается уже на этапе чтения** (`SELECT`). 
Ошибка `Canceled on conflict out to old pivot` означает, что механизм SSI (Serializable Snapshot Isolation) 
обнаружил конфликт с какой-то *старой* транзакцией, которая уже была зафиксирована (committed) 
и чья информация была «суммирована» (summarized) для экономии памяти .

Почему это могло произойти

Такое изменение (`Canceled on conflict out to old pivot`) обычно связано с одной из следующих причин:

1.  **Оптимизация/изменение в SSI вашего форка**: В Postgres Pro могли изменить логику работы с «суммированными» транзакциями (summarized transactions). 
Механизм SSI консервативен и иногда может выдавать «ложные срабатывания» (false positives), 
особенно когда старые транзакции суммируются и теряется детальная информация о том, с чем именно был конфликт .
2.  **Разница в таймингах или состоянии сервера**: Тест `prepared_xacts` очень чувствителен к состоянию SSI. 
Если на сервере в момент прогона остались какие-то «фоновые» подготовленные транзакции 
или долгоживущие сессии (даже в других базах), это могло повлиять на обнаружение конфликта .
3.  **Изменение кода в вашей ветке**: Если вы или ваши коллеги недавно меняли код, связанный с SSI (например, в `predicate.c`), 
это могло привести к тому, что конфликт теперь обнаруживается на этапе чтения, а не записи.

Что делать
Стоит проверить, не осталось ли на тестовом кластере «зависших» подготовленных транзакций (`SELECT * FROM pg_prepared_xacts;`) 
или долгих сессий в других базах. Также можно попробовать увеличить `max_pred_locks_per_transaction`, 
чтобы уменьшить вероятность summarization и ложных срабатываний .
```

Повторяемый тест в CI: https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13508975


page = 110
pipeline : 1509799, iid : 348706, status : skipped, ref:
pipeline : 1509798, iid : 348705, status : skipped, ref:
pipeline : 1509776, iid : 348704, status : skipped, ref:
pipeline : 1509775, iid : 348703, status : skipped, ref:
pipeline : 1509768, iid : 348696, status : manual, ref: 
pipeline : 1509750, iid : 348689, status : manual, ref: 
pipeline : 1509734, iid : 348682, status : failed, ref: 
pipeline : 1509713, iid : 348663, status : manual, ref: 
pipeline : 1509712, iid : 348662, status : canceled, ref
pipeline : 1509711, iid : 348661, status : canceled, ref
pipeline : 1509710, iid : 348660, status : manual, ref: 
pipeline : 1509690, iid : 348653, status : manual, ref: 
pipeline : 1509683, iid : 348646, status : manual, ref: 
pipeline : 1509675, iid : 348639, status : manual, ref: 
pipeline : 1509668, iid : 348632, status : manual, ref: 
pipeline : 1509660, iid : 348625, status : manual, ref: 
pipeline : 1509653, iid : 348618, status : running, ref:
pipeline : 1509646, iid : 348611, status : manual, ref: 
pipeline : 1509639, iid : 348604, status : manual, ref: 
pipeline : 1509629, iid : 348597, status : manual, ref:
page = 111
pipeline : 1509622, iid : 348590, status : manual, ref: 
pipeline : 1509615, iid : 348583, status : manual, ref: 
pipeline : 1509608, iid : 348576, status : manual, ref: 
pipeline : 1509601, iid : 348569, status : manual, ref: 
pipeline : 1509519, iid : 348562, status : manual, ref: 
pipeline : 1509492, iid : 348554, status : manual, ref: 
pipeline : 1509485, iid : 348548, status : manual, ref: 
pipeline : 1509478, iid : 348541, status : manual, ref: 
pipeline : 1509471, iid : 348534, status : manual, ref: 
pipeline : 1509459, iid : 348527, status : canceled, ref
pipeline : 1509458, iid : 348526, status : manual, ref: 
pipeline : 1509456, iid : 348525, status : canceled, ref
pipeline : 1509455, iid : 348524, status : canceled, ref
pipeline : 1509454, iid : 348523, status : canceled, ref
pipeline : 1509453, iid : 348522, status : canceled, ref
pipeline : 1509452, iid : 348521, status : canceled, ref
pipeline : 1509451, iid : 348520, status : canceled, ref
pipeline : 1509441, iid : 348513, status : canceled, ref
pipeline : 1509423, iid : 348506, status : canceled, ref
pipeline : 1509416, iid : 348499, status : canceled, ref
page = 112
pipeline : 1509408, iid : 348492, status : manual, ref: 
pipeline : 1509375, iid : 348485, status : manual, ref: 
pipeline : 1509363, iid : 348478, status : manual, ref: 
