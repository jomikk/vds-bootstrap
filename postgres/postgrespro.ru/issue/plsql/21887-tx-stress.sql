\set aid random(1, 100000)
\set delta random(-5000, 5000)
BEGIN;
-- Принудительный проброс транзакции в удаленный инстанс (REPEATABLE READ)
SELECT abalance FROM foreign_accounts WHERE aid = :aid;
UPDATE foreign_accounts SET abalance = abalance + :delta WHERE aid = :aid;
-- Проверка распаковки кортежей (deforming) при агрегации
SELECT count(*), avg(abalance) FROM foreign_accounts WHERE aid BETWEEN :aid AND :aid + 50;
COMMIT;

