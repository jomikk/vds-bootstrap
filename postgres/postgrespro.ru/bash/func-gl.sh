#!/bin/bash

env-gl() {
  export project="https://git.postgrespro.ru/api/v4/projects/2"
  export cilog=~/sandbox/gitlab-ci

  mkdir -p ${cilog};
}

token-gl() {
  cat ~/.gitlab_token
}

curl-gl() {
  curl --tlsv1.2 --silent --header "PRIVATE-TOKEN: $(cat ~/.gitlab_token)" "$@"
}

# jq .	✅ весь JSON, pretty-print
# jq -c .	✅ весь JSON, компактно
# jq -r '.[] | @json'	✅ каждый элемент массива как JSON-строка
# jq -r '.[] | .id'	✅ id каждого элемента

pipelines-gl() {
  # Прочитать последние pages страниц с пайплайнами

  # order_by=id : Сортировать по ID пайплайна.
  # sort=desc   : В порядке убывания (сначала самые большие ID, то есть самые новые).
  # per_page=20 : Ограничить количество результатов на одной странице до 20 штук .

  local filter=${1:-'.[]'}
  local pages=${2:-10}

  pipelines=${cilog}/pipelines-gl-filter.log
  buffer=${cilog}/tmp/buffer.log
  header=${cilog}/tmp/header.log
  per_page=20

  rm -f ${pipelines}
  mkdir -p ${cilog}/tmp

  page=1
  while (( ( page - 1 ) < pages )); do
    echo -n "Request of page : ${page} with per_page : ${per_page} ... "
    for attempt in {1..10}; do
      # Выполняем запрос и сохраняем заголовок и фильтр в файл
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
        cat ${buffer} >> ${pipelines}
        page=${next_page}
        break
      fi
    done
    echo "number of attempts to request : ${attempt}"
    # Если страница пустая или 0, цикл завершится
    [ -z "$page" ] && page=0
  done
  echo "pipelines-gl -> ${pipelines}"
}



