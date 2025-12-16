-- Пытаемся восстановить
SELECT pg_repair_page('critical_data'::regclass, 1);
SELECT * FROM critical_data WHERE id = 5;
