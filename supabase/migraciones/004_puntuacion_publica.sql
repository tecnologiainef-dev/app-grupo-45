-- =====================================================================
-- 004_puntuacion_publica.sql
-- La página (public/index.html) funciona SIN iniciar sesión: cualquiera
-- que la abra puede VER y AÑADIR filas en "puntuacion".
--
-- Sin sesión, Supabase trata las peticiones como el rol "anon".
-- Hacen falta dos cosas (ver 002_seguridad.sql):
--   1. GRANT: permiso para intentar SELECT / INSERT.
--   2. POLÍTICA: decirle a RLS qué filas puede ver o añadir.
--      "using (true)" = todas las filas; "with check (true)" = cualquier
--      fila nueva que cumpla las reglas de la tabla (tipo_accion no
--      repetido, puntos entre -99.99 y 99.99 con 2 decimales como mucho).
--
-- Solo afecta a "puntuacion": el resto de tablas siguen igual (sin
-- sesión no se ven). Nadie puede modificar ni borrar desde la app.
-- Ojo: cualquiera con el enlace puede añadir acciones; se corrigen o
-- borran desde el panel de Supabase.
-- =====================================================================

begin;

grant select, insert on puntuacion to anon;
grant insert         on puntuacion to authenticated;  -- ya podía leer (002)

create policy "Cualquiera lee la tabla de puntuaciones"
  on puntuacion for select to anon using (true);

create policy "Cualquiera añade puntuaciones"
  on puntuacion for insert to anon, authenticated with check (true);

commit;
