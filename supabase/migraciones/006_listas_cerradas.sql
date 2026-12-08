-- =====================================================================
-- 006_listas_cerradas.sql   (issue #8)
-- "posicion" y "tipo_accion" pasan a elegirse de una lista fija.
-- Las mismas listas, con nombres e iconos, están en public/js/comun.js.
--
-- Una restricción CHECK hace que la base de datos rechace cualquier valor
-- que no esté en la lista. Para añadir uno nuevo hará falta otra migración.
-- =====================================================================

begin;

-- 1. Posiciones ----------------------------------------------------------
-- POR portero · LD lateral derecho · DFC defensa central · LI lateral
-- izquierdo · MCD mediocentro defensivo · MC mediocentro · MCO mediapunta
-- ED extremo derecho · EI extremo izquierdo · DC delantero centro
-- (puede quedar vacía, p. ej. para un suplente sin posición asignada)

alter table participa
  add constraint participa_posicion_check
  check (posicion in ('POR', 'LD', 'DFC', 'LI', 'MCD', 'MC', 'MCO', 'ED', 'EI', 'DC'));

-- 2. Tipos de acción y puntos iniciales ----------------------------------
-- La nota parte de 5 (ver 003_nota.sql). Puntos provisionales: se
-- ajustan desde el panel de Supabase (tabla puntuacion).

-- Antes de esta migración había una fila de prueba "falta"; pasa a
-- llamarse como en la lista. (on update cascade de acciones la sigue.)
update puntuacion set tipo_accion = 'falta_cometida'
 where tipo_accion = 'falta'
   and not exists (select 1 from puntuacion where tipo_accion = 'falta_cometida');

insert into puntuacion (tipo_accion, puntos) values
  ('gol',               1.50),
  ('asistencia',        1.00),
  ('penalti_parado',    1.50),
  ('parada',            0.50),
  ('ocasion_creada',    0.50),
  ('tiro_a_puerta',     0.25),
  ('regate_exitoso',    0.25),
  ('recuperacion',      0.25),
  ('perdida',          -0.25),
  ('falta_cometida',   -0.25),
  ('tarjeta_amarilla', -0.50),
  ('penalti_cometido', -1.00),
  ('penalti_fallado',  -1.00),
  ('gol_en_propia',    -1.50),
  ('tarjeta_roja',     -2.00)
on conflict (tipo_accion) do update set puntos = excluded.puntos;

alter table puntuacion
  add constraint puntuacion_tipo_accion_check
  check (tipo_accion in (
    'gol', 'asistencia', 'penalti_parado', 'parada', 'ocasion_creada',
    'tiro_a_puerta', 'regate_exitoso', 'recuperacion', 'perdida',
    'falta_cometida', 'tarjeta_amarilla', 'penalti_cometido',
    'penalti_fallado', 'gol_en_propia', 'tarjeta_roja'
  ));

commit;
