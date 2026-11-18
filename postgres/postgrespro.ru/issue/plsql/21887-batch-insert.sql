INSERT INTO foreign_bulk_insert (id, worker_id, created_at, payload)
SELECT g, :client_id, now(), repeat('payload_data_', 10)
FROM generate_series(1, 1000) g;
