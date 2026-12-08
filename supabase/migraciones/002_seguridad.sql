-- =====================================================================
-- 002_seguridad.sql
-- Row Level Security (RLS) y políticas iniciales.
--
-- Cómo funciona:
--   * La app usa la "publishable key" (pública, va en el navegador).
--     Con ella, Supabase trata las peticiones como el rol "anon" (sin
--     iniciar sesión) o "authenticated" (con sesión iniciada).
--   * Con RLS activado, una tabla NO devuelve ni deja cambiar NINGUNA
--     fila salvo que una política lo permita expresamente.
--   * El panel de Supabase (Table Editor / SQL Editor) no pasa por RLS,
--     así que desde ahí siempre podéis cargar y corregir datos.
--
-- Políticas iniciales (provisionales):
--   * Sin sesión (anon): no ve nada.
--   * Con sesión (authenticated): puede LEER todas las tablas, excepto la
--     columna dni de entrenador, que no se enseña nunca en la app.
--   * Nadie puede insertar, modificar ni borrar desde la app: no hay
--     diferencia entre usuarios entrenadores y jugadores, así que los
--     datos se meten desde el panel de Supabase.
-- =====================================================================

begin;

-- 1. Activar RLS en todas las tablas --------------------------------

alter table entrenador  enable row level security;
alter table equipo      enable row level security;
alter table jugador     enable row level security;
alter table competicion enable row level security;
alter table puntuacion  enable row level security;
alter table dirige      enable row level security;
alter table pertenece   enable row level security;
alter table partido     enable row level security;
alter table participa   enable row level security;
alter table acciones    enable row level security;

-- 2. Permisos de tabla (GRANT) ----------------------------------------
-- RLS decide QUÉ FILAS; GRANT decide QUÉ OPERACIONES puede intentar
-- cada rol. Dejamos solo lectura para usuarios con sesión y nada para
-- anon, así una política olvidada no puede abrir escritura por error.

revoke all on entrenador, equipo, jugador, competicion, puntuacion,
              dirige, pertenece, partido, participa, acciones
  from anon, authenticated;

grant select on equipo, jugador, competicion, puntuacion,
                dirige, pertenece, partido, participa, acciones
  to authenticated;

-- El DNI del entrenador no se enseña en la app: de "entrenador" solo se
-- pueden leer estas columnas (permiso por columna). Ojo: por eso en la app
-- hay que pedir las columnas por su nombre, no con "*":
--   supabase.from('entrenador').select('id_entrenador, nombre_apellidos, imagen')
grant select (id_entrenador, nombre_apellidos, imagen) on entrenador
  to authenticated;

-- 3. Políticas de lectura -----------------------------------------------
-- "using (true)" = todas las filas. Solo para el rol authenticated.

create policy "Usuarios con sesión leen entrenadores"
  on entrenador  for select to authenticated using (true);

create policy "Usuarios con sesión leen equipos"
  on equipo      for select to authenticated using (true);

create policy "Usuarios con sesión leen jugadores"
  on jugador     for select to authenticated using (true);

create policy "Usuarios con sesión leen competiciones"
  on competicion for select to authenticated using (true);

create policy "Usuarios con sesión leen la tabla de puntuaciones"
  on puntuacion  for select to authenticated using (true);

create policy "Usuarios con sesión leen quién dirige cada equipo"
  on dirige      for select to authenticated using (true);

create policy "Usuarios con sesión leen las plantillas"
  on pertenece   for select to authenticated using (true);

create policy "Usuarios con sesión leen partidos"
  on partido     for select to authenticated using (true);

create policy "Usuarios con sesión leen alineaciones"
  on participa   for select to authenticated using (true);

create policy "Usuarios con sesión leen acciones"
  on acciones    for select to authenticated using (true);

commit;
