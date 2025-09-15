-- CREATE SCHEMA adv_25_vtbl_aaknyagnitskiy;

/* 1. БД test. Таблица t_client_credit_history с данными в postgres */
CREATE TABLE adv_25_vtbl_aaknyagnitskiy.t_client_credit_history 
(
    client_id INT,
    credit_id INT,
    tr_date DATE,
    credit_amount NUMERIC(12,2)
);


/* 1. БД test. Таблица t_client_credit_history с данными в postgres. Наполнение данными */
INSERT INTO adv_25_vtbl_aaknyagnitskiy.t_client_credit_history
SELECT
    (1 + trunc(random() * 2200)) ::int8 AS client_id,
    (10000 + trunc(random() * 80000)) ::int8 AS credit_id,
    (DATE '2025-01-01' + (random() * 365)::int)  as tr_date,
    round((random() * 15000 + 1)::numeric, 2) AS credit_amount
FROM generate_series(1,100000) g;


