-- Carga los datos de la API (api/data/items.json) en tu tabla items.
-- Requisito: haber creado antes la tabla items (laboratorio 6, paso de CREATE TABLE).
-- Uso: ./scripts/psql.sh -f sql/cargar-items.sql
\set contenido `cat api/data/items.json`
INSERT INTO items (id, nombre, equipo, estado)
SELECT id, nombre, equipo, estado
FROM json_to_recordset(:'contenido'::json) AS x(id text, nombre text, equipo text, estado text)
ON CONFLICT (id) DO NOTHING;
SELECT count(*) AS filas_en_items FROM items;
