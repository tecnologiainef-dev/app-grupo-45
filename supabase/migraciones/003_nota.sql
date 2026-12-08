-- =====================================================================
-- 003_nota.sql
-- Nota de cada jugador en cada partido, calculada en el momento.
--
-- Una VISTA es una consulta guardada con nombre: se usa como si fuera
-- una tabla, pero no guarda datos. Cada vez que la app la lee, PostgreSQL
-- recalcula la nota con las acciones que haya en ese momento.
--
-- Fórmula: 5 + suma de los puntos de sus acciones en el partido,
-- limitada entre 0 y 10:
--   * greatest(0, x) -> si x baja de 0, se queda en 0
--   * least(10, x)   -> si x pasa de 10, se queda en 10
-- Un jugador que participa sin ninguna acción tiene un 5.
--
-- Uso desde la app:
--   supabase.from('nota_jugador_partido').select('*').eq('id_partido', 1)
-- =====================================================================

begin;

create view nota_jugador_partido
  with (security_invoker = true)  -- respeta el RLS de las tablas de origen
as
select
  pa.id_partido,
  pa.id_jugador,
  greatest(0, least(10, 5 + coalesce(sum(pu.puntos), 0)))::numeric(4,2) as nota
from participa pa
left join acciones   ac on ac.id_partido = pa.id_partido
                       and ac.id_jugador = pa.id_jugador
left join puntuacion pu on pu.tipo_accion = ac.tipo_accion
group by pa.id_partido, pa.id_jugador;

revoke all    on nota_jugador_partido from anon, authenticated;
grant  select on nota_jugador_partido to authenticated;

commit;
