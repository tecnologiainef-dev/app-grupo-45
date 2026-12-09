-- =====================================================================
-- 007_acceso_publico_e_invitaciones.sql
-- 1. La app se puede usar SIN iniciar sesión: todo se puede leer.
-- 2. Solo los entrenadores inician sesión, para registrar partidos.
-- 3. Los jugadores ya no tienen cuenta: se quita jugador.id_usuario.
-- 4. Registro con código de invitación: cada entrenador tiene un código
--    secreto; al registrarse con él, su cuenta queda enlazada sola.
-- 5. El DNI no se publica: sin sesión no se puede leer ni en
--    "entrenador" ni en "dirige". El nombre de los entrenadores de un
--    equipo se obtiene con la función entrenadores_equipo().
-- =====================================================================

begin;

-- 1. Quitar las políticas de lectura de la 005 (dependen de tiene_perfil,
--    que usa jugador.id_usuario) -------------------------------------------
drop policy "Jugadores y entrenadores leen entrenadores"             on entrenador;
drop policy "Jugadores y entrenadores leen equipos"                  on equipo;
drop policy "Jugadores y entrenadores leen jugadores"                on jugador;
drop policy "Jugadores y entrenadores leen competiciones"            on competicion;
drop policy "Jugadores y entrenadores leen la tabla de puntuaciones" on puntuacion;
drop policy "Jugadores y entrenadores leen quién dirige cada equipo" on dirige;
drop policy "Jugadores y entrenadores leen las plantillas"           on pertenece;
drop policy "Jugadores y entrenadores leen partidos"                 on partido;
drop policy "Jugadores y entrenadores leen alineaciones"             on participa;
drop policy "Jugadores y entrenadores leen acciones"                 on acciones;
drop function privado.tiene_perfil();

-- 2. Los jugadores ya no tienen cuenta -------------------------------------
alter table jugador drop column id_usuario;

-- 3. Código de invitación de cada entrenador -------------------------------
-- unique: no puede haber dos iguales. Se borra (null) al usarlo.
alter table entrenador add column codigo_invitacion text unique;

-- ¿La cuenta que ha iniciado sesión es de un entrenador?
create function privado.es_entrenador()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.entrenador where id_usuario = auth.uid());
$$;
revoke execute on function privado.es_entrenador() from public, anon;
grant  execute on function privado.es_entrenador() to authenticated;

-- 4. Lectura pública (con o sin sesión) ------------------------------------
grant usage on schema public to anon;
grant select on equipo, jugador, competicion, puntuacion, pertenece,
                partido, participa, acciones, nota_jugador_partido
  to anon, authenticated;

create policy "Cualquiera lee equipos"        on equipo      for select to anon, authenticated using (true);
create policy "Cualquiera lee jugadores"      on jugador     for select to anon, authenticated using (true);
create policy "Cualquiera lee competiciones"  on competicion for select to anon, authenticated using (true);
create policy "Cualquiera lee puntuaciones"   on puntuacion  for select to anon, authenticated using (true);
create policy "Cualquiera lee plantillas"     on pertenece   for select to anon, authenticated using (true);
create policy "Cualquiera lee partidos"       on partido     for select to anon, authenticated using (true);
create policy "Cualquiera lee alineaciones"   on participa   for select to anon, authenticated using (true);
create policy "Cualquiera lee acciones"       on acciones    for select to anon, authenticated using (true);

-- 5. entrenador y dirige (tienen el DNI): solo entrenadores con sesión ------
-- Permiso por columna: ni siquiera un entrenador puede leer los códigos
-- de invitación de los demás.
revoke select on entrenador from anon, authenticated;
grant  select (dni, nombre_apellidos, imagen, id_usuario) on entrenador to authenticated;
revoke select on dirige from anon;

create policy "Entrenadores leen entrenadores"
  on entrenador for select to authenticated using ((select privado.es_entrenador()));
create policy "Entrenadores leen quién dirige cada equipo"
  on dirige     for select to authenticated using ((select privado.es_entrenador()));

-- Nombre (sin DNI) de los entrenadores de un equipo, para cualquiera.
-- security definer: lee entrenador y dirige aunque quien llama no pueda;
-- solo devuelve las columnas de aquí abajo.
create function public.entrenadores_equipo(p_id_equipo bigint)
returns table (nombre_apellidos text, imagen text, tipo_entrenador text)
language sql stable security definer set search_path = ''
as $$
  select e.nombre_apellidos, e.imagen, d.tipo_entrenador
  from public.dirige d
  join public.entrenador e on e.dni = d.dni
  where d.id_equipo = p_id_equipo
  order by e.nombre_apellidos;
$$;
revoke execute on function public.entrenadores_equipo(bigint) from public;
grant  execute on function public.entrenadores_equipo(bigint) to anon, authenticated;

-- 6. Canjear el código de invitación ----------------------------------------
-- La llama la página justo después de registrarse (o al iniciar sesión si
-- la cuenta aún no está enlazada). Si el código existe y ese entrenador no
-- tiene cuenta, la enlaza y borra el código (solo sirve una vez).
-- Devuelve true si la cuenta queda enlazada.
create function public.canjear_codigo(p_codigo text)
returns boolean language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then
    return false;
  end if;
  if exists (select 1 from public.entrenador where id_usuario = auth.uid()) then
    return true;                              -- ya estaba enlazada
  end if;
  update public.entrenador
     set id_usuario = auth.uid(), codigo_invitacion = null
   where codigo_invitacion = upper(trim(p_codigo))
     and id_usuario is null;
  return found;
end;
$$;
revoke execute on function public.canjear_codigo(text) from public, anon;
grant  execute on function public.canjear_codigo(text) to authenticated;

commit;
