#!/bin/bash

env-gl() {
  export api="https://git.postgrespro.ru/api/v4/"
  export project="${api}/projects/2"
  export cilog=~/sandbox/gitlab-ci

  mkdir -p ${cilog};
}

filter-gl() {
  # JSON - filters
  # jq .                   весь JSON, pretty-print
  # jq -c .                весь JSON, компактно
  # jq -r '.[] | @json'    каждый элемент массива как JSON-строка
  # jq -r '.[] | .id'      id каждого элемента

  jq_tvs_pipelines='.[] | [
    .id,
    .iid,
    .status,
    .ref,
    (.sha[0:8]),
    (.created_at // "")
  ] | @tsv'

  jq_tvs_jobs='.[] | [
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

  jq_pipelines='.[] | "pipeline : \(.id), iid : \(.iid), status : \(.status), ref: \(.ref), sha: \(.sha[0:8]), created: \(.created_at // "null")"'
  jq_jobs='.[] | "pipeline : \(.pipeline.id), job : \(.id), status : \(.status), name : \(.name), stage : \(.stage), duration : \(.duration), created: \(.created_at // "null"), runner_id: \(.runner.id // "null"), started: \(.started_at // "null")"'

}

token-gl() {
  cat ~/.token_gitlab
}

curl-gl() {
  curl --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.token_gitlab)" "$@"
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
      [[ -s "${tmp_body}" ]] && cat "${tmp_body}" # >&2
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
  local use_jq=true

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -X|--method)         method="${2^^}"; shift 2 ;;
      -d|--data)           data="$2"; shift 2 ;;
      -f|--filter)         jq_filter="$2"; shift 2 ;;
      --filter=*)          jq_filter="${1#*=}"; shift ;;
      --no-jq|--raw-body)  use_jq=false; shift ;;
      -r|--raw)            jq_raw="-r"; shift ;;
      -o|--out)            out_file="$2"; shift 2 ;;
      *)                   [[ -z "$ask" ]] && ask="$1"; shift ;;
    esac
  done

  local req_args=(--method "${method}" --url "${api}/${ask}")
  [[ -n "$data" ]] && req_args+=(--data "${data}")

  echo "api/${ask} [${method}] : Requesting..." >&2

  if [[ "$use_jq" == true ]]; then
    if [[ -n "$out_file" ]]; then
      _request_raw_gl "${req_args[@]}" | jq ${jq_raw} "${jq_filter}" > "${out_file}"
    else
      _request_raw_gl "${req_args[@]}" | jq ${jq_raw} "${jq_filter}"
    fi
  else
    if [[ -n "$out_file" ]]; then
      _request_raw_gl "${req_args[@]}" --out "${out_file}"
    else
      _request_raw_gl "${req_args[@]}"
    fi
  fi
}

api-gl-post() {
  # Шорткат специально для POST-запросов
  api-gl --method POST "$@"
}

api-pages-gl() {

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
    echo "Error: no output file specified (--out)" >&2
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
    echo -n "[api] ${ask%%\?*}, request of page (per_page=${per_page}) : ${page} ... " >&2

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
    echo "ok (next page : ${next_page:-end})" >&2

    page="${next_page:-0}"
    if (( max_pages > 0 && page > max_pages )); then
      break
    fi
  done

  echo "Done -> ${out_file}" >&2
}

project-gl(){
  local ask=${1:-''}
  api-gl "projects/2/${ask}"
}

view-job-log() {
  local log_file="${1:-}"

  if [[ -z "${log_file}" ]]; then
    echo "Error: Log file path is required. Usage: view-job-log <file_path>" >&2
    return 1
  fi

  if [[ ! -f "${log_file}" ]]; then
    echo "Error: Log file not found: ${log_file}" >&2
    return 1
  fi

  local win_title
  win_title=$(basename "${log_file}")
  local cmd="sed -E 's/\[([0-9;]+m)/\x1b[\1/g' '${log_file}' | less -R +G"

  if [[ -n "${TMUX:-}" ]]; then
    tmux new-window -n "${win_title}" "${cmd}"
  elif command -v konsole >/dev/null 2>&1; then
    konsole -e bash -c "${cmd}" &
  elif command -v gnome-terminal >/dev/null 2>&1; then
    gnome-terminal -- bash -c "${cmd}" &
  elif command -v xfce4-terminal >/dev/null 2>&1; then
    xfce4-terminal -e "bash -c \"${cmd}\"" &
  elif command -v xterm >/dev/null 2>&1; then
    xterm -e bash -c "${cmd}" &
  else
    eval "${cmd}"
  fi
}

md-html() {
  local out_html="${1:-}"
  local md_file="${2:-}"

  if [[ -z "${out_html}" || -z "${md_file}" ]]; then
    echo "Error: Both output HTML and input Markdown file paths are required. Usage: md-view <out.html> <input.md>" >&2
    return 1
  fi

  if [[ ! -f "${md_file}" ]]; then
    echo "Error: Markdown file not found: ${md_file}" >&2
    return 1
  fi

  mkdir -p "$(dirname "${out_html}")"

  {
    cat <<'EOF'
<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <link href="https://jsdelivr.net" rel="stylesheet">
  <style>
    pre { background-color: #f8f9fa; border: 1px solid #dee2e6; border-radius: 0.375rem; padding: 1rem; }
    code { color: #d63384; }
    pre code { color: inherit; }
  </style>
</head>
<body>
  <div class="container my-5">
EOF

    python3 -c "
import markdown, sys
html = markdown.markdown(open(sys.argv[1], encoding='utf-8').read(), extensions=['tables', 'fenced_code'])
html = html.replace('<table>', '<table class=\"table table-bordered table-striped table-hover\">')
print(html)
" "${md_file}"

    cat <<'EOF'
  </div>
</body>
</html>
EOF
  } > "${out_html}" && xdg-open "${out_html}" >/dev/null 2>&1 &
}



# ======================================================================================================================
# ======================================================================================================================
# ======================================================================================================================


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


