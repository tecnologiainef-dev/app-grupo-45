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
--   * Con sesión (authenticated): puede LEER todas las tablas.
--   * Nadie puede insertar, modificar ni borrar desde la app todavía.
--     El modelo no dice qué cuenta de usuario es de qué entrenador,
--     así que aún no se puede limitar "solo los entrenadores de este
--     equipo registran acciones". Hasta decidirlo, los datos se meten
--     desde el panel de Supabase.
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

grant select on entrenador, equipo, jugador, competicion, puntuacion,
                dirige, pertenece, partido, participa, acciones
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
