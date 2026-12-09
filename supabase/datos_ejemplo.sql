-- =====================================================================
-- datos_ejemplo.sql   (issue #7)
-- Datos inventados para probar la app: 1 entrenador, 1 equipo,
-- 1 competición, 18 jugadores con dorsal y 2 partidos con alineación
-- y acciones.
--
-- Se puede ejecutar varias veces: primero borra el ejemplo anterior
-- (todo lo que cuelga del equipo "CD Ejemplo") y luego lo crea de nuevo.
-- No toca ningún otro dato. Ejecutar en el SQL Editor de Supabase
-- (requiere 006_listas_cerradas.sql, que crea los tipos de acción, y
-- 007_acceso_publico_e_invitaciones.sql, que crea codigo_invitacion).
--
-- El entrenador de ejemplo recibe un código de invitación al azar: se ve
-- en Table Editor -> entrenador -> codigo_invitacion. Ojo: volver a
-- ejecutar este archivo lo borra y lo crea de nuevo, así que pierde la
-- cuenta enlazada y recibe un código nuevo.
--
-- Notas que salen (5 + puntos, entre 0 y 10):
--   * Partido 1: Diego Torres mete 4 goles y da 1 asistencia -> 12 -> 10.
--   * Partido 2: Pablo Navarro acumula -5.5 puntos            -> -0.5 -> 0.
-- =====================================================================

begin;

do $$
declare
  v_equipo bigint;
  v_comp   bigint;
  v_p1     bigint;
  v_p2     bigint;
  v_j      bigint[] := '{}';   -- id de cada jugador, en el orden de la lista
  v_id     bigint;
  i        int;
  nombres  text[] := array[
    'Álvaro Martín', 'Hugo Sánchez', 'Mario Gómez', 'Iván Ruiz', 'Sergio Díaz',
    'Pablo Navarro', 'Adrián Romero', 'Javier Molina', 'Lucas Herrera', 'Diego Torres',
    'Daniel Ortega', 'Marcos Delgado', 'Raúl Castro', 'Nicolás Vega', 'Rubén Ramos',
    'Óscar Iglesias', 'Bruno Medina', 'Samuel Cano'];
  dorsales int[] := array[1, 2, 4, 5, 3, 6, 8, 10, 7, 9, 11, 13, 15, 16, 14, 17, 18, 19];
begin
  -- 1. Borrar el ejemplo anterior (si existe) -------------------------------
  -- El orden importa por las claves foráneas (ON DELETE RESTRICT).
  delete from partido
   where id_equipo in (select id_equipo from equipo where nombre = 'CD Ejemplo');
  delete from jugador
   where id_jugador in (select pe.id_jugador from pertenece pe
                        join equipo e using (id_equipo) where e.nombre = 'CD Ejemplo');
  delete from equipo      where nombre = 'CD Ejemplo';
  delete from competicion where nombre = 'Liga de Ejemplo';
  delete from entrenador  where dni = '00000000T';

  -- 2. Equipo, competición y entrenador -------------------------------------
  insert into equipo (temporada, categoria_edad, categoria_sexo, nombre)
  values ('2026/27', 'juvenil', 'masculino', 'CD Ejemplo')
  returning id_equipo into v_equipo;

  insert into competicion (nombre, tipo) values ('Liga de Ejemplo', 'liga')
  returning id_competicion into v_comp;

  -- Código de invitación: 8 letras/números al azar (en mayúsculas).
  insert into entrenador (dni, nombre_apellidos, codigo_invitacion)
  values ('00000000T', 'Carlos Ejemplo', upper(substr(md5(random()::text), 1, 8)));
  insert into dirige (dni, id_equipo, tipo_entrenador) values ('00000000T', v_equipo, 'principal');

  -- 3. Jugadores y plantilla (pertenece, con dorsal) ------------------------
  for i in 1 .. array_length(nombres, 1) loop
    insert into jugador (nombre_apellidos) values (nombres[i]) returning id_jugador into v_id;
    v_j := v_j || v_id;
    insert into pertenece (id_equipo, id_jugador, dorsal) values (v_equipo, v_id, dorsales[i]);
  end loop;

  -- 4. Partido 1: 4-3-3, ganado 4-1 ------------------------------------------
  insert into partido (id_equipo, id_competicion, jornada_fase, fecha, hora, rival,
                       local_o_visitante, goles_marcados, goles_encajados, formacion)
  values (v_equipo, v_comp, 'Jornada 1', '2026-09-13', '11:00', 'UD Rival',
          'local', 4, 1, '4-3-3')
  returning id_partido into v_p1;

  -- titulares (j1..j11) y suplentes (j12..j14)
  insert into participa (id_partido, id_jugador, titularidad, posicion) values
    (v_p1, v_j[1],  true,  'POR'), (v_p1, v_j[2],  true,  'LD'),  (v_p1, v_j[3],  true, 'DFC'),
    (v_p1, v_j[4],  true,  'DFC'), (v_p1, v_j[5],  true,  'LI'),  (v_p1, v_j[6],  true, 'MCD'),
    (v_p1, v_j[7],  true,  'MC'),  (v_p1, v_j[8],  true,  'MC'),  (v_p1, v_j[9],  true, 'ED'),
    (v_p1, v_j[10], true,  'DC'),  (v_p1, v_j[11], true,  'EI'),
    (v_p1, v_j[12], false, 'DFC'), (v_p1, v_j[13], false, 'MC'),  (v_p1, v_j[14], false, 'DC');

  insert into acciones (id_partido, id_jugador, minuto, segundo, tipo_accion) values
    (v_p1, v_j[10],  8, 12, 'gol'),
    (v_p1, v_j[8],   8, 12, 'asistencia'),
    (v_p1, v_j[6],  15, 40, 'recuperacion'),
    (v_p1, v_j[1],  22,  5, 'parada'),
    (v_p1, v_j[10], 31, 50, 'gol'),
    (v_p1, v_j[9],  31, 50, 'asistencia'),
    (v_p1, v_j[4],  38, 20, 'falta_cometida'),
    (v_p1, v_j[4],  38, 25, 'tarjeta_amarilla'),
    (v_p1, v_j[3],  44, 10, 'perdida'),
    (v_p1, v_j[11], 52, 30, 'regate_exitoso'),
    (v_p1, v_j[10], 55,  0, 'gol'),
    (v_p1, v_j[7],  61, 15, 'ocasion_creada'),
    (v_p1, v_j[5],  67, 45, 'perdida'),
    (v_p1, v_j[14], 79, 30, 'tiro_a_puerta'),
    (v_p1, v_j[10], 84, 10, 'gol'),
    (v_p1, v_j[10], 88,  0, 'asistencia'),
    (v_p1, v_j[2],  90, 30, 'recuperacion');

  -- 5. Partido 2: 4-2-3-1, perdido 0-3 ----------------------------------------
  insert into partido (id_equipo, id_competicion, jornada_fase, fecha, hora, rival,
                       local_o_visitante, goles_marcados, goles_encajados, formacion)
  values (v_equipo, v_comp, 'Jornada 2', '2026-09-20', '12:30', 'Atlético Contrario',
          'visitante', 0, 3, '4-2-3-1')
  returning id_partido into v_p2;

  insert into participa (id_partido, id_jugador, titularidad, posicion) values
    (v_p2, v_j[1],  true,  'POR'), (v_p2, v_j[2],  true,  'LD'),  (v_p2, v_j[3],  true, 'DFC'),
    (v_p2, v_j[12], true,  'DFC'), (v_p2, v_j[5],  true,  'LI'),  (v_p2, v_j[6],  true, 'MCD'),
    (v_p2, v_j[13], true,  'MCD'), (v_p2, v_j[9],  true,  'ED'),  (v_p2, v_j[8],  true, 'MCO'),
    (v_p2, v_j[11], true,  'EI'),  (v_p2, v_j[10], true,  'DC'),
    (v_p2, v_j[15], false, 'MC'),  (v_p2, v_j[16], false, 'ED'),  (v_p2, v_j[17], false, 'DC'),
    (v_p2, v_j[18], false, 'POR');

  insert into acciones (id_partido, id_jugador, minuto, segundo, tipo_accion) values
    (v_p2, v_j[6],  12, 30, 'perdida'),
    (v_p2, v_j[6],  14,  5, 'falta_cometida'),
    (v_p2, v_j[6],  14, 10, 'tarjeta_amarilla'),
    (v_p2, v_j[6],  33, 45, 'penalti_cometido'),
    (v_p2, v_j[6],  40,  0, 'gol_en_propia'),
    (v_p2, v_j[6],  58, 20, 'tarjeta_roja'),
    (v_p2, v_j[1],  20, 15, 'parada'),
    (v_p2, v_j[1],  34, 10, 'penalti_parado'),
    (v_p2, v_j[10], 50,  0, 'penalti_fallado'),
    (v_p2, v_j[8],  63, 40, 'ocasion_creada'),
    (v_p2, v_j[11], 70,  5, 'tiro_a_puerta'),
    (v_p2, v_j[2],  77, 30, 'perdida');
end $$;

commit;
