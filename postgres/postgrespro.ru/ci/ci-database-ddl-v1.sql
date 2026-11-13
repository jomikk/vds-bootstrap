

-- таблица для пайплайнов
create table if not exists gitlab_pipelines (
                                                id              bigint      primary key,
                                                iid             integer     not null,
                                                status          text        not null,
                                                ref             text        not null,
                                                sha             text        not null,
                                                created_at      timestamptz,
                                                loaded_at       timestamptz not null default now()
);

create index if not exists idx_gitlab_pipelines_status  on gitlab_pipelines (status);
create index if not exists idx_gitlab_pipelines_ref     on gitlab_pipelines (ref);
create index if not exists idx_gitlab_pipelines_created on gitlab_pipelines (created_at);
create unique index if not exists uq_gitlab_pipelines_iid on gitlab_pipelines (iid);

-- таблица для задач
create table if not exists gitlab_jobs (
                                           id              bigint      primary key,
                                           pipeline_id     bigint      references gitlab_pipelines (id) on delete cascade,
                                           status          text        not null,
                                           name            text        not null,
                                           stage           text        not null,
                                           duration        numeric,
                                           created_at      timestamptz,
                                           runner_id       bigint,
                                           started_at      timestamptz,
                                           loaded_at       timestamptz not null default now()
);

create index if not exists idx_gitlab_jobs_pipeline on gitlab_jobs (pipeline_id);
create index if not exists idx_gitlab_jobs_status   on gitlab_jobs (status);
create index if not exists idx_gitlab_jobs_stage    on gitlab_jobs (stage);
create index if not exists idx_gitlab_jobs_runner   on gitlab_jobs (runner_id);