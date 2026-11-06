

## prepared_xacts
Была задача - https://jira.postgrespro.ru/browse/PGPRO-16485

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



