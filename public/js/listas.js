// =====================================================================
// listas.js — listas cerradas de posiciones y tipos de acción.
// =====================================================================

// ---------------------------------------------------------------------
// Listas cerradas (las mismas que en 006_listas_cerradas.sql)
// En la base de datos se guarda el código; aquí está el nombre que se
// enseña y el icono. Los PUNTOS no están aquí: se leen de la tabla
// "puntuacion", así se pueden cambiar sin tocar el código.
// ---------------------------------------------------------------------
const POSICIONES = {
  POR: 'Portero',
  LD:  'Lateral derecho',
  DFC: 'Defensa central',
  LI:  'Lateral izquierdo',
  MCD: 'Mediocentro defensivo',
  MC:  'Mediocentro',
  MCO: 'Mediapunta',
  ED:  'Extremo derecho',
  EI:  'Extremo izquierdo',
  DC:  'Delantero centro',
};

const ACCIONES = {
  gol:              { nombre: 'Gol',               icono: '⚽' },
  asistencia:       { nombre: 'Asistencia',        icono: '👟' },
  penalti_parado:   { nombre: 'Penalti parado',    icono: '🧤' },
  parada:           { nombre: 'Parada',            icono: '🧤' },
  ocasion_creada:   { nombre: 'Ocasión creada',    icono: '🎯' },
  tiro_a_puerta:    { nombre: 'Tiro a puerta',     icono: '🎯' },
  regate_exitoso:   { nombre: 'Regate',            icono: '💨' },
  recuperacion:     { nombre: 'Recuperación',      icono: '🛡️' },
  perdida:          { nombre: 'Pérdida',           icono: '↩️' },
  falta_cometida:   { nombre: 'Falta cometida',    icono: '⚠️' },
  tarjeta_amarilla: { nombre: 'Tarjeta amarilla',  icono: '🟨' },
  penalti_cometido: { nombre: 'Penalti cometido',  icono: '⚠️' },
  penalti_fallado:  { nombre: 'Penalti fallado',   icono: '❌' },
  gol_en_propia:    { nombre: 'Gol en propia',     icono: '⚽' },
  tarjeta_roja:     { nombre: 'Tarjeta roja',      icono: '🟥' },
};

// Nombre e icono de un tipo de acción (o el código, si no estuviera en la lista).
function nombreAccion(tipo) {
  const a = ACCIONES[tipo];
  return a ? a.icono + ' ' + a.nombre : tipo;
}

