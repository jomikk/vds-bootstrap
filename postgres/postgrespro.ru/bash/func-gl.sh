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
    (( page > pages || page == 0 )) && break
  done
  echo "pipelines-gl : ${page} pages (0 is all) -> ${pipelines}"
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
  local pages=${3:-10}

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

      # Извлекаем номер следующей страницы (если заголовка нет, будет пусто)
      next_page=$(sed -n 's/^[Xx]-[Nn]ext-[Pp]age: *\([0-9]\+\).*/\1/p' ${header})
      # Если файл существует и его размер > 0
      if [ -s ${header} ]; then
        cat ${buffer} >> ${jobs}
        page=${next_page}
        break
      fi
    done
    echo "number of attempts to request : ${attempt}"
    # Если страница пустая или 0, цикл завершится
    [ -z "$page" ] && page=0
    (( page > pages || page == 0 )) && break
  done
  # echo "jobs-gl : ${page} pages (0 is all) -> ${jobs}"
}


