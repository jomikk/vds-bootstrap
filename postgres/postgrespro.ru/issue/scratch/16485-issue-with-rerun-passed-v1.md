
# Задачи PGPRO с текстом в описании - "Повторный прогон прошел." за последний год.

JQL: `project = PGPRO AND description ~ "Повторный прогон прошел" AND created >= -365d`

Найдено: 57 (PGPRO-20325 встречается дважды с разными статусами)

Составлено: 2026-12-01 (в рамках задачи PGPRO-16485)

Номер задачи — ссылка на страницу в Jira.

| Номер | Статус | Название задачи |
|---|---|---|
| [PGPRO-22113](https://jira.postgrespro.ru/browse/PGPRO-22113) | Сделать | invalid attribute number в src/test/modules/test_temp_memory_catalog/t/000_basic.pl |
| [PGPRO-22022](https://jira.postgrespro.ru/browse/PGPRO-22022) | Backlog | Регрессионный тест regress_cluster упал в тесте src/test/modules/test_temp_memory_catalog/t/000_basic.pl в CI |
| [PGPRO-22020](https://jira.postgrespro.ru/browse/PGPRO-22020) | Backlog | Тест src/test/modules/test_autovacuum/t/001_parallel_autovacuum.pl упал в CI |
| [PGPRO-21997](https://jira.postgrespro.ru/browse/PGPRO-21997) | New | Тест contrib/mmts/t/001_regress.pl упал в CI |
| [PGPRO-21962](https://jira.postgrespro.ru/browse/PGPRO-21962) | New | Регрессионный тест stats упал в contrib/mmts/t/001_regress.pl в CI |
| [PGPRO-21820](https://jira.postgrespro.ru/browse/PGPRO-21820) | Backlog | Тест contrib/pgpro_rp/t/005_limits.pl упал в CI |
| [PGPRO-21815](https://jira.postgrespro.ru/browse/PGPRO-21815) | Сделать | Тест contrib/pgpro_bindump/t/002_cfs.pl упал в CI |
| [PGPRO-21519](https://jira.postgrespro.ru/browse/PGPRO-21519) | Закрыт | Регрессионный тест conversion упал в CI |
| [PGPRO-21380](https://jira.postgrespro.ru/browse/PGPRO-21380) | Backlog | FATAL: terminating connection due to unexpected postmaster exit в тестах в CI |
| [PGPRO-21379](https://jira.postgrespro.ru/browse/PGPRO-21379) | New | recovery stopping at backup end at time not found in standby node's log at src/test/recovery/t/003_recovery_targets.pl в CI |
| [PGPRO-21378](https://jira.postgrespro.ru/browse/PGPRO-21378) | Backlog | IPC::Run: timeout on timer в src/test/modules/test_checksums/t/001_basic.pl в CI |
| [PGPRO-21377](https://jira.postgrespro.ru/browse/PGPRO-21377) | Backlog | Тест contrib/pgpro_txstat/sql/pgpro_txstat.sql упал в CI |
| [PGPRO-21374](https://jira.postgrespro.ru/browse/PGPRO-21374) | Backlog | IPC::Run died with ack Broken pipe в CI |
| [PGPRO-21351](https://jira.postgrespro.ru/browse/PGPRO-21351) | Backlog | Bail out!  pg_ctl start failed в CI |
| [PGPRO-21290](https://jira.postgrespro.ru/browse/PGPRO-21290) | Backlog | Failed test 'UPDATE modified 3 blocks' в src/bin/pg_walsummary/t/002_blocks.pl в CI |
| [PGPRO-21233](https://jira.postgrespro.ru/browse/PGPRO-21233) | Сделать | Регрессионный тест orunion периодически падает в CI, часть 3 |
| [PGPRO-21057](https://jira.postgrespro.ru/browse/PGPRO-21057) | Готово | Тест contrib/pg_proaudit/t/005_ddllog.pl упал в CI |
| [PGPRO-20851](https://jira.postgrespro.ru/browse/PGPRO-20851) | New | FATAL:  lock file "/tmp/.s.PGSQL.*.lock" already exists в минимальных тестах BiHA |
| [PGPRO-20849](https://jira.postgrespro.ru/browse/PGPRO-20849) | Готово | isolationtester: canceling step await_drop after ... seconds в src/test/modules/injection_points/specs/ri_fastpath_reindex.spec |
| [PGPRO-20847](https://jira.postgrespro.ru/browse/PGPRO-20847) | New | В проверке мердж реквестов проверять коммиты джобы относительно целевой ветки |
| [PGPRO-20547](https://jira.postgrespro.ru/browse/PGPRO-20547) | Backlog | timed out waiting for catchup at t/027_stream_regress.pl в CI |
| [PGPRO-20502](https://jira.postgrespro.ru/browse/PGPRO-20502) | Готово | die: WAIT FOR LSN 'standby_replay' to '...' returned 'timeout' в check-xlog-parallel-apply в src/test/recovery |
| [PGPRO-20499](https://jira.postgrespro.ru/browse/PGPRO-20499) | New | server socket creation failed в минимальных тестах BiHA |
| [PGPRO-20486](https://jira.postgrespro.ru/browse/PGPRO-20486) | Сделать | TAP тесты contrib/proxima упали в CI |
| [PGPRO-20326](https://jira.postgrespro.ru/browse/PGPRO-20326) | Сделать | В CI упал тест 001_multi_segment_repl.pl |
| [PGPRO-20325](https://jira.postgrespro.ru/browse/PGPRO-20325) | Backlog | poll_query_until timed out executing this query в src/test/xid-64/t/008_vacuum.pl |
| [PGPRO-20325](https://jira.postgrespro.ru/browse/PGPRO-20325) | Сделать | В CI упал тест 001_multi_segment_repl.pl |
| [PGPRO-20276](https://jira.postgrespro.ru/browse/PGPRO-20276) | Backlog | Плавающее падение теста src/test/modules/injection_points/specs/index-concurrently-upsert-predicate.spec в CI |
| [PGPRO-20200](https://jira.postgrespro.ru/browse/PGPRO-20200) | Готово | Segmentation fault в heavy тесте src/test/big_values/t/002_big_values_encoding.pl |
| [PGPRO-20190](https://jira.postgrespro.ru/browse/PGPRO-20190) | Закрыт | fatal error: '...' file not found во время параллельной сборки с llvm, часть 2 |
| [PGPRO-19956](https://jira.postgrespro.ru/browse/PGPRO-19956) | Закрыт | Падение теста contrib/biha/t/012_splitbrain.pl в STD после вливания ванилы до 1-го июня |
| [PGPRO-19897](https://jira.postgrespro.ru/browse/PGPRO-19897) | Backlog | Тест src/test/isolation/specs/atx-iso-4.spec упал в CI |
| [PGPRO-19894](https://jira.postgrespro.ru/browse/PGPRO-19894) | Backlog | Тест src/bin/pg_test_timing/t/001_basic.pl упал в CI |
| [PGPRO-19771](https://jira.postgrespro.ru/browse/PGPRO-19771) | Need clarification | Плавающее падение с "still waiting for backend with PID ... to accept ProcSignalBarrier" в логах |
| [PGPRO-19697](https://jira.postgrespro.ru/browse/PGPRO-19697) | Backlog | startup process was terminated by exception 0xC0000409 в 1C 15 на Windows |
| [PGPRO-19513](https://jira.postgrespro.ru/browse/PGPRO-19513) | Закрыт | Плавающее падение теста contrib/aqo/t/007_replication.pl в CI |
| [PGPRO-19411](https://jira.postgrespro.ru/browse/PGPRO-19411) | New | Плавающее "ERROR: wait_node_mtm_state: timeout reached" в тестах мультимастера в CI |
| [PGPRO-18914](https://jira.postgrespro.ru/browse/PGPRO-18914) | Закрыт | В CI упал тест 011_autorewind.pl |
| [PGPRO-18901](https://jira.postgrespro.ru/browse/PGPRO-18901) | Backlog | В CI упал тест 048_vacuum_horizon_floor.pl |
| [PGPRO-18768](https://jira.postgrespro.ru/browse/PGPRO-18768) | Готово | Proxima: починить параллельную сборку |
| [PGPRO-18745](https://jira.postgrespro.ru/browse/PGPRO-18745) | Backlog | Тест src/test/recovery/t/037_invalid_database.pl упал в CI |
| [PGPRO-18676](https://jira.postgrespro.ru/browse/PGPRO-18676) | Сделать | Тест contrib/aqo/t/007_replication.pl упал в CI postgrespro |
| [PGPRO-18535](https://jira.postgrespro.ru/browse/PGPRO-18535) | Backlog | Плавающее падение теста аудита 001_connections.pl |
| [PGPRO-18360](https://jira.postgrespro.ru/browse/PGPRO-18360) | Backlog | Тест contrib/pg_transfer/t/003_tables_and_types_transfer.pl упал в CI на Windows |
| [PGPRO-17878](https://jira.postgrespro.ru/browse/PGPRO-17878) | Готово | Failed test '... successful authentication(s) and disconnections logged' в contrib/pg_proaudit/t/001_connections.pl |
| [PGPRO-17636](https://jira.postgrespro.ru/browse/PGPRO-17636) | Готово | Тест src/test/recovery/t/018_page_repair_failure.pl периодически падает в CI |
| [PGPRO-17418](https://jira.postgrespro.ru/browse/PGPRO-17418) | Готово | Тест audit_proaudit упал в CI |
| [PGPRO-17084](https://jira.postgrespro.ru/browse/PGPRO-17084) | Need Review | Failed test '\watch, 2 minimum rows: matches' в src/bin/psql/t/001_basic.pl |
| [PGPRO-16544](https://jira.postgrespro.ru/browse/PGPRO-16544) | Закрыт | Failed test 'status: check status with host and port/magic file/magic string: matches' в тестах BiHA |
| [PGPRO-16543](https://jira.postgrespro.ru/browse/PGPRO-16543) | Backlog | pg_ctl stop failed в src/test/crash_info/t/003_crash_info_dir.pl |
| [PGPRO-16542](https://jira.postgrespro.ru/browse/PGPRO-16542) | Готово | Тест contrib/auto_dump/t/001_auto_dump.pl упал в CI |
| [PGPRO-16485](https://jira.postgrespro.ru/browse/PGPRO-16485) | В работе | Регулярные ошибки регрессионных тестов в CI |
| [PGPRO-16469](https://jira.postgrespro.ru/browse/PGPRO-16469) | Готово | directory "/tmp/pgpro_controldata.XXXX" already exists в pgpro_controldata/t/003_compatibility_checks.pl |
| [PGPRO-16461](https://jira.postgrespro.ru/browse/PGPRO-16461) | Backlog | Тест src/test/recovery/t/035_standby_logical_decoding.pl упал в CI |
| [PGPRO-16395](https://jira.postgrespro.ru/browse/PGPRO-16395) | New | ERROR:  [MTM] prepared transaction with identifier "y" does not exist в contrib/mmts/t/002_regressmm.pl |
| [PGPRO-16373](https://jira.postgrespro.ru/browse/PGPRO-16373) | Suspended progress | ERROR:  could not remove directory "..": Directory not empty в src/test/cfs/t/002_freespacemap.pl в Ent 14 на Windows |
| [PGPRO-16300](https://jira.postgrespro.ru/browse/PGPRO-16300) | Готово | Тест src/test/connpool/t/002_connection_info-test.pl упал в CI |

---
*Примечание: комментарий подготовлен и размещен с помощью ИИ [slonik](https://confluence.postgrespro.ru/spaces/ML/pages/402328381).*
