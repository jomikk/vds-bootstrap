
drop table if exists gitlab_pipelines cascade;
drop table if exists gitlab_jobs cascade;

-- таблица для пайплайнов
create table if not exists gitlab_pipelines (
  item          serial,
  id            bigint,
  iid           integer,
  status        text,
  ref           text,
  sha           text,
  created_at    timestamptz,
  loaded_at     timestamptz not null default now()
);

create index if not exists idx_gitlab_pipelines_id      on gitlab_pipelines (id);
create index if not exists idx_gitlab_pipelines_iid     on gitlab_pipelines (iid);
create index if not exists idx_gitlab_pipelines_status  on gitlab_pipelines (status);
create index if not exists idx_gitlab_pipelines_ref     on gitlab_pipelines (ref);
create index if not exists idx_gitlab_pipelines_created on gitlab_pipelines (created_at);

-- таблица для задач
create table if not exists gitlab_jobs (
  item          serial,
  id            bigint,
  pipeline_id   bigint,
  status        text,
  name          text,
  stage         text,
  duration      numeric,
  created_at    timestamptz,
  runner_id     bigint,
  started_at    timestamptz,
  loaded_at     timestamptz not null default now()
);

create index if not exists idx_gitlab_jobs_id       on gitlab_jobs (id);
create index if not exists idx_gitlab_jobs_pipeline on gitlab_jobs (pipeline_id);
create index if not exists idx_gitlab_jobs_status   on gitlab_jobs (status);
create index if not exists idx_gitlab_jobs_stage    on gitlab_jobs (stage);
create index if not exists idx_gitlab_jobs_runner   on gitlab_jobs (runner_id);
create index if not exists idx_gitlab_jobs_started  on gitlab_jobs (started_at);

create index idx_gitlab_jobs_runner_started on gitlab_jobs (runner_id, started_at);


 SELECT gid, transaction, status FROM pg_atomic_group_members WHERE gid = 'g_mixed';

 -- БАГ: команда проходит успешно, фиксируя только половину группы (значение 1), хотя в группе есть failed участник
 COMMIT GROUP IN 'g_mixed';

 -- В таблице появляется только 1 строка вместо 2 (атомарность группы нарушена)
 SELECT * FROM test_tab;