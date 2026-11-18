#!/bin/bash

env-gl() {
  export api="https://git.postgrespro.ru/api/v4/"
  export project="${api}/projects/2"
  export cilog=~/sandbox/gitlab-ci

  mkdir -p ${cilog};
}

token-gl() {
  cat ~/.gitlab_token
}

curl-gl() {
  curl --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
}

_request_raw_gl() {
  # Использование: _gl_request_raw <METHOD> <URL> [JSON_DATA]
  local method="$1"
  local url="$2"
  local data="${3:-}"

  # TODO: Если будет предполагаться параллельная работа, то стоит сделать через mktemp
  local header="${cilog}/tmp/header.log"
  local buffer="${cilog}/tmp/buffer.log"

  local curl_args=(
    --request "${method}"
    --dump-header "${header}"
  )

  mkdir -p "${cilog}" "${cilog}/tmp"

  # Если передано тело запроса, добавляем заголовок Content-Type и данные
  if [[ -n "$data" ]]; then
    curl_args+=(
      --header "Content-Type: application/json"
      --data "${data}"
    )
  fi

  local attempt=0
  for attempt in {1..10}; do
    : > "${header}"
    curl-gl "${curl_args[@]}" "${url}" > "${buffer}"

    if [ -s "${header}" ]; then
      local http_status
      http_status=$(sed -n '1s/^[^ ]* *\([0-9]\{3\}\).*/\1/p' "${header}")

      # Успешные коды для GET/POST/PUT/DELETE: 200, 201 (Created), 202 (Accepted), 204 (No Content)
      if [[ "$http_status" =~ ^2[0-9]{2}$ ]]; then
        # Если ответ не пустой (не 204 No Content), отдаем его в stdout
        if [ -s "${buffer}" ]; then
          cat "${buffer}"
        else
          echo "{}"
        fi
        return 0
      fi

      echo "HTTP error ${http_status} (${method} ${url})" >&2
      # При ошибке 4xx/5xx выводим тело ответа с описанием ошибки GitLab в stderr
      cat "${buffer}" >&2
      return 1
    fi
  done

  echo "Failed after ${attempt} attempts (${method} ${url})" >&2
  return 1
}

api-gl() {
  local ask=""
  local method="GET"
  local data=""
  local jq_filter="."
  local jq_raw=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -X|--method)          method="${2^^}"; shift 2 ;;
      --method=*)           method="${1#*=}"; method="${method^^}"; shift ;;
      -d|--data)            data="$2"; shift 2 ;;
      --data=*)             data="${1#*=}"; shift ;;
      -f|--filtr|--filter)  jq_filter="$2"; shift 2 ;;
      --filtr=*|--filter=*) jq_filter="${1#*=}"; shift ;;
      -r|--raw)             jq_raw="-r"; shift ;;
      *)                    [[ -z "$ask" ]] && ask="$1"; shift ;;
    esac
  done

  echo "api/${ask} [${method}] : Requesting..." >&2

  _request_raw_gl "${method}" "${api}/${ask}" "${data}" | jq ${jq_raw} "${jq_filter}"
}

api-gl-post() {
  # Шорткат специально для POST-запросов
  api-gl --method POST "$@"
}

api-gl-all() {
  # Автоматически обходит все страницы по заголовку x-next-page.
  # Использование: api-gl-all "projects/123/pipelines?source=parent_pipeline" --filtr '.[].id'
  local ask=""
  local jq_filter="."
  local jq_raw=""
  local per_page=100

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -f|--filtr|--filter) jq_filter="$2"; shift 2 ;;
      --filtr=*|--filter=*) jq_filter="${1#*=}"; shift ;;
      -r|--raw) jq_raw="-r"; shift ;;
      -p|--per-page) per_page="$2"; shift 2 ;;
      *) [[ -z "$ask" ]] && ask="$1"; shift ;;
    esac
  done

  local header="${cilog}/tmp/header.log"
  local page=1
  local sep="?"
  [[ "$ask" == *"?"* ]] && sep="&"

  echo "api/${ask} : Fetching paginated list..." >&2

  # Внутренний генератор страниц: отдает JSON-массив каждой страницы в общий пайп
  _stream_pages() {
    while [[ -n "$page" ]]; do
      echo -n "  -> page ${page}... " >&2
      local url="${api}/${ask}${sep}per_page=${per_page}&page=${page}"

      _gl_fetch_raw "${url}" "${header}" || return 1

      # Извлекаем номер следующей страницы из заголовка x-next-page (без учета регистра)
      page=$(awk 'BEGIN{IGNORECASE=1} /^x-next-page:/ {gsub(/\r/,"",$2); print $2}' "${header}")
      echo "ok" >&2
    done
  }

  # jq -s 'add // []' склеивает массивы со всех страниц в один общий массив,
  # а затем применяет пользовательский фильтр jq_filter
  _stream_pages | jq -s ${jq_raw} "(add // []) | ${jq_filter}"
}



# jq .	✅ весь JSON, pretty-print
# jq -c .	✅ весь JSON, компактно
# jq -r '.[] | @json'	✅ каждый элемент массива как JSON-строка
# jq -r '.[] | .id'	✅ id каждого элемента

api-gl2(){
  # Запрос к API GitLab.
  local ask=${1:-''}

  local buffer=${cilog}/tmp/buffer.log
  local header=${cilog}/tmp/header.log

  echo -n "api/${ask} : Request of data : ... "
  for attempt in {1..10}; do
    {
      curl-gl \
        --request GET "${api}/${ask}" \
        --dump-header ${header}
    } > ${buffer}

    # Если файл существует и его размер > 0
    if [ -s ${header} ]; then

      http_status=$(sed -n '1s/^[^ ]* *\([0-9]\{3\}\).*/\1/p' "${header}")

      if [[ "$http_status" =~ ^2[0-9]{2}$ ]]; then
        echo "number of attempts to request : ${attempt}"
        cat ${buffer} | jq .
        return 0
      fi
      break
    fi
  done
  echo "number of attempts to request : ${attempt}"
  return 1
}

version-gl(){
  # Получить версию GitLab.
  api-gl 'version'
}

user-gl(){
  # Запрос данных о текущем пользователе, которому принадлежит PRIVATE-TOKEN
  api-gl 'user'
}

project-gl(){
  local ask=${1:-''}
  api-gl "projects/2/${ask}"
}

runners-gl(){
  project-gl 'runners'
}

pipelines-gl() {
  # Прочитать последние pages страниц с пайплайнами

  # order_by=id : Сортировать по ID пайплайна.
  # sort=desc   : В порядке убывания (сначала самые большие ID, то есть самые новые).
  # per_page=20 : Ограничить количество результатов на одной странице до 20 штук .

  local filter=${1:-'.[]'}
  local pages=${2:-10}

  local pipelines=${cilog}/pipelines-gl-filter.log
  local buffer=${cilog}/tmp/buffer.log
  local header=${cilog}/tmp/header.log
  local per_page=20

  rm -f ${pipelines}
  mkdir -p ${cilog}/tmp

  page=1
  while true; do
    echo -n "pipelines-gl : Request of page : ${page} with per_page : ${per_page} ... "
    for attempt in {1..10}; do
      # Выполняем запрос и сохраняем заголовок и фильтр в файл /?order_by=id&sort=desc&per_page=${per_page}&page=${page}"
      {
        curl-gl \
          --request GET "${project}/pipelines/?order_by=id&sort=desc&per_page=${per_page}&page=${page}" \
          --dump-header ${header} |
        jq -r "${filter}"
      } > ${buffer}

      # Извлекаем номер следующей страницы (если заголовка нет, будет пусто)
      next_page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' ${header})
      # Если файл существует и его размер > 0
      if [ -s ${header} ]; then
        echo "${page}" >> ${pipelines}
        cat ${buffer} >> ${pipelines}
        page=${next_page}
        break
      fi
    done
    echo "number of attempts to request : ${attempt}"
    # Если страница пустая или 0, цикл завершится
    [ -z "$page" ] && page=0
    (( page > pages || page == 0 )) && break
  done
  echo "pipelines-gl : ${page} pages (0 is all) -> ${pipelines}"
}

pipelines-parent-gl() {
  # Прочитать последние pages страниц с пайплайнами

  # order_by=id : Сортировать по ID пайплайна.
  # sort=desc   : В порядке убывания (сначала самые большие ID, то есть самые новые).
  # per_page=20 : Ограничить количество результатов на одной странице до 20 штук .

  local filter=${1:-'.[]'}
  local pages=${2:-10}

  local pipelines=${cilog}/pipelines-parent-gl-filter.log
  local buffer=${cilog}/tmp/buffer.log
  local header=${cilog}/tmp/header.log
  local per_page=20

  rm -f ${pipelines}
  mkdir -p ${cilog}/tmp

  page=1
  while true; do
    echo -n "pipelines-parent-gl : Request of page : ${page} with per_page : ${per_page} ... "
    for attempt in {1..10}; do
      # Выполняем запрос и сохраняем заголовок и фильтр в файл /?order_by=id&sort=desc&per_page=${per_page}&page=${page}"
      {
        curl-gl \
          --request GET "${project}/pipelines/?source=parent_pipeline&order_by=id&sort=desc&per_page=${per_page}&page=${page}" \
          --dump-header ${header} |
        jq -r "${filter}"
      } > ${buffer}

      # Извлекаем номер следующей страницы (если заголовка нет, будет пусто)
      next_page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' ${header})
      # Если файл существует и его размер > 0
      if [ -s ${header} ]; then
        echo "${page}" >> ${pipelines}
        cat ${buffer} >> ${pipelines}
        page=${next_page}
        break
      fi
    done
    echo "number of attempts to request : ${attempt}"
    # Если страница пустая или 0, цикл завершится
    [ -z "$page" ] && page=0
    (( page > pages || page == 0 )) && break
  done
  echo "pipelines-parent-gl : ${page} pages (0 is all) -> ${pipelines}"
}

pipelines-check-gl() {
  # Проверить доступность пайплайна по идентификатору.

  local pipeline=${1:-0}
  # local pipelines=${cilog}/pipelines-gl-filter.log
  local buffer=${cilog}/tmp/buffer.log
  local header=${cilog}/tmp/header.log

  local filter='. | .id'

  echo -n "pipelines-gl : Request of pipeline : ${pipeline} ... "
  for attempt in {1..10}; do
    {
      curl-gl \
        --request GET "${project}/pipelines/${pipeline}" \
        --dump-header ${header}
    } > ${buffer}

    # Если файл существует и его размер > 0
    if [ -s ${header} ]; then

      http_status=$(sed -n '1s/^[^ ]* *\([0-9]\{3\}\).*/\1/p' "${header}")

      if [[ "$http_status" =~ ^2[0-9]{2}$ ]]; then
        if [ "$(cat ${buffer} | jq -r "${filter}")" = "${pipeline}" ]; then
          echo "number of attempts to request : ${attempt}"
          return 0
        fi
      fi
      break
    fi
  done
  echo "number of attempts to request : ${attempt}"
  return 1
}

jobs-gl() {
  # Прочитать pages страниц с джобами для пайплайна

  # scope: Фильтрует задачи по их статусу. Вы можете указать один статус (например, pending)
  # или несколько в виде массива (scope[]=pending&scope[]=running).
  # Если параметр не указан, возвращаются задачи с любым статусом .
  # include_retried: Управляет отображением перезапущенных задач.
  # По умолчанию (false) в ответе показываются только актуальные попытки выполнения.
  # Если установить true, в список также попадут задачи, которые были перезапущены (их предыдущие попытки) .
  # per_page=20 : Ограничить количество результатов на одной странице до 20 штук .

  local pipeline=${1:-0}
  local filter=${2:-'.[]'}
  local pages=${3:-1000}

  local jobs=${cilog}/jobs-gl-filter.log
  local buffer=${cilog}/tmp/buffer.log
  local header=${cilog}/tmp/header.log
  local per_page=20

  # rm -f ${jobs}
  mkdir -p ${cilog}/tmp

  page=1
  while true; do
    echo -n "jobs-gl : Pipeline : ${pipeline}, request of page : ${page} with per_page : ${per_page} ... "
    for attempt in {1..10}; do
      # Выполняем запрос и сохраняем заголовок и фильтр в файл
      {
        curl-gl \
          --request GET "${project}/pipelines/${pipeline}/jobs?include_retried=true&per_page=${per_page}&page=${page}" \
          --dump-header ${header} |
        jq -r "${filter}"
      } > ${buffer}


      # Если файл существует и его размер > 0
      if [ -s ${header} ]; then

        # Берём первую строку и извлекаем второе поле (код статуса)
        http_status=$(sed -n '1s/^[^ ]* *\([0-9]\{3\}\).*/\1/p' "${header}")

        if [[ "$http_status" =~ ^2[0-9]{2}$ ]]; then
          # Извлекаем номер следующей страницы (если заголовка нет, будет пусто)
          next_page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' ${header})
          page=${next_page}

          cat ${buffer} >> ${jobs}
          break
        fi
      fi
    done
    echo "number of attempts to request : ${attempt}"
    # Если страница пустая или 0, цикл завершится
    [ -z "$page" ] && page=0
    (( page > pages || page == 0 )) && break
  done
  # echo "jobs-gl : ${page} pages (0 is all) -> ${jobs}"
}


