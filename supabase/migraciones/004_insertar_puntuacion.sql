-- =====================================================================
-- 004_insertar_puntuacion.sql
-- Permite que los usuarios con sesión AÑADAN filas a "puntuacion"
-- desde la página (public/index.html).
--
-- Hacen falta dos cosas (ver 002_seguridad.sql):
--   1. GRANT: dar al rol "authenticated" permiso para intentar INSERT.
--   2. POLÍTICA: decirle a RLS qué filas nuevas acepta. "with check (true)"
--      = cualquier fila que cumpla las reglas de la tabla (tipo_accion
--      no repetido, puntos con como mucho 2 decimales y entre -99.99 y 99.99).
--
-- Sigue sin poderse modificar ni borrar desde la app, y quien no tiene
-- sesión sigue sin ver nada.
-- =====================================================================

begin;

grant insert on puntuacion to authenticated;

create policy "Usuarios con sesión añaden puntuaciones"
  on puntuacion for insert to authenticated with check (true);

commit;
