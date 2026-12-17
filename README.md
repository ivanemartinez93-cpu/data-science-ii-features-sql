# Ingeniería de features de comercio electrónico

Consulta analítica para construir variables por usuario antes de un corte temporal. Los datos de prueba son sintéticos. Motor objetivo: DuckDB 1.4.3.

## Ejecución

Con Python 3.11 o superior, instalar `pip install -r requirements.txt` y ejecutar `python test_features.py`. El test crea tablas en memoria, ejecuta `features.sql` y verifica resultados con casos conocidos. Para usar datos propios, crear las tablas `usuarios(usuario_id PRIMARY KEY)` y `pedidos(pedido_id PRIMARY KEY, usuario_id, fecha DATE, importe DECIMAL, estado VARCHAR)`. Cada pedido debe tener un identificador único y referenciar un usuario existente. Solo se incluyen pedidos pagados con fecha e importe no negativo. El corte `as_of` es exclusivo y debe ser el primer día de un mes. Ajustarlo en `features.sql` para otra fecha.

## Variables

- `recency_dias` mide días entre la última compra válida y el corte. Un usuario sin compras recibe NULL y `sin_compras = 1` para distinguir ausencia de historial de compra reciente.
- `frequency_pedidos` cuenta pedidos distintos hasta el corte. `monetary_total` suma su importe acumulado. Ambos valen cero sin compras.
- `gasto_ultimo_mes` y `gasto_mes_anterior` comparan meses calendario completos. `LAG` recupera el mes anterior de cada usuario.
- `promedio_3_meses_previos` promedia los tres meses anteriores al último, incluyendo meses sin compras con cero. `trend_delta` resta ese promedio al gasto del último mes. `ROW_NUMBER` selecciona la última fila mensual por usuario.

Recencia, frecuencia y gasto pueden aportar señales de abandono. Una caída de gasto puede indicar menor actividad. Son variables candidatas, sin validación predictiva en datos reales. El corte evita incorporar pedidos posteriores. Para entrenar un modelo de churn, definir además una ventana futura de etiqueta y una separación temporal de entrenamiento y evaluación.
