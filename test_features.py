from pathlib import Path
import duckdb

con = duckdb.connect(':memory:')
con.execute('CREATE TABLE usuarios(usuario_id INTEGER PRIMARY KEY)')
con.execute('''CREATE TABLE pedidos(pedido_id INTEGER PRIMARY KEY,
    usuario_id INTEGER NOT NULL, fecha DATE, importe DECIMAL(12,2), estado VARCHAR)''')
con.execute('INSERT INTO usuarios VALUES (1), (2), (3)')
con.execute("""INSERT INTO pedidos VALUES
    (1, 1, '2026-01-10', 30, 'pagado'), (2, 1, '2026-03-12', 60, 'pagado'),
    (3, 1, '2026-04-20', 90, 'pagado'), (4, 1, '2026-05-02', 999, 'pagado'),
    (5, 2, '2026-04-10', 10, 'cancelado'), (6, 3, '2025-12-01', 12, 'pagado')""")
cur = con.execute(Path(__file__).with_name('features.sql').read_text(encoding='utf-8'))
rows = cur.fetchall()
assert len(rows) == 3 and len({r[0] for r in rows}) == 3
assert rows[0] == (1, 11, 3, 180, 0, 90, 60, 30, 60), rows[0]
assert rows[1] == (2, None, 0, 0, 1, 0, 0, 0, 0), rows[1]
assert rows[2][2:6] == (1, 12, 0, 0), rows[2]
print('OK: 3 usuarios, RFM, ventanas, inactividad y exclusión de pedidos futuros/cancelados')
