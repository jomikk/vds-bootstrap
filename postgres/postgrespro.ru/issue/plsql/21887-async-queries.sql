SET jit = on;
SET jit_above_cost = 0;
SET jit_inline_above_cost = 0;
SET jit_optimize_above_cost = 0;

-- Асинхронное сканирование всех 32 шардов с агрегацией и распаковкой композитного типа (meta).*
SELECT shard_key, (meta).version, count(*), sum(amount)
FROM async_events
WHERE event_id BETWEEN 100 AND 2500
GROUP BY shard_key, (meta).version;

-- Асинхронный скан с возвратом whole-row (проверка TupleDesc и версионирования атрибутов)
SELECT p FROM async_events p WHERE event_id = 42 LIMIT 10;