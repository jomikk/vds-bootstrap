CREATE EXTENSION postgres_fdw;

CREATE SERVER loopback FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (host 'localhost', dbname 'postgres', port '5432');

CREATE USER MAPPING FOR CURRENT_USER SERVER loopback;

-- Удаленная таблица для транзакционного стресс-теста
CREATE TABLE remote_accounts (
                                 aid int PRIMARY KEY,
                                 bid int,
                                 abalance int,
                                 filler char(84)
);

INSERT INTO remote_accounts (aid, bid, abalance, filler)
SELECT g, (g % 10) + 1, 0, repeat('x', 84)
FROM generate_series(1, 100000) g;

CREATE FOREIGN TABLE foreign_accounts (
    aid int,
    bid int,
    abalance int,
    filler char(84)
    ) SERVER loopback OPTIONS (table_name 'remote_accounts');

-- Удаленная и внешняя таблицы для теста массовой вставки (batch_size)
CREATE TABLE remote_bulk_insert (
                                    id bigint,
                                    worker_id int,
                                    created_at timestamptz,
                                    payload text
);

CREATE FOREIGN TABLE foreign_bulk_insert (
    id bigint,
    worker_id int,
    created_at timestamptz,
    payload text
    ) SERVER loopback OPTIONS (table_name 'remote_bulk_insert');

ANALYZE remote_accounts;

