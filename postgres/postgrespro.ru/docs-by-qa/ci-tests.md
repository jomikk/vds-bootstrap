
## Link

[Как устроена CI, где хранится и как запускается](https://git.postgrespro.ru/pgpro-dev/ci/gitlab-profile)
[GitLab CI в Postgres Pro](https://git.postgrespro.ru/pgpro-dev/ci)

Послушав (Октябрь 2023)
[CI/CD в Postgres Pro — ч. 1. Jira и GitLab CI](https://nextcloud.postgrespro.ru/f/1391885)
[CI/CD в Postgres Pro — ч. 2. Buildfarm и жизнь после Done](https://nextcloud.postgrespro.ru/f/1392075)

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
  {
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
    export ct=~/sandbox/ci-tests/
  }
  {
    page=1
    while [ "$page" -ne 0 ]; do
      echo "Page request : ${page} ..."
      # Выполняем запрос и сохраняем заголовки в файл
      {
        gl-curl --request GET "${project}/pipelines/${pipeline}/jobs?include_retried=true&page=${page}" -D headers.txt \
          | jq -r '.[] | "\(.name): \(.status) [job : \(.id), started: \(.started_at // .created_at // "n/a")]"' \
          | grep -F 'AMD64 Debian 13 (extra flags):'
      } >> ~/sandbox/ci-tests/pipeline-filter.log
      
      # Извлекаем номер следующей страницы (если заголовка нет, будет пусто)
      page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' headers.txt)
      # Если страница пустая или 0, цикл завершится
      [ -z "$page" ] && page=0
    done
  }
}
```



```bash
{
  export project="https://git.postgrespro.ru/api/v4/projects/2"
  jobs=(
   '13553824'
   '13553808'
   '13553550'
   '13553487'
   '13553237'
   '13553193'
   '13552926'
   '13552714'
   '13552478'
   '13552153'
   '13551767'
   '13551566'
   '13551469'
   '13551028'
   '13550920'
   '13550649'
   '13550582'
   '13550545'
   '13550030'
   '13549915'
   '13549583'
   '13549553'
   '13549331'
   '13549308'
   '13549168'
   '13548949'
   '13548851'
   '13548642'
   '13548567'
   '13548349'
   '13548313'
   '13548113'
   '13548007'
   '13547996'
   '13547674'
   '13547642'
   '13547424'
   '13547358'
   '13547158'
   '13547087'
   '13547068'
   '13546767'
   '13546737'
   '13546502'
   '13546481'
   '13546462'
   '13546252'
   '13546223'
   '13546014'
   '13545986'
   '13545750'
   '13545728'
   '13545697'
   '13545479'
   '13545448'
   '13545175'
   '13545154'
   '13544939'
   '13544866'
   '13544845'
   '13544620'
   '13544586'
   '13544335'
   '13544197'
   '13543961'
   '13543789'
   '13543365'
   '13543234'
   '13542824'
   '13542630'
   '13542222'
   '13542156'
   '13540877'
   '13540850'
   '13540105'
   '13539759'
   '13539715'
   '13539473'
   '13539131'
   '13538820'
   '13538549' 
   '13538144' 
   '13538074' 
   '13537856' 
   '13537426' 
   '13537412' 
   '13536983' 
   '13536795' 
   '13536594' 
   '13536564' 
   '13536334' 
   '13536284' 
   '13536225' 
   '13516224' 
   '13515166' 
   '13514275' 
   '13510716' 
   '13508975' 
   '13508594' 
   '13505630' 
   '13415490' 
  );
  for job in "${jobs[@]}"; do
    resp="/tmp/response-${job}"
    trace="/tmp/trace-${job}"

    for i_status in {1..5}; do
      gl-curl --request GET "${project}/jobs/${job}" > ${resp}
      sleep 5
      status=$(jq -r '.status' ${resp})
      status=${status:-null}
      if [ -z "${status}" ] || [ "${status}" = "null" ]; then
        sleep 5
      else
        break
      fi
    done
    
    for i_runner in {1..5}; do
      gl-curl --request GET "${project}/jobs/${job}/trace" > ${trace}
      sleep 5
      runner=$(sed -n 's/.*CI_RUNNER_ID="\([0-9]*\)".*/\1/p' "${trace}" | head -n1)
      runner=${runner:-null}
      if [ -z "${runner}" ] || [ "${runner}" = "null" ]; then
        sleep 5
      else
        break
      fi
    done
          
    echo '# ===================================================================================='
    echo "job : ${job}, status (${i_status}) : ${status}, runner id (${i_runner}) : ${runner}"
  done
}
```
```bash
cat /tmp/trace-13538820 | grep 'CI_RUNNER'
```


```bash
{
  {
    export job=13516224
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



