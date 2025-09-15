/* 1. Создание внешней таблицы */ 
create EXTENSION pxf;
grant select on PROTOCOL pxf to gpadmin;
grant insert on PROTOCOL pxf to gpadmin;


CREATE EXTERNAL TABLE lessons.t_client_credit_history (
    client_id INT,
    credit_id INT,
    tr_date DATE,
    credit_amount NUMERIC(12,2)
)
location ('pxf://adv_25_vtbl_aaknyagnitskiy.t_client_credit_history?PROFILE=jdbc')
format 'CUSTOM' (FORMATTER='pxfwritable_import');

/* 2. Выполните запросы с предикатами where и без к таблице к внешней таблице. Используя explain analyze, сравните планы запросов и укажите в ответе разницу. */

EXPLAIN ANALYZE 
SELECT * FROM lessons.t_client_credit_history;

/* Результат
 Gather Motion 24:1  (slice1; segments: 24)  (cost=0.00..481.51 rows=1000000 width=20) (actual time=603.154..21582.137 rows=100000 loops=1)
  ->  External Scan on t_client_credit_history  (cost=0.00..432.15 rows=41667 width=20) (actual time=599.547..21540.494 rows=100000 loops=1)
Planning time: 9.157 ms
  (slice0)    Executor memory: 192K bytes.
  (slice1)    Executor memory: 137K bytes avg x 24 workers, 252K bytes max (seg14).
Memory used:  128000kB
Optimizer: Pivotal Optimizer (GPORCA)
Execution time: 21595.541 ms
 */

EXPLAIN ANALYZE 
SELECT * FROM lessons.t_client_credit_history
WHERE credit_amount > 15000;

/* Результат 2
Gather Motion 24:1  (slice1; segments: 24)  (cost=0.00..453.26 rows=400000 width=20) (actual time=10125.328..10125.329 rows=6 loops=1)
  ->  External Scan on t_client_credit_history  (cost=0.00..434.14 rows=16667 width=20) (actual time=1610.558..10124.686 rows=6 loops=1)
        Filter: (credit_amount > 15000::numeric)
Planning time: 3.508 ms
  (slice0)    Executor memory: 144K bytes.
  (slice1)    Executor memory: 136K bytes avg x 24 workers, 244K bytes max (seg16).
Memory used:  128000kB
Optimizer: Pivotal Optimizer (GPORCA)
Execution time: 10126.558 ms
*/

/* Вывод
Во втором случае фильтр WHERE значительно уменьшил объем данных для обработки, что привело к меньшему времени выполнения.
Параллельная обработка (Gather Motion) используется в обоих случаях.*/

/* 3. Выполните запросы с группировкой и предикатами having к внешней таблице. Используя explain analyze, cравните результаты с предыдущим пунктом. 
  В ответе опишите разницу.  */
EXPLAIN ANALYZE 
SELECT client_id, sum(credit_amount)
FROM lessons.t_client_credit_history
GROUP BY client_id;

/*
Результат
Gather Motion 24:1  (slice2; segments: 24)  (cost=0.00..438.31 rows=1000 width=12) (actual time=11743.394..11746.874 rows=2200 loops=1)
  ->  HashAggregate  (cost=0.00..438.28 rows=42 width=12) (actual time=11736.361..11736.389 rows=105 loops=1)
        Group Key: client_id
        Extra Text: (seg19)  Hash chain length 3.3 avg, 8 max, using 32 of 32 buckets; total 0 expansions.

        ->  Redistribute Motion 24:24  (slice1; segments: 24)  (cost=0.00..438.27 rows=42 width=12) (actual time=11736.226..11736.233 rows=105 loops=1)
              Hash Key: client_id
              ->  Result  (cost=0.00..438.27 rows=42 width=12) (actual time=11731.915..11733.329 rows=2200 loops=1)
                    ->  HashAggregate  (cost=0.00..438.27 rows=42 width=12) (actual time=11731.908..11733.030 rows=2200 loops=1)
                          Group Key: client_id
                          Extra Text: (seg8)   Hash chain length 4.4 avg, 10 max, using 498 of 512 buckets; total 4 expansions.

                          ->  External Scan on t_client_credit_history  (cost=0.00..432.15 rows=41667 width=12) (actual time=208.724..11686.656 rows=100000 loops=1)
Planning time: 10.825 ms
  (slice0)    Executor memory: 208K bytes.
  (slice1)    Executor memory: 217K bytes avg x 24 workers, 1076K bytes max (seg8).
  (slice2)    Executor memory: 200K bytes avg x 24 workers, 200K bytes max (seg0).
Memory used:  128000kB
Optimizer: Pivotal Optimizer (GPORCA)
Execution time: 11763.679 ms
*/



EXPLAIN ANALYZE 
SELECT client_id, sum(credit_amount)
FROM lessons.t_client_credit_history
GROUP BY client_id
HAVING sum(credit_amount) > 15000;

/* Результат
Gather Motion 24:1  (slice2; segments: 24)  (cost=0.00..438.42 rows=400 width=12) (actual time=4321.854..4322.270 rows=2200 loops=1)
  ->  Result  (cost=0.00..438.41 rows=17 width=12) (actual time=4321.131..4321.208 rows=105 loops=1)
        Filter: ((pg_catalog.sum((sum(credit_amount)))) > 15000::numeric)
        ->  HashAggregate  (cost=0.00..438.41 rows=42 width=20) (actual time=4321.113..4321.165 rows=105 loops=1)
              Group Key: client_id
              Extra Text: (seg19)  Hash chain length 3.3 avg, 8 max, using 32 of 32 buckets; total 0 expansions.

              ->  Redistribute Motion 24:24  (slice1; segments: 24)  (cost=0.00..438.41 rows=42 width=20) (actual time=4320.192..4320.927 rows=105 loops=1)
                    Hash Key: client_id
                    ->  Result  (cost=0.00..438.40 rows=42 width=20) (actual time=4317.432..4318.971 rows=2200 loops=1)
                          ->  HashAggregate  (cost=0.00..438.40 rows=42 width=20) (actual time=4317.429..4318.658 rows=2200 loops=1)
                                Group Key: client_id
                                Extra Text: (seg10)  Hash chain length 4.4 avg, 10 max, using 498 of 512 buckets; total 4 expansions.

                                ->  External Scan on t_client_credit_history  (cost=0.00..432.15 rows=41667 width=12) (actual time=477.866..4273.442 rows=100000 loops=1)
Planning time: 4.827 ms
  (slice0)    Executor memory: 208K bytes.
  (slice1)    Executor memory: 217K bytes avg x 24 workers, 1076K bytes max (seg10).
  (slice2)    Executor memory: 240K bytes avg x 24 workers, 240K bytes max (seg0).
Memory used:  128000kB
Optimizer: Pivotal Optimizer (GPORCA)
Execution time: 4323.740 ms 
 */

/* Вывод
Добавление условия фильтрации (SUM(credit_amount)) > 15000 значительно уменьшило объем обрабатываемых данных и ускорило выполнение запроса примерно в три раза.
Однако для внешних таблиц они считаются только после загрузки всех данных с внешнего источника, передача GROUP BY с внешней таблоицей не работает. 
*/