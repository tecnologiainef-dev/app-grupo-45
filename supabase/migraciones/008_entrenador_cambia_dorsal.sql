-- =====================================================================
-- 008_entrenador_cambia_dorsal.sql   (PROPUESTA: pendiente de aprobación)
-- El entrenador puede cambiar el dorsal de los jugadores de los equipos
-- que dirige (tabla pertenece). Solo el dorsal: no puede añadir ni quitar
-- jugadores de la plantilla, ni pasarlos a otro equipo.
-- =====================================================================

begin;

-- Permiso por columna: solo se puede modificar "dorsal".
grant update (dorsal) on pertenece to authenticated;

-- Política: solo en las filas de los equipos que dirige.
-- "using" = qué filas puede tocar; "with check" = cómo deben quedar.
create policy "Entrenadores cambian dorsales en sus equipos"
  on pertenece for update to authenticated
  using ((select privado.dirige_equipo(id_equipo)))
  with check ((select privado.dirige_equipo(id_equipo)));

commit;
