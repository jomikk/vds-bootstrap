
## Link

[Как устроена CI, где хранится и как запускается](https://git.postgrespro.ru/pgpro-dev/ci/gitlab-profile)
[GitLab CI в Postgres Pro](https://git.postgrespro.ru/pgpro-dev/ci)

[Внутренние и внешние семинары](https://confluence.postgrespro.ru/spaces/LIFE/pages/2654408)

[GitLab runners: ldap группы](https://confluence.postgrespro.ru/spaces/INF4DEV/pages/374315022)
[GitLab - новые веянья про хуки на python](https://confluence.postgrespro.ru/spaces/INF4DEV/pages/366641460)

- spaces/DVP
[Переход на OpenNebula](https://confluence.postgrespro.ru/spaces/DVP/pages/333220166)
[Разграничение инфраструктуры между боевой и разработкой](https://confluence.postgrespro.ru/spaces/DVP/pages/286152041)

- spaces/INF4DEV
[️OpenNebula](https://confluence.postgrespro.ru/spaces/INF4DEV/pages/366662280)
[OpenNebula: Hotplug CPU и памяти](https://confluence.postgrespro.ru/spaces/INF4DEV/pages/402328361)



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


## Tag, label, hashtag

Для задач по падениям в CI, где на старте непонятно, на чьей стороне проблема 
(инфраструктура/раннер DevOps или код/тесты разработчиков), 
лучше всего подходят лаконичные теги с семантикой разбора причины (triage) или неопределённого владельца:

Варианты (короткие и общепринятые в CI/CD)

• #Triage / triage - золотой стандарт в разработке и QA. 
  Означает первичный разбор инцидента для определения первопричины и назначения 
  ответственной команды "Dev vs Ops" - сокращение от Development vs Operations (Разработка против Эксплуатации).
• #Investigate / investigate - требует расследования (когда нужно залезть в логи джобы/раннера и выяснить корень проблемы).
• #Unclassified / unclassified - неклассифицированная ошибка» (отлично подходит для автоматической разметки сбоев в CI до ручной сортировки).
• #DevOrOps / dev-or-ops - максимально прямолинейный и самодокументируемый тег для внутренней команды, сразу снимающий вопросы у всех участников тикета.


## Подпись для ИИ

https://confluence.postgrespro.ru/spaces/ML/pages/380678945/Markov

---
_Комментарий подготовлен Markov (AI-ассистент Postgres Professional) по запросу @i.mikhaylovskiy_


## Задачи, сходные с PGPRO-16485

Регулярные ошибки регрессионных тестов в CI

Backlog: 
PGPRO-21995 Тест src/test/xid-64/t/010_convert_page.pl упал в CI
PGPRO-21998 Тест src/test/recovery/t/018_page_repair_failure.pl упал в CI
PGPRO-22017 Упал test/regress/psql
PGPRO-22020 Тест src/test/modules/test_autovacuum/t/001_parallel_autovacuum.pl упал в CI
...
см. https://jira.postgrespro.ru/browse/PGPRO-16485?focusedCommentId=553182
получен ${ppg}/issue/bash/16485-issue-with-rerun-passed-v1.sh и переработан markov


## Работа с GitLab API

#### Персональный токен доступа.

Для использования GitLab API, необходим персональный ключ доступа 
[Personal access tokens](https://docs.gitlab.com/user/profile/personal_access_tokens/),
который можно создать на персональной странице пользователя GitLab в разделе - настройки пользователя:

[<Avatar>] -> [Edit profile] -> [Access] -> [Personal access tokens]

Достаточно ключа - Legacy token. После создания ключа, помещаем буквенно-цифровой токен в файл, 
копия которого доступна на странице GitLab, только один раз при создании.

Исходя из требований ИБ, токен доступа необходимо сохранить в скрытом файле директори пользователя 
с правами доступа `600` (только владелец может читать и писать файл токена):

```bash
test -f ~/.gitlab_token || install -m 600 /dev/null ~/.gitlab_token
```

На заметку:
> Следует помнить, что применение ключевого слова `export` приводит к тому, что токен доступа 
> будет виден в `ps e`, `/proc/*/environ` и наследоваться всеми потомками. 
> Возможно использовать `export TOKEN=$(cat ~/.gitlab_token)`, если доступность токена нужна, 
> именно как экспортируемая переменная для дочерних процессов и осознанны риски видимости токена.

Варианты чтения (применения) токена 

1. Читать по требованию через функцию или алиас, используя чтение файла с токеном доступа в момент вызова,
для постоянной доступности поместить в `~/.bashrc`, например:

```bash
# Function
# ---------------------------------------------------------------------------------------------------------------------
token-gl() {
  cat ~/.gitlab_token
}

curl-gl() {
  curl --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
}
```

2. Использовать переменную, которая доступна только в текущей shell, 
функциях и скриптах явно загруженных через `source`:

```bash
if [ -r ~/.gitlab_token ]; then
    IFS= read -r GITLAB_TOKEN < ~/.gitlab_token
fi
```

Следует помнить, что `.bashrc` читается для интерактивных не-login shell. 
Если скрипты запускаются через `bash script.sh` или cron - `.bashrc` не подхватывается 
и токен необходимо читать в самом скрипте. 


## Примеры использования GitLab API, функциональный подход

Документация [REST API resources](https://docs.gitlab.com/api/api_resources/)

Файл ресурс функций и переменных окружения - `${ppg}/bash/func-gl.sh`

```bash
{
  {
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    filter-gl
    
    # Версия GitLab.
    # ------------------------------------------------------------------------------------------------------------------
    api-gl 'version'
    
    # Данные о пользователе PRIVATE-TOKEN (персонального ключа доступа) запроса
    # ------------------------------------------------------------------------------------------------------------------
    api-gl 'user'
    
    # Подробная информация о персональном ключе доступа запроса
    # ------------------------------------------------------------------------------------------------------------------
    # api-gl 'personal_access_tokens/self'
    
    # Подробные данные о runners проекта, необходимы права уровеня Auditor или Maintainer
    # Note: В редакции GitLab Community Edition (CE) нет роли Auditor, 
    #       это функция исключительно платной версии GitLab Enterprise Edition (EE).
    # ------------------------------------------------------------------------------------------------------------------
    # api-gl 'projects/2/runners'
    # api-gl 'application/statistics'
    # Эндпоинт GitLab REST API GET /runners/471/jobs возвращает JSON-массив с объектами задач (jobs), которые выполняются или уже были выполнены указанным раннером (с ID 471).
    # api-page-gl '/runners/471/jobs'
    # api-gl 'labels'
    
    # Branches API, Commits API
    # ------------------------------------------------------------------------------------------------------------------
    # api-pages-gl 'repository/branches' --pages 5 --out ${cilog}/output.log
    # api-pages-gl 'repository/commits' --pages 5 --out ${cilog}/output.log
    # api-pages-gl 'labels' --pages 5 --out ${cilog}/output.log
    api-pages-gl 'pipeline_schedules' --pages 5 --out ${cilog}/output.log # ? Скудненькое расписание
    
    # Данные о pipelines начиная с последних, в списке будут только родительские pipeline.
    # ------------------------------------------------------------------------------------------------------------------
    # api-pages-gl 'pipelines/?order_by=id&sort=desc' --filter "${jq_pipelines}" --pages 5 --out ${cilog}/out-pipelines.log
    
    # Данные о pipelines начиная с последних, в списке будут дочерние pipeline (GitLab 17.0 и выше).
    # ------------------------------------------------------------------------------------------------------------------
    # api-pages-gl 'pipelines/?source=parent_pipeline&order_by=id&sort=desc' --filter "${jq_pipelines}" --pages 5 --out ${cilog}/out-pipelines-childes.log  
    
    # Данные о jobs на pipeline с идентификатором 1509658
    # ------------------------------------------------------------------------------------------------------------------
    # api-pages-gl 'pipelines/1509658/jobs?include_retried=true' --filter "${jq_jobs}" --pages 2 --out ${cilog}/out-jobs.log
    
    # Данные о job на pipeline с идентификатором 1509658
    # ------------------------------------------------------------------------------------------------------------------
    # api-gl 'projects/2/jobs/13415490'
    api-gl 'projects/2/jobs/14166054'
  
    # Собирает связи parent_id -> child_id для переданного списка ID пайплайнов.
    # {
    #   pipelines=${cilog}/out-pipelines.log
    #   bridges=${cilog}/out-bridges.log
    #   : > "${bridges}"
    #   
    #   api-pages-gl 'pipelines/?order_by=id&sort=desc' --filter "${jq_tvs_pipelines}" --pages 5 --out ${pipelines}
    #   
    #   jq_bridges='.[] | select(.downstream_pipeline != null) | "\(.pipeline.id),\(.downstream_pipeline.id),\(.name),\(.downstream_pipeline.status)"'
    # 
    #   while IFS=$'\t' read -r pipeline _; do
    #     [[ -z "${pipeline}" ]] && continue
    #     api-pages-gl "pipelines/${pipeline}/bridges" --filter "${jq_bridges}" --append --out "${bridges}"
    #   done < "${cilog}/out-pipelines.log"
    # }
    # 
    # api-pages-gl "pipelines/1551258/bridges" --filter "${jq_bridges}" --out ${cilog}/out-bridges-1551258.log
    # # ${cilog}/out-bridges-1551258.log -> {пусто}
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
    for pipeline in {1540000..1300000}; do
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
    psql-c "\copy gitlab_jobs (pipeline_id, id, status, name, stage, duration, created_at, runner_id, started_at) 
      from '${cilog}/jobs-gl-filter.log' 
      with (format text, NULL '')"
  }
  cd ${home}
}
```

```bash
{
  # Запуск Postgrs с данными CI
  {
    source ${ppg}/bash/func-pg.sh
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    env-pg ${cilog}/pgpro
    start-pg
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
    # Замеччание !!!
    # Использование "${project}/pipelines/?order_by=id&sort=desc&per_page=${per_page}&page=${page}"
    # для последовательного постраничного запроса информации о пайплайнах,
    # наталкивается на досадное осложнение - некоторые пайплайны не попадают в выборку, хотя видимых причин 
    # для непопадания нет. Пример, известно что пайплайн 1509658 существует, запускается и работате, но 
    # в выборку никак не хочет попадать:
    # pipeline : 1509711, iid : 348661, status : canceled, ref
    # pipeline : 1509710, iid : 348660, status : manual, ref: 
    # pipeline : 1509690, iid : 348653, status : manual, ref: 
    # pipeline : 1509683, iid : 348646, status : manual, ref: 
    # pipeline : 1509675, iid : 348639, status : manual, ref: 
    # pipeline : 1509668, iid : 348632, status : manual, ref: 
    # pipeline : 1509660, iid : 348625, status : manual, ref: 
    # pipeline : 1509653, iid : 348618, status : running, ref:
    # pipeline : 1509646, iid : 348611, status : manual, ref: 
    # pipeline : 1509639, iid : 348604, status : manual, ref: 
    # Далее см ## Link-beca3eea-3e17-4ca5-8064-445d18be9e82
    
    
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
  # Для всех найденных по фильтру джоб определяем: статус окончания и идентификатор ранера.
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
{
  {
    export job=13415465
    export pipeline=1509654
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


## Результат исследования, проблемы падающих тестов на CI с успешным повторным прохождением.





## prepared_xacts

Была задача - https://jira.postgrespro.ru/browse/PGPRO-16485

На pipeline_id = 1509658 в project_id = 2 производился перезапуск одной и той же джобы независимо от ее финального статуса,
что соответствовало - многократному повторению (на разных исполнителях - ранерах) на одном коммите,
в задании под именем (name) 'AMD64 Debian 13 (extra flags)' этапа (stage) 'Check-world'.

Дительность эксперимента: 

| begin | end |
| :--- | :--- |
| 2026-11-02 08:03:15.695000 +00:00 | 2026-11-14 16:09:24.371000 +00:00 |

Результат: 

| name | stage | status | count |
| :--- | :--- | :--- | :--- |
| AMD64 Debian 13 \(extra flags\) | Check-world | failed | 4 |
| AMD64 Debian 13 \(extra flags\) | Check-world | success | 377 |

Список джоб, работа которых закончилась с ошибкой из-за падения теста (по идентификатору джобы, через апи доступен трейс)

| pipeline\_id | runner\_id | job\_id |
| :--- | :--- | :--- |
| 1509658 | 471 | 13681378 |
| 1509658 | 471 | 13415490 |
| 1509658 | 1546 | 13609861 |
| 1509658 | 1549 | 13611116 |


```bash
{
  {
    source ${ppg}/bash/func-gl.sh
  }
  {
    env-gl
    
    for job in 13681378 13415490 13609861 13611116; do
      api-gl "projects/2/jobs/${job}/trace" --no-jq --out "${cilog}/trace-job-${job}.log"
    done
  }
  {
    # Варианты просмотра лога CI
    export job=13681378
    
    # konsole -e bash -c "sed -E 's/\[([0-9;]+m)/\x1b[\1/g' ${cilog}/trace-job-${job}.log; exec bash" &
    # konsole --hold -e bash -c "sed -E 's/\[([0-9;]+m)/\x1b[\1/g' '${cilog}/trace-job-${job}.log'" &
    # Если добавить +G в less -R +G, лог сразу откроется в самом конце
    # konsole -e bash -c "sed -E 's/\[([0-9;]+m)/\x1b[\1/g' '${cilog}/trace-job-${job}.log' | less -R" &

    view-job-log "${cilog}/trace-job-${job}.log"
  }
}

```


```bash
# sudo dnf install python3-markdown -y
# python3 -c "import markdown, sys; print(markdown.markdown(open(sys.argv[1]).read(), extensions=['tables', 'fenced_code']))" 16485-trace-jobs-failures-v1.md > /tmp/doc.html && xdg-open /tmp/doc.html
{
  source ${ppg}/bash/func-gl.sh
  env-gl
  
  md-html /tmp/doc.html /home/jomikk/sandbox/slonik/16485/16485-jira-povtorny-progon-list-v1.md
}
```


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



```bash
# ======================================================================================================================
# === Link =============================================================================================================
# ======================================================================================================================
```
## Link-beca3eea-3e17-4ca5-8064-445d18be9e82

Пайплайн 1509658 может не попадать в общую выгрузку по двум основным причинам: либо это дочерний пайплайн (child pipeline), 
который скрыт из общего списка по умолчанию, либо произошло смещение страниц (offset drift) при создании новых запусков во время выгрузки.

1. Это дочерний пайплайн (Child Pipeline)

По умолчанию эндпоинт списка пайплайнов возвращает только корневые запуски и исключает дочерние, если не указан специальный фильтр. При этом прямой запрос к джобам по его ID (GET /projects/:id/pipelines/1509658/jobs) отрабатывает штатно. [1] (https://gitlab.com/gitlab-org/gitlab/-/blob/ea8e9be05beabd007ad6dcb12d299000e018bd52/doc/api/pipelines.md), [2] (https://forum.gitlab.com/t/project-pipelines-api-not-showing-child-pipelines/60993), [3] (https://gitlab.com/gitlab-org/gitlab/-/merge_requests/36494)
• Проверка. Выполните прямой запрос GET ${project}/pipelines/1509658 и посмотрите на поле "source" в ответе. Если там указано "parent_pipeline", то это дочерний пайплайн.
• Решение. В версиях GitLab 17.0 и выше добавьте в запрос параметр source=parent_pipeline для получения таких запусков. В более старых версиях получить их ID можно только через эндпоинт GET /projects/:id/pipelines/:parent_id/bridges родительского пайплайна. [1] (https://gitlab.com/gitlab-org/gitlab/-/issues/456868), [2] (https://gitlab.com/gitlab-org/gitlab/-/blob/ea8e9be05beabd007ad6dcb12d299000e018bd52/doc/api/pipelines.md), [3] (https://forum.gitlab.com/t/project-pipelines-api-not-showing-child-pipelines/60993)

2. Смещение страниц при активном CI/CD (Offset Pagination)

Вы используете стандартную пагинацию с параметром page и сортировкой по убыванию (order_by=id&sort=desc). Если в процессе вашего перебора страниц в проекте запустился хотя бы один новый пайплайн, весь список в базе данных сдвигается вниз.
• Механика пропуска. Запись, которая стояла последней на странице N, при запросе страницы N+1 сдвигается на первую позицию следующей страницы, а другая запись на стыке страниц может быть пропущена или продублирована. [1] (https://gitlab.com/gitlab-org/gitlab/-/issues/22355)
• Решение. Для гарантированной выгрузки без пропусков используйте Keyset-пагинацию (параметр pagination=keyset) или сортировку по возрастанию (sort=asc), при которой новые записи добавляются в конец списка и не сдвигают уже прочитанные страницы. [1] (https://docs.gitlab.com/api/rest/), [2] (https://gitlab.com/gitlab-org/gitlab/-/issues/22355)

3. Ограничение на 10 000 записей

Если пайплайн 1509658 является старым и находится далеко в истории проекта, вы могли упереться в системный лимит GitLab.
• Особенности лимита. Для списков свыше 10 000 записей стандартная offset-пагинация перестает корректно отдавать заголовки X-Total и X-Total-Pages, а при глубоком переборе может обрывать выдачу. [1] (https://docs.gitlab.com/api/rest/)
• Решение. Используйте параметр pagination=keyset (подробнее в документации GitLab REST API) или фильтруйте выгрузку по временным интервалам с помощью параметров updated_after и updated_before.
Чтобы точно определить причину и подобрать правильный запрос, подскажите:
• Какое значение указано в поле source при прямом запросе GET ${project}/pipelines/1509658
• Какую версию GitLab вы используете
На основе этих данных я помогу составить рабочий скрипт для полной выгрузки без пропусков.

В вашем логе видно, что iid идут ровно с шагом в 1 (348632, 348625, 348618...), а глобальные id скачут на 7-8 единиц, что подтверждает создание дочерних пайплайнов (внутренний счетчик iid для них не увеличивается). Получить их можно двумя способами в зависимости от версии вашего GitLab.

Способ 1. Прямая фильтрация по source (GitLab 17.0 и выше)

В свежих версиях GitLab добавили возможность запрашивать дочерние пайплайны напрямую через тот же эндпоинт, если явно указать их источник.
• Запрос. Добавьте в URL параметр source=parent_pipeline (например, GET ${project}/pipelines?source=parent_pipeline&per_page=100).
• Результат. Эндпоинт вернет список исключительно дочерних пайплайнов проекта, минуя родительские. Чтобы собрать полную базу, вам нужно сделать два отдельных прохода: без фильтра (для родительских) и с фильтром source=parent_pipeline (для дочерних).

Способ 2. Через Bridge-джобы родителя (для всех версий GitLab)

Если у вас версия GitLab ниже 17.0 или вы хотите сохранить строгую иерархию «родитель — ребенок», дочерние пайплайны извлекаются через триггер-задачи (bridges) каждого родительского пайплайна.
• Запрос. Для каждого найденного родительского ID (например, 1509653) выполните запрос GET ${project}/pipelines/1509653/bridges.
• Извлечение ID. В ответе вернется массив объектов-триггеров. Внутри каждого объекта будет вложенное поле downstream_pipeline, которое содержит id, iid и status нужного вам дочернего пайплайна (в вашем случае там окажется 1509658 для родителя 1509653).

Как сделать выгрузку в bash без пропусков

Чтобы объединить оба списка или пройтись по bridge-джобам, можно использовать утилиту jq прямо в цикле выгрузки.
• Для GitLab 17.0+. Просто продублируйте ваш текущий цикл, добавив &source=parent_pipeline в строку запроса.
• Для старых версий. Внутри цикла перебора родительских пайплайнов добавьте подзапрос к /bridges и парсите ID через jq -r '.[].downstream_pipeline.id // empty'.
Какую версию GitLab вы используете (можно посмотреть через GET /api/v4/version) и на каком языке написан ваш скрипт выгрузки? Я напишу готовый кусок кода с учетом пагинации.

У вас установлена версия GitLab 19.5.1, поэтому вы можете использовать самый быстрый способ — прямую фильтрацию дочерних пайплайнов через параметр source=parent_pipeline без необходимости опрашивать каждый родительский пайплайн отдельно.

Что нужно изменить в запросе

Для получения всех дочерних пайплайнов (включая 1509658) добавьте фильтр источника в ваш текущий URL:
• Новый URL: GET "${project}/pipelines?source=parent_pipeline&order_by=id&sort=desc&per_page=${per_page}&page=${page}"

Рекомендуемый алгоритм полной выгрузки

Поскольку эндпоинт /pipelines без параметров возвращает только обычные (родительские) запуски, а с параметром source=parent_pipeline — только дочерние, для сбора 100% данных используйте два прохода.
• Первый проход (родительские). Выполняйте ваш исходный запрос ${project}/pipelines?order_by=id&sort=desc... как и раньше.
• Второй проход (дочерние). Запустите тот же цикл пагинации, но добавьте в URL параметр &source=parent_pipeline. В этой выборке гарантированно окажется пайплайн 1509658 и остальные пропущенные ID (между 1509653 и 1509660).
• Защита от пропусков при активном CI. Если во время выгрузки в проекте продолжают запускаться новые пайплайны, добавьте в оба запроса параметр updated_before с текущим временем старта скрипта в формате ISO 8601 (например, &updated_before=2026-11-15T18:57:00Z). Это зафиксирует верхнюю границу списка и предотвратит сдвиг страниц.
Нужна ли вам связь между родительским и дочерним пайплайном (знать, какой именно родитель запустил 1509658), или достаточно просто получить общий плоский список всех ID и джоб?

------
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13598499/viewer
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13598458/viewer
------

два лога из двух пайплайнов и джоб, где заявлен одинаковый ранер исполнения
Running with gitlab-runner 18.9.0 (07e534ba)
on Debian amd64 shell runner, devci-debian-amd64-runner-6 y-4MUacxX, system ID: s_c28847c68f4d
feature flags: FF_ENABLE_JOB_CLEANUP:true
Preparing the "shell" executor
Using Shell (bash) executor...

Running with gitlab-runner 18.9.0 (07e534ba)
on Debian amd64 shell runner, devci-debian-amd64-runner-6 y-4MUacxX, system ID: s_c28847c68f4d
feature flags: FF_ENABLE_JOB_CLEANUP:true
Preparing the "shell" executor
Using Shell (bash) executor...

Да, в данном случае обе джобы гарантированно выполнились на одной и той же виртуальной (или физической) машине.
На это однозначно указывают четыре совпадения в ваших логах:
• system ID: s_c28847c68f4d. Это уникальный идентификатор конкретного экземпляра установленного агента, который локально генерируется при первом запуске на машине и сохраняется в файле .runner_system_id. Даже если один и тот же токен y-4MUacxX раскатали на несколько серверов, у каждого сервера свой system ID.
• Using Shell (bash) executor.... Исполнитель типа shell не создает изолированных контейнеров и не поднимает облачные ВМ. Код из .gitlab-ci.yml выполняется напрямую в командной оболочке bash самой операционной системы, где запущен процесс gitlab-runner.
• Имя раннера devci-debian-amd64-runner-6. Имя в описании прямо указывает на выделенный узел сборки (runner-6 на базе Debian amd64).
• Одинаковый токен y-4MUacxX. Обе джобы были забраны одной и той же конфигурацией раннера в GitLab.

Что это значит на практике для ваших джоб

• Общая файловая система. Джобы делят между собой локальный диск, директорию кэша и рабочие папки сборок (обычно /home/gitlab-runner/builds/y-4MUacxX/...).
• Общее системное окружение. Установленные в системе пакеты, системные переменные, локальные базы данных или запущенные фоновые процессы на этой ВМ являются общими для обеих задач.
• Влияние друг на друга. Если первая джоба оставила после себя временные файлы вне рабочей директории, заняла порт или забила оперативную память/диск, это напрямую повлияет на выполнение второй джобы на этом же сервере.
Нужна ли вам помощь в анализе конфликтов ресурсов или очистки окружения на этом shell-раннере, если джобы падают из-за совместного использования машины?

--------

очень часто на одном ранере замечаю когда на ВМ стартует две и более джобы, наблюдается сбой прохождения тестов
джоба, пайплан, статус, имя, стейдж, дюратион,ид ранера, время старта джобы
13204614,1486853,failed,"AMD64 Debian 13 (o2, no asserts)",Check-world,1125.36095,471, 2026-10-23 12:01:47.850000 +00:00

13204525,1486842,success,AMD64 Debian 13,Check-world,795.083611,471, 2026-10-23 11:58:13.161000 +00:00

Да, одновременный запуск двух тяжелых задач (в вашем случае это Check-world — судя по названию, полная сборка и прогон тестов PostgreSQL или его форка) на одном shell-раннере — это классическая причина падений и сильной деградации времени выполнения (795 секунд против 1125 секунд).
Поскольку используется shell executor без изоляции контейнеров, две параллельные джобы начинают мешать друг другу на уровне всей операционной системы.

Основные причины сбоев при параллельном запуске на Shell-раннере

• Конфликты сетевых портов и сокетов. Тесты Check-world поднимают локальные инстансы баз данных (например, через pg_ctl или Cluster.pm). Если порт (по умолчанию 5432 или динамически вычисляемый без учета параллельных процессов) или каталог Unix-сокетов (/tmp/.s.PGSQL.*) уже заняты соседней джобой, тесты падают с ошибкой привязки адреса (Address already in use).
• Коллизии в общих временных директориях. Обе джобы работают от имени одного системного пользователя (gitlab-runner). Если тесты или скрипты сборки пишут данные в общие пути (/tmp, /var/tmp, общий ccache без блокировок или глобальные конфиги в домашней директории пользователя), процессы перезаписывают файлы друг друга.
• Нехватка ресурсов (CPU/RAM/Disk I/O) и таймауты. Сборка и параллельный прогон make check-world потребляют много оперативной памяти и создают высокую нагрузку на диск. При наложении двух задач срабатывает OOM-killer (убивая случайный процесс тестов) или проседает дисковая подсистема, из-за чего тесты не укладываются в жесткие внутренние таймауты ожидания ответа от БД.
• Блокировки менеджеров пакетов или утилит. Если перед тестами запускается установка зависимостей (apt, pip, cpan), второй параллельный процесс падает из-за заблокированного lock-файла (/var/lib/dpkg/lock).

Как решить проблему


1. Запретить параллельный запуск на уровне раннера (самый надежный способ для Shell)

Если эта ВМ не рассчитана по ресурсам или архитектуре тестов на одновременное выполнение двух Check-world, ограничьте количество потоков на самом раннере.
• Настройка config.toml. Откройте конфигурационный файл раннера (/etc/gitlab-runner/config.toml на машине devci-debian-amd64-runner-6) 
и установите параметр limit = 1 в секции [[runners]] (а также при необходимости concurrent = 1 в глобальной секции).
• Результат. Раннер будет брать строго одну задачу за раз, а вторая будет ждать в очереди GitLab до освобождения ВМ.

2. Изолировать временные файлы и порты (если нужно оставить параллельность)

Если мощностей ВМ хватает и вы хотите запускать по 2 задачи одновременно, необходимо развести их окружение.
• Уникальный TMPDIR. В .gitlab-ci.yml перед запуском тестов переопределяйте временную директорию на изолированную папку внутри текущей директории сборки: export TMPDIR="$CI_PROJECT_DIR/tmp" и создавайте её (mkdir -p "$TMPDIR").
• Смещение базовых портов. Настройте скрипты тестирования так, 
чтобы стартовый порт для поднятия тестовых кластеров вычислялся на основе 
уникального идентификатора джобы (например, с использованием переменной $CI_JOB_ID или $CI_CONCURRENT_ID).

3. Перейти на Docker Executor

Замена shell на docker полностью решает проблему пересечения сетевых портов (у каждого контейнера свой сетевой стек localhost), конфликтов /tmp и системных блокировок, оставляя общим только физическое железо ВМ.
Нужна ли вам помощь в проверке конкретной ошибки из лога упавшей джобы 13204614 (например, по ключевым словам Address already in use, Killed или timeout), чтобы точно определить, какой именно ресурс стал узким местом?

-------

вроде разнести пытаются, но наверное происходит спор за ресурсы
$ /usr/local/bin/gitlab-runner-init.sh
Gitaly correlation ID: 01M72Z13XA8P6Y15TJM47MCX3M
Fetching changes...
Reinitialized existing Git repository in /gr-builds/y-4MUacxX/0/pgpro-dev/postgrespro/.git/
Checking out 3bd2cb4c as detached HEAD (ref is refs/merge-requests/6025/head)...
Updating/initializing submodules recursively...
Updated submodules
Configuring submodules to use parent git credentials...

$ /usr/local/bin/gitlab-runner-init.sh
Gitaly correlation ID: 01M72Z19RYATXBVG2AMSTFGHVY
Fetching changes...
Reinitialized existing Git repository in /gr-builds/y-4MUacxX/1/pgpro-dev/postgrespro/.git/
Checking out cc726412 as detached HEAD (ref is refs/merge-requests/6027/head)...
Updating/initializing submodules recursively...
Updated submodules
Configuring submodules to use parent git credentials...

Да, на уровне директорий сборки раннер действительно разносит потоки корректно: 
первый слот работает в /gr-builds/y-4MUacxX/0/..., а второй — в /gr-builds/y-4MUacxX/1/... (это штатный механизм CI_CONCURRENT_ID).
Однако при запуске check-world в Postgres Pro / PostgreSQL на одном shell-хосте разделения рабочих папок недостаточно, 
и происходит жесткий спор за общие ресурсы ОС и железа:

Почему падает второй check-world при разнесенных папках

• Борьба за CPU и дисковый I/O (самая частая причина). 
Стандартный запуск make -j$(nproc) check-world пытается занять все доступные ядра процессора. 
Когда два таких процесса запускаются одновременно, они создают двойную переподписку по CPU (load average улетает в 2x от числа ядер) 
и забивают очередь диска интенсивным созданием тысяч мелких файлов (инициализация БД через initdb в каждом TAP-тесте). 
В результате тесты не успевают поднять постмастер за отведенные таймауты (pg_ctl: server did not start in time или таймауты в PostgresNode.pm / Cluster.pm).
• Пересечение портов в TAP-тестах и pg_regress. Хотя тестовая обвязка PostgreSQL пытается искать свободные порты динамически, при одновременном старте десятков параллельных воркеров (prove -j...) возникает классический race condition: оба процесса проверяют один и тот же порт, видят, что он свободен, и пытаются занять его одновременно, из-за чего один падает с Address already in use.
• Общий каталог временных файлов и сокетов (/tmp). По умолчанию Unix-сокеты тестовых инстансов и временные файлы pg_regress создаются в системном /tmp, если явно не переопределен TMPDIR (или PGHOST) для каждого слота CI_CONCURRENT_ID.
• Утечка shared memory (SysV IPC / /dev/shm). Тесты активно используют разделяемую память. Если две сборки запускаются от одного пользователя gitlab-runner без изоляции IPC-пространств имен, они могут упереться в системные лимиты kernel.shmmax / kernel.shmall или размер /dev/shm.

Что можно проверить и как стабилизировать

• Ограничить параллелизм сборки (-j). Если на раннере разрешено 2 параллельных слота (concurrent = 2), то в скрипте сборки для make и PROVE_FLAGS стоит делить доступные ядра на количество слотов (например, nproc / 2), чтобы два check-world не душили друг друга по CPU и диску.
• Изолировать TMPDIR по номеру слота. В /usr/local/bin/gitlab-runner-init.sh или в before_script привязать временную директорию к слоту раннера: export TMPDIR="/gr-builds/tmp_${CI_CONCURRENT_ID}".
• Увеличить таймауты тестов. Для машин с высокой дисковой нагрузкой в окружении тестов Postgres выставляют PG_TEST_TIMEOUT_DEFAULT=300 (по умолчанию там 180 секунд), чтобы исключить ложные падения из-за медленного initdb.
Хотите скинуть фрагмент ошибки из конца лога упавшей джобы 13204614 (где написано FAILED или not ok), чтобы мы точно увидели, сработал ли там таймаут или конфликт портов/памяти?

-----
вот лог падения из джобы с паралельным чекворлдом https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13598499/viewer , важен анализ

Ваш лог однозначно подтверждает, что причиной падения стала сильная перегрузка машины (CPU и I/O) при параллельном запуске двух джоб, а не баг в коде. В тестах сработали сразу три характерных симптома нехватки процессорного времени и задержек планировщика ОС:

1. Прямые падения по жестким таймаутам времени

• t/004_prepared_statements.pl: die: backend pid=384740 was not gone within 15s at ProximaGucCluster.pm line 531. Бэкенд просто не успел завершить работу за отведенные 15 секунд, потому что ядра CPU были забиты соседним check-world.
• t/005_ps_cache_stats.pl: die: IPC::Run: timeout on timer #17. Тест прошел все 32 проверки (All 32 subtests passed), но завис на этапе завершения или ожидания вывода из-за сильных тормозов системы и упал по общему таймеру IPC::Run.

2. Ложные срабатывания таймеров внутри самого продукта (proxima)

• t/006_backend_lifetime.pl: Failed test 'backend recycled once its lifetime expires (pid change within deadline)'. Тест ждет, что за короткий дедлайн истекший бэкенд будет пересоздан, но из-за высокой нагрузки (load average) фоновый процесс или планировщик не успел отработать вовремя, и PID остался прежним.
• t/003_dedicated.pl: Пулер соединений (proxima) переводит сессию в dedicated-режим (отдает 't' вместо ожидаемого 'f') и обрывает процесс (pump_until: process terminated unexpectedly) из-за превышения внутренних таймаутов ответа бэкенда или сбоя при высокой задержке.

3. Реальное время прогона просело в 3–5 раз

Обратите внимание на строку статистики в конце TAP-теста:
Files=6, Tests=102, 306 wallclock secs (0.04 usr 0.02 sys + 11.94 cusr 28.28 csys = 40.28 CPU)
• Сами тесты потребили всего 40 секунд процессорного времени (40.28 CPU), но астрономическое время составило 306 секунд (более 5 минут).
• Это означает, что 87% времени процессы простаивали в очереди на получение CPU и диска, конкурируя с соседним пайплайном в слоте /0/.

Что с этим можно сделать

• На уровне инфраструктуры (конфиг раннера). Для тяжелых shell-раннеров, на которых гоняется check-world с чувствительными к таймингам пулерами (как proxima), на этой ВМ стоит выставить limit = 1 в /etc/gitlab-runner/config.toml (либо добавить отдельный тег для тяжелых задач и запускать их строго по одной на машину).
• На уровне вашей статистики. При анализе падений через GitLab API вы можете автоматически помечать такие сбои как инфраструктурные (flaky из-за соседей): если на одном runner.id интервалы [started_at, finished_at] двух джоб Check-world пересекаются, это почти со 100% вероятностью перегрузка хоста.
Нужен ли вам Python- или SQL-алгоритм, который по выгруженным из GitLab API данным автоматически найдет все упавшие джобы, пересекавшиеся по времени на одном runner.id, чтобы отделить реальные баги от падений из-за перегрузки раннеров?



Падения обычно случаются на Ubuntu, что может быть такого в этой ОС

В Ubuntu по умолчанию включен ряд системных служб, ограничений systemd и механизмов работы с памятью, которые при запуске тяжелых параллельных тестов PostgreSQL (check-world) на shell-раннере провоцируют жесткие тормоза и падения по таймаутам — даже если на аналогичном железе под Debian или RHEL тесты проходят стабильно.

1. Агрессивный systemd-oomd (убийца процессов в userspace)

Начиная с Ubuntu 22.04, в системе по умолчанию включен фоновый демон systemd-oomd, который реагирует на скачки давления на память и диск (PSI — Pressure Stall Information) гораздо раньше, чем классический OOM-killer ядра.
• Что происходит. Когда две джобы check-world одновременно инициализируют десятки кластеров (initdb) и запускают параллельные воркеры prove, давление на ввод-вывод (I/O pressure) и кэш страниц (page cache) резко подскакивает. systemd-oomd считает, что система зависла, и молча прибивает процессы внутри сессии пользователя gitlab-runner (получается process terminated unexpectedly, как в вашем логе t/003_dedicated.pl).
• Как проверить. Выполните journalctl -u systemd-oomd или dmesg -T | grep -i oom на проблемной Ubuntu-машине.

2. Фоновые обновления unattended-upgrades и snapd

Ubuntu из коробки настроена на автоматическое обслуживание самой себя без спроса администратора.
• Автообновления пакетов (apt-daily / unattended-upgrades). В случайный момент времени таймер systemd запускает фоновое обновление индексов apt и установку пакетов безопасности (включая пересборку initramfs или модулей ядра). Это полностью забирает дисковый I/O и CPU на несколько минут, из-за чего тесты proxima и PostgreSQL не укладываются в 15-секундные дедлайны.
• Фоновая активность snapd. Если на ВМ установлен snapd, он периодически проверяет и монтирует squashfs-образы, создавая дополнительную нагрузку на диск и петлевые устройства (loop).

3. Лимиты systemd на количество задач (TasksMax) и открытых файлов

В Ubuntu юнит-файл gitlab-runner.service работает под управлением systemd с жесткими cgroup-ограничениями по умолчанию.
• DefaultTasksMax (лимит потоков/процессов). В разных версиях Ubuntu этот лимит для одного сервиса может быть ограничен (например, 4096 или 15% от системного максимума). Когда два make -j$(nproc) check-world одновременно запускают компиляторы, Perl-воркеры и десятки инстансов postgres (каждый со своими фоновыми процессами: checkpointer, autovacuum, bgwriter, walwriter), они упираются в потолок pids.max в cgroup раннера. Попытка сделать fork() начинает падать с ошибкой Resource temporarily unavailable.
• Удаление IPC при завершении сессии (RemoveIPC). В Ubuntu в /etc/systemd/logind.conf параметр RemoveIPC=yes по умолчанию. Если пользователь gitlab-runner не отмечен как системный (UID >= 1000) или при определенных условиях закрытия SSH/сессии, systemd может принудительно очищать сегменты разделяемой памяти (SysV IPC / /dev/shm), которые в этот момент использует соседняя джоба PostgreSQL.

4. Файловая система /tmp и настройки виртуальной памяти

• Дисковый /tmp вместо tmpfs. В Ubuntu каталог /tmp по умолчанию находится на корневом диске (обычно ext4), а не в оперативной памяти (tmpfs). При параллельном запуске сотен тестов PostgreSQL тысячи мелких временных файлов и WAL-сегментов бьют прямо в сетевой диск виртуальной машины (Ceph/SAN/vDisk), мгновенно выбирая лимит IOPS.
• Защита от симлинков (fs.protected_regular / fs.protected_fifos). В Ubuntu в sysctl включены более строгие настройки безопасности для /tmp с липким битом (sticky bit), что иногда вызывает ошибки доступа у тестовых обвязок, пишущих в общий /tmp от разных подпроцессов.

5. Специфика AppArmor

В отличие от Debian, где AppArmor используется мягче, в Ubuntu профили AppArmor активны по умолчанию для многих утилит (tcpdump, системные демоны, именные пространства). При интенсивном создании Unix-сокетов или работе сетевых тестов проверка политик AppArmor в ядре добавляет накладные расходы на системные вызовы и иногда блокирует нестандартные пути запуска бинарников из /gr-builds/....

Что проверить на проблемной Ubuntu-машине в первую очередь

• Логи прибитых процессов: grep -E "Killed|oom|TasksMax" /var/log/syslog
• Лимиты сервиса раннера: systemctl show gitlab-runner | grep -E "TasksMax|LimitNOFILE|Memory"
• Активность фоновых таймеров: systemctl list-timers (проверить apt-daily.timer и apt-daily-upgrade.timer).
Хотите, я подскажу точные команды или drop-in конфиг для systemd (override.conf), который снимет ограничения TasksMax, отключит влияние systemd-oomd на службу gitlab-runner и перенесет временные файлы в память?


## Провести исследование

По задаче https://jira.postgrespro.ru/browse/PGPRO-12127, из эпика: 

> Автор: Наталия Кокунина
> Контекст
> Ноды зависают и из-за этого теряют друг друга.
> Не похоже на проблему с бихой. Возможно, раннер был перегружен, а тесты под это не заточены
> 
> 1. Пример t/010_set_leader_loop.pl:
>    https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/3142579/
>    логи https://nextcloud.postgrespro.ru/s/kq2fWb4pXMNei5d

Используя значение job=3142579 собрать данные о соседних джобах, провести исследование в диапазоне {3140000..3144000} 

По задаче https://jira.postgrespro.ru/browse/PGPRO-8277, из эпика:

> Автор: Антон Волошин [X]
> Обоснование
> Иногда падения, видимые на CI, не удаётся воспроизвести даже очень стараясь (жаль, не указано как старались). 
> Есть предположение, что сведения из системных журналов могут прояснить
> что именно происходило в тот момент и как этого добиться.



Бывают плавающие падения с багом кода/теста без багов CI, просто так звезды сложились, что воспроизводится далеко не всегда.
Сейчас все в одной корзине, а потому ситуация патовая, пока не исключить ошибки идущие от инфраструктуры, а не от качества кода

Существует задача связанная с проблемой: https://jira.postgrespro.ru/browse/PGPRO-15071



```text
jomikk (1.12.2026 16:23):
Марина, добрый вечер.
https://jira.postgrespro.ru/browse/PGPRO-16300?focusedId=553192&page=com.atlassian.jira.plugin.system.issuetabpanels:comment-tabpanel#comment-553192
собрал слоником коллекцию
https://jira.postgrespro.ru/browse/PGPRO-16485?focusedId=553182&page=com.atlassian.jira.plugin.system.issuetabpanels%3Acomment-tabpanel#comment-553182

Марина Полякова (1.12.2026 19:05):
Привет!
Отписалась там Никите, чтобы он проверил раннеры.

Дело хорошее, а что дальше? Понятное дело, что плавающие ошибки тестов бывают. Например, в итоге в https://jira.postgrespro.ru/browse/PGPRO-20849 код правили.

jomikk (2.12.2026 08:14):
Ты мне задаешь этот вопрос?

Марина Полякова (2.12.2026 09:06):
Привет! Да, ты же зачем-то собирал эту коллекцию?

jomikk (2.12.2026 09:31):
Я то хотел получить вразумительный ответ о причинах, так как команда утыкалась в эти задачи и программисты не знали что с ними делать,
а спрашивали с них, но теперь все больше доводов за то что это больше проблема в CI и иже с ним, хотя согласен, что есть проблемы и для команды. 
Вообще, необходимо, чтобы не было проблем от CI и остались только падения для команд. 
Вот, наверное, какова должна быть цель, как макро-задача, учитывая что в году 247 рабочих дней и 57 задач,
то это получается в среднем раз в 4 дня задача... такое себе. 
Мне кажется надо продолжать исследование этого явления, выделять время, людей и т.п.. 
С моей стороны как видишь есть заинтересованность, вопрос в том есть ли интерес к моей работе и результатам.

jomikk (2.12.2026 09:33):
С Никтой, кстати, вчера перекинулся парой слов во время встречи с куа, 
но у него пока нет времени, порешили что ближе к НГ или после переговорим. Релизы, релизы, релизы....

Марина Полякова (2.12.2026 09:33):
Еще раз - у тестов бывают плавающие ошибки (не только в CI, на релизном jenkins тоже), в ванилле и у нас, в итоге в т.ч. правится код.
Поэтому как я понимаю по факту они полезны.
Другое дело, что да, надо уметь их воспроизводить. 
( ? jomikk : т.е. по факту получается что у нас, что последнее работало то и виновато а это всегда ПГ он самый верхнеуровневый )

Марина Полякова (2.12.2026 09:35):
https://wiki.postgresql.org/wiki/Known_Buildfarm_Test_Failures

jomikk (2.12.2026 09:37):
Тут мы расходимся, у ошибки всегда есть причина и она в работе того или иного ПО, 
вопрос только в том какого и как это соотноситься с кодом за который отвечает команда,
программист в команде хочет видеть задачи по тому коду за который отвечает.
вот в чем дилемма и только поэтому задача CI делать все, чтобы ошибки в нем были только от кода за который отвечает команда 
(при условии запуска тестов этого функционала).

Марина Полякова (2.12.2026 09:38):
Вот именно, что плавающие ошибки бывают от кода, просто в т.ч. в нагруженном CI звезды чаще сходятся, чтобы так получилось.

Марина Полякова (2.12.2026 09:39):
Со стороны CI тоже чиним ошибки, в т.ч. частые, но сначала надо разобраться, где чинить

Марина Полякова (2.12.2026 09:43):
Поэтому было предложение, чтобы по умолчанию ошибки шли на QA-devops, которые поддерживают CI. 
Тогда они отфильтруют проблемы именно CI 
и придут уже с воспроизведением и без него, например. ( ? т.е. как и получается могут прийти без результата.
возможно стоти сделать автоповторитель в виде тригера и если нет повтора, решаемая в коммите проблема не связана 
с упавшим тестом, то не передавать программистам)

jomikk (2.12.2026 09:44):
Мне кажется, ты воспринимаешь мои слова как упрек в работе CI, а это не так, тут нет упрека. 
Ошибок быть не должно и на удивление, есть компании где так и происходит.

Марина Полякова (2.12.2026 09:45):
Я не просто так кидала эту ссылку, мы живем на основе того, где уже есть плавающие ошибки.

jomikk (2.12.2026 09:46):
должны быть очень высокие скилы, вплоть до понимания работы ядра ос.

jomikk (2.12.2026 09:46):
понимаешь не интересно как где то , важно как у нас.

Марина Полякова (2.12.2026 09:47):
Еще как минимум раньше в test-automation не создавали новую виртуалку для прогона если много нагрузки на сервере. 
Но мы такое при мердже еще не проверяли, потому что все равно было нестабильно https://jira.postgrespro.ru/browse/PGPRO-14350?focusedId=453472


jomikk (2.12.2026 09:49):
Опять, раньше, ну да раньше людей сжигали на кострах, тоже самое - не интересно для сейчас, да было, но прошло как с белых яблонь дым...
Ладно, давай не буду тебя отвлекать от релиза, а то больно холиварно выходит. Мы высказались по теме, пусть отстоится, еще вернемся к этим вопросам.

Марина Полякова (2.12.2026 09:50):
Это как раз в вашу сторону "не делать прогоны на супер нагруженных машинах". Но супер хорошие примеры не успели увидеть на тему :(

Марина Полякова (2.12.2026 09:48):
Мы живем на основе ваниллы, у нас их код и их тесты. Они сами знают, что периодически оно падает.
jomikk (2.12.2026 09:51):
ты что, теперь же прагматичный способ общения с сообществом, следующая сентенция будет, вот увидишь - да забудьте вы про это сообщество....

Марина Полякова (2.12.2026 09:52):
Невозможно пока мы берем к себе их минорные и мажорные изменения максимально как есть.

Марина Полякова (2.12.2026 09:52):
Т.е. подобное к нам просто автоматом прилетает

Марина Полякова (2.12.2026 09:53):
Нет, просто напишут "без CI на нагруженной машине тоже воспроизвели, на релизном jenkins упадет по аналогичным причинам, надо чинить"

jomikk (2.12.2026 09:54):
Это тебе так кажется, поверь, мне хочется ошибиться, но думаю мы идем от, а не с ваниллой.

Марина Полякова (2.12.2026 09:54):
Еще эффект нагруженной машины дает valgrind, это инструмент отладки/QA вообще-то

jomikk (2.12.2026 09:56):
это была одна из моих гипотез что падения провоцируются нагруженностью на машины, частично и примеры и докозательства этому получены, но смею предположить проблема не только в нагруженной ВМ и капать надо еще глубже, но выяснять как мне скромно кажется надо, в этом и состоит в том числе работа девопса и иже с ними.

Марина Полякова (2.12.2026 09:55):
Не кажется, самая важная цель от DevMerge = своевременное вливание ваниллы к нам. Задачи разработчики и сами могут влить, а ванилла на нас.
jomikk (2.12.2026 09:57):
Боюсь с этим утверждением генеральный директор будет не согласен в корне.

Марина Полякова (2.12.2026 09:58):
Да, конечно, такие падения тоже бывают. Я про то, что часто эффекты нагруженной машины (часто запускающие знают, что рано утром/поздно вечером меньше падений, когда создаешь кучу веток еженедельного мерджа и пр. больше падений, QA воспроизводят падения в задачах тоже нагружая виртуалки), и бывает, что правят код.

Марина Полякова (2.12.2026 09:58):
Он был главой DevMerge когда-то, с тех пор концепция не поменялась)

jomikk (2.12.2026 09:59):
не спорю, да

Марина Полякова (2.12.2026 09:59):
Самый важный вопрос ко мне осенью (и вообще в принципе) - Марина, как у нас дела с вливанием master?

Марина Полякова (2.12.2026 09:59):
Именно что продуктовый вопрос, напрямую влияющий когда у нас выйдут мажоры

Марина Полякова (2.12.2026 10:00):
В минорах полегче, но там тоже напрямую влияет

Марина Полякова (2.12.2026 10:04):
SHA ванильных коммитов в наших ветках не хотим менять, чтобы остались оригиналы и было проще ориентироваться

jomikk (2.12.2026 10:05):
ок, но к обсуждаемой теме это увы не относится.

Марина Полякова (2.12.2026 10:06):
Относится в том смысле, что ванилла очень важна. Т.е. git cherry-picks того же не подходит, хочется именно оригиналы

jomikk (2.12.2026 10:06):
т.е. с другими вопросами к тебе не ходить?

Марина Полякова (2.12.2026 10:07):
Ходить, я в целом о том, чем занимается команда, с т.з. начальства

Марина Полякова (2.12.2026 10:07):
CI возник как побочный продукт "ванилла вроде влилась, давайте прогоним и проверим, что все норм"

jomikk (2.12.2026 10:08):
о боги, боги, зачем вы наказываете меня, мой ум не служит мне больше
(с)

jomikk (2.12.2026 10:10):
вот видимо потому с ним и проблемы, может пихнуть это в архитектурный отдел у них более светлые головы?!

Марина Полякова (2.12.2026 10:11):
Как показывает практика, он очень рядом с разработкой (разработка им пользуется и знает что когда запускать, QA-devops на вес золота потому что им не нужно объяснять как у нас устроены тесты и пр.)
jomikk (2.12.2026 10:14):
боюсь, этот аргумент разработка не примет.

Марина Полякова (2.12.2026 10:13):
Хотели в светлом будущем "слиться" с релизным пайплайном, потому что у них суть очень похожая = собрать postgres и модули и прогнать тесты. Тогда руки и пр. прибавятся

Марина Полякова (2.12.2026 10:13):
test-automation тоже туда хочет

Марина Полякова (2.12.2026 10:15):
В смысле, людям со стороны надо будет еще больше объяснять что куда зачем и почему

jomikk (2.12.2026 10:15):
потому что к нему есть контр аргумент , почему разработка должна разбираться с проблемами девопса, думаю такое направление ответа будет

Марина Полякова (2.12.2026 10:16):
Поэтому было предложение, чтобы по умолчанию ошибки шли на QA-devops, которые поддерживают CI. 
Тогда они отфильтруют проблемы именно CI и придут уже с воспроизведением и без него, например. (с)

Марина Полякова (2.12.2026 10:16):
Как релизные QA, которые разгребают проблемы pg-tests/релизного пайплайна

jomikk (2.12.2026 10:16):
девопсу не надо знать как работают тесты им надо быть уверенным только в одном, что падение не идет от проблем с окружением

Марина Полякова (2.12.2026 10:17):
Надо. У нас Женя Семенцов именно devops без связи с postgres. В смысле, чему-то научился по ходу дела, но ему надо больше объяснять именно про наши штуки

jomikk (2.12.2026 10:19):
есть в истории хороший пример, что порой полезна смена парадигмы, это история как Тьюринг не зная немецкого языка взломал энигму,
 а в его времена утверждалось что самое главное для дешифровальщика это идеально знать язык противника

Марина Полякова (2.12.2026 10:20):
Есть и обратные примеры, когда делали вообще не глядя что и как было раньше и потом получали последствия. Смотрелось тоже очень глупо, имхо.

Марина Полякова (2.12.2026 10:20):
Тот же test-automation в итоге хочет в исходники postgrespro заехать и жить с остальными тестами

Марина Полякова (2.12.2026 10:21):
Релизный пайплайн переделывали потому что думали что прокатит концепция попроще, не как в legacy, но не со всеми вопросами так вышло

Марина Полякова (2.12.2026 10:22):
Общие devops взяли себе типа на поддержку все раннеры и хуки postgrespro, в итоге нам отдали обратно, потому что такой объем изменений/использований/последствий они просто не вывозят

Марина Полякова (2.12.2026 10:24):
Proup в итоге прекращают поддерживать, мы так и не поняли, зачем он нужен был

Марина Полякова (2.12.2026 10:25):
Кстати, еще один пример что пока донесешь как чего куда быстрее самому поправить



```






## Trash (remove when done)


## Простые примеры использования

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
    
    filter='.[] | "pipeline : \(.id), iid : \(.iid), status : \(.status), ref: \(.ref), sha: \(.sha[0:8]), created: \(.created_at // "null")"'
    pipelines-gl "${filter}" 250
    pipelines-parent-gl "${filter}" 250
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


graph BT

main.yml --> .gitlab-ci.yaml

subgraph "dev/ci/piplines"
project-soft/main.yml -- выбор ветки --> main.yml
project-soft/jobs/downstream_pipeline_folder/job1.yml --> project-soft/main.yml
project-soft/jobs/job2.yml --> project-soft/main.yml
project-soft/jobs/.../... --> project-soft/main.yml
project-soft/jobs/jobN.yml --> project-soft/main.yml
end

subgraph "project-soft"
.gitlab-ci.yaml

end


$ git grep -n "trigger:" project-soft
project-soft/jobs/include/run.yml:7:  # Jobs run config should implement the script:, run:, or trigger: keyword.
project-soft/jobs/other/test-automation.yml:15:  trigger:
project-soft/jobs/other/test-automation.yml:25:  trigger:
project-soft/jobs/other/test-automation.yml:32:  trigger:
project-soft/jobs/other/test-automation.yml:39:  trigger:

Результат git grep расставил все точки над i: все дочерние пайплайны вашего проекта описываются
в одном файле project-soft/jobs/other/test-automation.yml (строки 15, 25, 32 и 39 — это 4 разных триггера на автоматизированные тестовые прогоны). 
Папки downstream_pipeline_folder на Mermaid-схеме действительно больше нет — её перенесли в jobs/other/.

Что это окончательно подтверждает

• Вложенность строго одноуровневая. Все 4 директивы trigger: находятся в одном файле на уровне родительского пайплайна (project-soft). Внутри самих запускаемых тестовых пайплайнов (таких как 1551258) больше нет ни одного trigger:, поэтому «внуков» в вашей архитектуре CI не бывает.
• Максимально простой сбор связей. Для построения полной картины «родитель → ребенок» вам достаточно:
1. Выгрузить список корневых пайплайнов (pipelines/?order_by=id&sort=desc).
2. Пройтись по ним один раз через pipelines/${pid}/bridges — в ответе вернутся те самые 4 bridge-джобы из test-automation.yml с их downstream_pipeline.id.
3. Загрузить джобы для каждого найденного downstream_pipeline.id (и для самого родителя).
Нужен ли вам итоговый комплексный скрипт (Bash + SQL), который за один запуск выгружает корневые пайплайны, забирает их bridges, выкачивает джобы для родителей и детей и заливает всё в таблицы PostgreSQL?


Опять, раньше, ну да раньше людей сжигали на кострах, тоже самое не интересно для сейчас, да было но прошло как с белых яблонь дым...
Ладно, давай не буду тебя отвлекать от релиза, а то больно холиварно выходит. Мы высказались по теме, пусть отстоится, еще вернемся к этим вопросам.