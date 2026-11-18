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

_request_raw_gl2() {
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

api-gl2() {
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

_request_raw_gl() {
  # Транспортный слой.
  # Ключи:
  #   -X, --method <METHOD>   HTTP-метод (по умолчанию GET)
  #   -u, --url <URL>         Полный URL запроса
  #   -d, --data <JSON>       Тело запроса (опционально)
  #   -o, --out <FILE>        Файл для сохранения тела ответа (если не задан -> stdout)
  #   -H, --header <FILE>     Файл для сохранения HTTP-заголовков (опционально)

  local method="GET"
  local url=""
  local data=""
  local out_file=""
  local header_file=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -X|--method) method="${2^^}"; shift 2 ;;
      -u|--url)    url="$2"; shift 2 ;;
      -d|--data)   data="$2"; shift 2 ;;
      -o|--out)    out_file="$2"; shift 2 ;;
      -H|--header) header_file="$2"; shift 2 ;;
      *)           echo "_request_raw_gl: unknown argument $1" >&2; return 1 ;;
    esac
  done

  if [[ -z "$url" ]]; then
    echo "_request_raw_gl: not specified --url" >&2
    return 1
  fi

  local tmp_body tmp_head
  tmp_body=$(mktemp)
  tmp_head=$(mktemp)
  trap 'rm -f "${tmp_body}" "${tmp_head}"' RETURN

  local curl_args=(
    --request "${method}"
    --dump-header "${tmp_head}"
  )

  if [[ -n "$data" ]]; then
    curl_args+=(
      --header "Content-Type: application/json"
      --data "${data}"
    )
  fi

  local attempt=0
  for attempt in {1..10}; do
    : > "${tmp_head}"
    curl-gl "${curl_args[@]}" "${url}" > "${tmp_body}"

    if [[ -s "${tmp_head}" ]]; then
      local http_status
      http_status=$(sed -n '1s/^[^ ]* *\([0-9]\{3\}\).*/\1/p' "${tmp_head}")

      # Если верхний уровень запросил заголовки в конкретный файл — отдаем их туда
      [[ -n "$header_file" ]] && cp "${tmp_head}" "${header_file}"

      if [[ "$http_status" =~ ^2[0-9]{2}$ ]]; then
        if [[ -n "$out_file" ]]; then
          cp "${tmp_body}" "${out_file}"
        else
          [[ -s "${tmp_body}" ]] && cat "${tmp_body}" || echo "{}"
        fi
        return 0
      fi

      echo "HTTP error ${http_status} (${method} ${url})" >&2
      [[ -s "${tmp_body}" ]] && cat "${tmp_body}" >&2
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
  local out_file=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -X|--method)   method="${2^^}"; shift 2 ;;
      -d|--data)     data="$2"; shift 2 ;;
      -f|--filter)   jq_filter="$2"; shift 2 ;;
      --filter=*)    jq_filter="${1#*=}"; shift ;;
      -r|--raw)      jq_raw="-r"; shift ;;
      -o|--out)      out_file="$2"; shift 2 ;;
      *)             [[ -z "$ask" ]] && ask="$1"; shift ;;
    esac
  done

  local req_args=(--method "${method}" --url "${api}/${ask}")
  [[ -n "$data" ]] && req_args+=(--data "${data}")

  echo "api/${ask} [${method}] : Requesting..." >&2

  if [[ -n "$out_file" ]]; then
    _request_raw_gl "${req_args[@]}" | jq ${jq_raw} "${jq_filter}" > "${out_file}"
  else
    _request_raw_gl "${req_args[@]}" | jq ${jq_raw} "${jq_filter}"
  fi
}


api-gl-post() {
  # Шорткат специально для POST-запросов
  api-gl --method POST "$@"
}

api-pages-gl() {
  # Потоковая выгрузка страниц с сохранением на диск и поддержкой докачки (--start-page).
  # Использование:
  #   # Обычный запуск (перезаписывает файл):
  #   api-gl-pages "projects/123/pipelines?order_by=id&sort=desc" --filtr '.[]' --out out.log
  #
  #   # Продолжение после сбоя со 150-й страницы (дописывает в конец существующего файла):
  #   api-gl-pages "projects/123/pipelines?order_by=id&sort=desc" --filtr '.[]' --start-page 150 --out out.log

  local ask=""
  local jq_filter=".[]"
  local start_page=1
  local max_pages=0        # 0 = выгружать до конца; если задано > 0, определяет верхнюю границу номера страницы
  local per_page=100
  local out_file=""
  local mark_pages=false
  local append_mode=false

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -f|--filter)          jq_filter="$2"; shift 2 ;;
      --filter=*)           jq_filter="${1#*=}"; shift ;;
      -s|--start-page)      start_page="$2"; shift 2 ;;
      --start-page=*)       start_page="${1#*=}"; shift ;;
      -p|--pages)           max_pages="$2"; shift 2 ;;
      --per-page)           per_page="$2"; shift 2 ;;
      -o|--out)             out_file="$2"; shift 2 ;;
      --mark-pages)         mark_pages=true; shift ;;
      --append)             append_mode=true; shift ;;
      *)                    [[ -z "$ask" ]] && ask="$1"; shift ;;
    esac
  done

  if [[ -z "$out_file" ]]; then
    echo "Ошибка: не указан выходной файл (--out)" >&2
    return 1
  fi

  local page_raw="${cilog}/tmp/page_raw.json"
  local page_hdr="${cilog}/tmp/page_hdr.log"

  mkdir -p "${cilog}/tmp" "$(dirname "${out_file}")"

  # Очищаем выходной файл только если начинаем с 1-й страницы и не передан явный --append
  if (( start_page == 1 )) && [[ "$append_mode" == false ]]; then
    : > "${out_file}"
  fi

  local sep="?"
  [[ "$ask" == *"?"* ]] && sep="&"

  local page="${start_page}"
  while [[ -n "$page" && "$page" -gt 0 ]]; do
    echo -n "${ask%%?*} : Request of page : ${page} (per_page=${per_page}) ... " >&2

    if ! _request_raw_gl \
      --method "GET" \
      --url "${project}/${ask}${sep}per_page=${per_page}&page=${page}" \
      --header "${page_hdr}" \
      --out "${page_raw}"; then
      echo "FAILED on page ${page}..." >&2
      return 1
    fi

    # Верхний уровень сам фильтрует скачанный файл страницы и дописывает в итог
    [[ "$mark_pages" == true ]] && echo "${page}" >> "${out_file}"
    jq -r "${jq_filter}" "${page_raw}" >> "${out_file}"

    local next_page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' "${page_hdr}")
    echo "ok (next: ${next_page:-end})" >&2

    page="${next_page:-0}"
    if (( max_pages > 0 && page > max_pages )); then
      break
    fi
  done

  echo "Done -> ${out_file}" >&2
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


