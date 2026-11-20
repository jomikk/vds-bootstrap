
drop table if exists gitlab_failed_collaborating_jobs;

-- Неудачные попытки (ошибки) совместной работы джоб CI.
create table if not exists gitlab_failed_collaborating_jobs(
  item                        serial,
  failed_job_id               bigint not null,
  failed_pipeline_id          bigint,
  failed_job_name             text,
  runner_id                   bigint not null,
  started_at                  timestamptz not null,
  duration_section            numeric(10, 1),
  concurrent_neighbors_count  bigint not null,
  neighbor_job_ids            bigint[] not null,
  neighbor_pipeline_ids       bigint[] not null,
  total_overlap_sec           numeric(12, 1),
  analyzed_at                 timestamptz not null default now()
);

-- Индексы для быстрого поиска по раннеру, пайплайну и времени запуска
create index if not exists idx_gitlab_failed_collaborating_jobs_id
          on gitlab_failed_collaborating_jobs (failed_job_id);
create index if not exists idx_gitlab_failed_collaborating_jobs_pipeline
          on gitlab_failed_collaborating_jobs (failed_pipeline_id);
create index if not exists idx_gitlab_failed_collaborating_jobs_runner
          on gitlab_failed_collaborating_jobs (runner_id);
create index if not exists idx_gitlab_failed_collaborating_jobs_started
          on gitlab_failed_collaborating_jobs (started_at);

-- GIN-индекс для быстрого поиска конкретной соседней джобы внутри массива neighbor_job_ids
create index if not exists idx_gitlab_failed_collaborating_jobs_neighbors
          on gitlab_failed_collaborating_jobs using gin (neighbor_job_ids);

create index if not exists idx_gitlab_failed_collaborating_jobs_neighbors_pipeline
          on gitlab_failed_collaborating_jobs using gin (neighbor_pipeline_ids);


/*
1. Детальный поиск упавших джоб с информацией о «соседях»

Находим каждую упавшую задачу (status = 'failed'), вычисляем,
сколько других задач работало на том же runner_id в этот же отрезок времени,
и возвращает их ID, имена и длительность пересечения в секундах.

Сумма по аттрибуту - duration_section, дает суммарное машинное время потраченное на ошибочные тесты
за некоторый период. В текущей sum(duration_section) = 24397327.0 === 282 машино дней.
*/
with job_intervals as (
    select
        id,
        pipeline_id,
        status,
        name,
        stage,
        runner_id,
        duration,
        started_at,
        started_at + (coalesce(duration, 0) * interval '1 second') as finished_at
    from gitlab_jobs
    where started_at is not null
      and runner_id is not null
      and duration > 0
)
insert into gitlab_failed_collaborating_jobs(failed_job_id,
                                             failed_pipeline_id,
                                             failed_job_name,
                                             runner_id,
                                             started_at,
                                             duration_section,
                                             concurrent_neighbors_count,
                                             neighbor_job_ids,
                                             neighbor_pipeline_ids,
                                             total_overlap_sec)
select
    f.id as failed_job_id,
    f.pipeline_id as failed_pipeline_id,
    f.name as failed_job_name,
    f.runner_id,
    f.started_at,
    round(f.duration, 1) as duration_section,
    count(n.id) as concurrent_neighbors_count,
    array_agg(n.id order by n.started_at) as neighbor_job_ids,
    array_agg(n.pipeline_id order by n.started_at) as neighbor_pipeline_ids,
    round(
            sum(
                    extract(epoch from (
                        least(f.finished_at, n.finished_at) - greatest(f.started_at, n.started_at)
                        ))
            )::numeric,
            1
    ) as total_overlap_sec
from job_intervals f
         join job_intervals n
              on f.runner_id = n.runner_id
                  and f.id <> n.id
                  -- условие пересечения двух временных интервалов:
                  and f.started_at < n.finished_at
                  and f.finished_at > n.started_at
where f.status = 'failed'
group by f.id, f.pipeline_id, f.name, f.runner_id, f.started_at, f.duration
order by f.runner_id, f.started_at desc;




CHECKPOINT;
