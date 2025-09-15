/* Задания 4.1 (п.1 и п.3) */
CREATE SCHEMA IF NOT EXISTS lessons;

/* 1. Таблица с секционированием по месяцу.  Индексов нет. */
CREATE TABLE lessons.t_transactions (
	client_id INT8,
	tr_num INT8,
	tr_date DATE,
	tr_sum INT8,
	card_id INT8
)
DISTRIBUTED BY (client_id)
PARTITION BY RANGE (tr_date) (START (date '2025-01-01') END (date '2026-12-31') EVERY (INTERVAL '1 MONTH'))
;

/* 2. Таблица с индексом по полю client_id */
CREATE TABLE lessons.t_transactions_wt_index (
	client_id INT8,
	tr_num INT8,
	tr_date DATE,
	tr_sum INT8,
	card_id INT8
)
DISTRIBUTED BY (client_id)
PARTITION BY RANGE (tr_date) (START (date '2025-01-01') END (date '2026-12-31') EVERY (INTERVAL '1 MONTH'))
;

/* 3. Вставка данных в таблицы */
INSERT INTO 
--lessons.t_transactions 
lessons.t_transactions_wt_index
(client_id, tr_num, tr_date, tr_sum, card_id)
SELECT
    i AS client_id,
    (FLOOR(RANDOM() * 1000000) + 1)::bigint AS tr_num,
    date '2025-01-01' + (random() * (date '2025-12-31' - date '2025-01-01') + 1)::int AS tr_date,
    (FLOOR(RANDOM() * (10000 - 100 + 1)) + 100)::bigint AS tr_sum,
    (FLOOR(RANDOM() * 3) + 1)::bigint AS curr_id
FROM generate_series(1, 1000000) AS i;



/* 4. Создание индекса*/
CREATE INDEX idx_client ON lessons.t_transactions_wt_index (client_id);


/* 5.  Примените вставку данных в оба объекта и сравните скорость исполнения. Объясните разницу во времени.  */
EXPLAIN ANALYZE 
SELECT * FROM lessons.t_transactions;

/*
Результат
Gather Motion 24:1  (slice1; segments: 24)  (cost=0.00..431.00 rows=1 width=36) (actual time=1.050..131.170 rows=1000000 loops=1)
  ->  Sequence  (cost=0.00..431.00 rows=1 width=36) (actual time=0.204..10.300 rows=42028 loops=1)
        ->  Partition Selector for t_transactions (dynamic scan id: 1)  (cost=10.00..100.00 rows=5 width=4) (never executed)
              Partitions selected: 24 (out of 24)
        ->  Dynamic Seq Scan on t_transactions (dynamic scan id: 1)  (cost=0.00..431.00 rows=1 width=36) (actual time=0.178..7.429 rows=42028 loops=1)
              Partitions scanned:  Avg 24.0 (out of 24) x 24 workers.  Max 24 parts (seg0).
Planning time: 9.263 ms
  (slice0)    Executor memory: 127K bytes.
  (slice1)    Executor memory: 596K bytes avg x 24 workers, 596K bytes max (seg0).
Memory used:  128000kB
Optimizer: Pivotal Optimizer (GPORCA)
Execution time: 174.294 ms
*/

EXPLAIN ANALYZE 
SELECT * FROM lessons.t_transactions_wt_index;

/*
Результат из таблицы, где есть индекс
Gather Motion 24:1  (slice1; segments: 24)  (cost=0.00..431.00 rows=1 width=36) (actual time=0.562..128.248 rows=1000000 loops=1)
  ->  Sequence  (cost=0.00..431.00 rows=1 width=36) (actual time=0.215..8.647 rows=42028 loops=1)
        ->  Partition Selector for t_transactions_wt_index (dynamic scan id: 1)  (cost=10.00..100.00 rows=5 width=4) (never executed)
              Partitions selected: 24 (out of 24)
        ->  Dynamic Seq Scan on t_transactions_wt_index (dynamic scan id: 1)  (cost=0.00..431.00 rows=1 width=36) (actual time=0.196..6.062 rows=42028 loops=1)
              Partitions scanned:  Avg 24.0 (out of 24) x 24 workers.  Max 24 parts (seg0).
Planning time: 6.625 ms
  (slice0)    Executor memory: 127K bytes.
  (slice1)    Executor memory: 596K bytes avg x 24 workers, 596K bytes max (seg0).
Memory used:  128000kB
Optimizer: Pivotal Optimizer (GPORCA)
Execution time: 163.404 ms
*/

/* 6. Вывод. Технология MPP может не давать существенного выигрыша, как в SMP. Подходить к использованию индексов нужно очень аккуратно, или вовсе не создавать их, 
  правильно используя ключ распределения, секции. */