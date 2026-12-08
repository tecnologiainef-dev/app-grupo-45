-- =====================================================================
-- 005_usuarios_y_permisos.sql   (issue #6)
-- Login obligatorio y dos tipos de cuenta: jugador y entrenador.
--
-- 1. Columna id_usuario en entrenador y jugador: enlaza a la persona con
--    su cuenta de Supabase Auth (tabla auth.users). Así la base de datos
--    sabe si quien ha iniciado sesión es entrenador, jugador o ninguno.
-- 2. Funciones de ayuda para las políticas (esquema "privado").
-- 3. Lectura: solo usuarios con sesión Y enlazados a un jugador o
--    entrenador. Una cuenta suelta (sin enlazar) no ve nada.
-- 4. Escritura: solo entrenadores, y solo en los equipos que dirigen
--    (tabla dirige): partidos, convocatorias (participa) y acciones.
-- 5. Se deshace 004_puntuacion_publica: sin sesión ya no se ve nada.
-- =====================================================================

begin;

-- 1. Enlace persona <-> cuenta -------------------------------------------
-- unique: una cuenta no puede ser de dos personas.
-- on delete set null: si se borra la cuenta, la persona se queda sin
-- cuenta pero no se borra (ni su historial).

alter table entrenador
  add column id_usuario uuid unique references auth.users (id) on delete set null;

alter table jugador
  add column id_usuario uuid unique references auth.users (id) on delete set null;

-- 2. Funciones de ayuda ---------------------------------------------------
-- auth.uid() = id de la cuenta que ha iniciado sesión (null si no hay).
-- Van en el esquema "privado", que la API de Supabase no publica: la app
-- no puede llamarlas directamente, solo las usan las políticas.
-- "security definer" = se ejecutan con permisos del dueño de las tablas.
-- Hace falta porque consultan entrenador/jugador, que a su vez tienen
-- políticas que llaman a estas funciones (sin esto, bucle infinito).
-- "set search_path = ''" obliga a escribir public.tabla: evita que alguien
-- cuele una tabla con el mismo nombre en otro esquema.

create schema privado;
revoke all on schema privado from public;
grant usage on schema privado to authenticated;

-- ¿La cuenta está enlazada a algún jugador o entrenador?
create function privado.tiene_perfil()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.entrenador where id_usuario = auth.uid())
      or exists (select 1 from public.jugador    where id_usuario = auth.uid());
$$;

-- ¿La cuenta es de un entrenador que dirige este equipo?
create function privado.dirige_equipo(p_id_equipo bigint)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.dirige d
    join public.entrenador e on e.dni = d.dni
    where e.id_usuario = auth.uid()
      and d.id_equipo  = p_id_equipo
  );
$$;

-- ¿La cuenta es de un entrenador que dirige el equipo de este partido?
create function privado.dirige_partido(p_id_partido bigint)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.partido p
    join public.dirige d     on d.id_equipo = p.id_equipo
    join public.entrenador e on e.dni = d.dni
    where p.id_partido = p_id_partido
      and e.id_usuario = auth.uid()
  );
$$;

revoke execute on all functions in schema privado from public, anon;
grant  execute on all functions in schema privado to authenticated;

-- 3. Lectura: solo cuentas enlazadas a un jugador o entrenador -------------
-- Se sustituyen las políticas de 002 ("using (true)") por otras que
-- exigen tener perfil. "(select ...)" hace que se calcule una vez por
-- consulta y no una vez por fila (más rápido).

drop policy "Usuarios con sesión leen entrenadores"              on entrenador;
drop policy "Usuarios con sesión leen equipos"                   on equipo;
drop policy "Usuarios con sesión leen jugadores"                 on jugador;
drop policy "Usuarios con sesión leen competiciones"             on competicion;
drop policy "Usuarios con sesión leen la tabla de puntuaciones"  on puntuacion;
drop policy "Usuarios con sesión leen quién dirige cada equipo"  on dirige;
drop policy "Usuarios con sesión leen las plantillas"            on pertenece;
drop policy "Usuarios con sesión leen partidos"                  on partido;
drop policy "Usuarios con sesión leen alineaciones"              on participa;
drop policy "Usuarios con sesión leen acciones"                  on acciones;

create policy "Jugadores y entrenadores leen entrenadores"
  on entrenador  for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen equipos"
  on equipo      for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen jugadores"
  on jugador     for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen competiciones"
  on competicion for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen la tabla de puntuaciones"
  on puntuacion  for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen quién dirige cada equipo"
  on dirige      for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen las plantillas"
  on pertenece   for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen partidos"
  on partido     for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen alineaciones"
  on participa   for select to authenticated using ((select privado.tiene_perfil()));
create policy "Jugadores y entrenadores leen acciones"
  on acciones    for select to authenticated using ((select privado.tiene_perfil()));

-- 4. Escritura: solo entrenadores en sus equipos ---------------------------
-- using      = qué filas EXISTENTES puede tocar (modificar / borrar).
-- with check = cómo tiene que quedar la fila NUEVA o modificada.
-- Con los dos, un entrenador tampoco puede "mover" un partido a otro equipo.

grant insert, update         on partido   to authenticated;
grant insert, update, delete on participa to authenticated;
grant insert, delete         on acciones  to authenticated;

create policy "Entrenadores crean partidos de sus equipos"
  on partido for insert to authenticated
  with check (privado.dirige_equipo(id_equipo));
create policy "Entrenadores modifican partidos de sus equipos"
  on partido for update to authenticated
  using (privado.dirige_equipo(id_equipo))
  with check (privado.dirige_equipo(id_equipo));

create policy "Entrenadores convocan en partidos de sus equipos"
  on participa for insert to authenticated
  with check (privado.dirige_partido(id_partido));
create policy "Entrenadores modifican convocatorias de sus equipos"
  on participa for update to authenticated
  using (privado.dirige_partido(id_partido))
  with check (privado.dirige_partido(id_partido));
create policy "Entrenadores quitan convocados de sus equipos"
  on participa for delete to authenticated
  using (privado.dirige_partido(id_partido));

create policy "Entrenadores registran acciones de sus equipos"
  on acciones for insert to authenticated
  with check (privado.dirige_partido(id_partido));
create policy "Entrenadores borran acciones de sus equipos"
  on acciones for delete to authenticated
  using (privado.dirige_partido(id_partido));

-- 5. Deshacer 004_puntuacion_publica ----------------------------------------
-- Los puntos de cada acción se cambian desde el panel de Supabase.

drop policy "Cualquiera lee la tabla de puntuaciones" on puntuacion;
drop policy "Cualquiera añade puntuaciones"           on puntuacion;
revoke select, insert on puntuacion from anon;
revoke insert         on puntuacion from authenticated;

commit;
