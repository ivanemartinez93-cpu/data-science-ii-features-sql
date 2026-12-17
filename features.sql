-- DuckDB. as_of es el límite exclusivo del período observado.
WITH parametros AS (
    SELECT DATE '2026-05-01' AS as_of
), meses AS (
    SELECT CAST(mes AS DATE) AS mes
    FROM parametros,
    LATERAL generate_series(as_of - INTERVAL 4 MONTH, as_of - INTERVAL 1 MONTH,
                            INTERVAL 1 MONTH) AS calendario(mes)
), pedidos_validos AS (
    SELECT p.pedido_id, p.usuario_id, CAST(p.fecha AS DATE) AS fecha, p.importe
    FROM pedidos AS p CROSS JOIN parametros AS cfg
    WHERE p.estado = 'pagado' AND p.fecha < cfg.as_of
      AND p.fecha IS NOT NULL AND p.importe >= 0
), rfm AS (
    SELECT usuario_id, MAX(fecha) AS ultima_compra,
           COUNT(DISTINCT pedido_id) AS frecuencia,
           SUM(importe) AS monetario
    FROM pedidos_validos GROUP BY usuario_id
), mensual AS (
    SELECT u.usuario_id, m.mes, COALESCE(SUM(p.importe), 0) AS gasto_mes
    FROM usuarios AS u CROSS JOIN meses AS m
    LEFT JOIN pedidos_validos AS p ON p.usuario_id = u.usuario_id
      AND p.fecha >= m.mes AND p.fecha < m.mes + INTERVAL 1 MONTH
    GROUP BY u.usuario_id, m.mes
), ventanas AS (
    SELECT usuario_id, mes, gasto_mes,
           LAG(gasto_mes) OVER (PARTITION BY usuario_id ORDER BY mes) AS gasto_mes_anterior,
           AVG(gasto_mes) OVER (
               PARTITION BY usuario_id ORDER BY mes
               ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
           ) AS promedio_previo,
           ROW_NUMBER() OVER (PARTITION BY usuario_id ORDER BY mes DESC) AS posicion
    FROM mensual
)
SELECT u.usuario_id,
       CASE WHEN r.ultima_compra IS NOT NULL
            THEN date_diff('day', r.ultima_compra, cfg.as_of) END AS recency_dias,
       COALESCE(r.frecuencia, 0) AS frequency_pedidos,
       COALESCE(r.monetario, 0) AS monetary_total,
       CASE WHEN r.ultima_compra IS NULL THEN 1 ELSE 0 END AS sin_compras,
       v.gasto_mes AS gasto_ultimo_mes,
       COALESCE(v.gasto_mes_anterior, 0) AS gasto_mes_anterior,
       COALESCE(v.promedio_previo, 0) AS promedio_3_meses_previos,
       v.gasto_mes - COALESCE(v.promedio_previo, 0) AS trend_delta
FROM usuarios AS u CROSS JOIN parametros AS cfg
JOIN ventanas AS v ON v.usuario_id = u.usuario_id AND v.posicion = 1
LEFT JOIN rfm AS r ON r.usuario_id = u.usuario_id
ORDER BY u.usuario_id;
