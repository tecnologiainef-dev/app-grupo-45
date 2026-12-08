// =====================================================================
// comun.js — código que comparten todas las páginas.
// Se carga DESPUÉS de supabase-js (CDN) y ANTES del código de cada página:
//   <script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
//   <script src="js/comun.js"></script>
// =====================================================================

// ---------------------------------------------------------------------
// 1. Conexión con Supabase (el único sitio donde están la URL y la clave)
// La publishable key es pública: la seguridad la ponen las políticas RLS.
// ---------------------------------------------------------------------
const SUPABASE_URL = 'https://nncbopqhqbxvyicclxpn.supabase.co';
const SUPABASE_KEY = 'sb_publishable_b4qecmsxCXWYXQhqulTwxA_Cj9Qb1q4';
const cliente = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);

// ---------------------------------------------------------------------
// 2. Listas cerradas (las mismas que en 006_listas_cerradas.sql)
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

// ---------------------------------------------------------------------
// 3. Ayudas para pintar la página
// ---------------------------------------------------------------------

// Crea un elemento HTML. Ejemplo: el('td', { className: 'numero' }, '7.5')
// Los textos se añaden como TEXTO (nunca como HTML): así nadie puede
// colar código en la página con un nombre o un rival (ataque XSS).
function el(etiqueta, propiedades = {}, ...hijos) {
  const elemento = document.createElement(etiqueta);
  Object.assign(elemento, propiedades);
  for (const hijo of hijos) {
    if (hijo === null || hijo === undefined) continue;
    elemento.append(hijo instanceof Node ? hijo : String(hijo));
  }
  return elemento;
}

// Escribe un mensaje en el elemento con ese id (en rojo si es un error).
function mostrarMensaje(id, texto, esError = false) {
  const p = document.getElementById(id);
  p.textContent = texto;
  p.classList.toggle('error', esError);
}

// Traduce los errores más habituales de la base de datos a algo entendible.
function textoError(error) {
  const textos = {
    '23505': 'Ese dato ya existe.',
    '23503': 'No se puede: hay otros datos que dependen de este (p. ej. acciones registradas).',
    '23514': 'Algún valor no es válido (fuera de la lista o del rango permitido).',
    '42501': 'No tienes permiso para hacer esto.',
  };
  return textos[error.code] || 'Error: ' + error.message;
}

// Formatea el minuto de una acción: 45 y 7 -> "45:07".
function formatearMinuto(minuto, segundo) {
  return minuto + ':' + String(segundo).padStart(2, '0');
}

// Puntos con signo: 1.5 -> "+1.5", -2 -> "-2".
function formatearPuntos(puntos) {
  const n = Number(puntos);
  return (n > 0 ? '+' : '') + n;
}

// ---------------------------------------------------------------------
// 4. Sesión y tipo de cuenta
// ---------------------------------------------------------------------

// Busca quién es la cuenta que ha iniciado sesión.
// Devuelve { tipo: 'entrenador' | 'jugador' | null, persona }.
// (El DNI se lee para trabajar con "dirige", pero NUNCA se enseña.)
async function obtenerPerfil(usuario) {
  const entrenador = await cliente
    .from('entrenador').select('dni, nombre_apellidos')
    .eq('id_usuario', usuario.id).maybeSingle();
  if (entrenador.data) return { tipo: 'entrenador', persona: entrenador.data };

  const jugador = await cliente
    .from('jugador').select('id_jugador, nombre_apellidos')
    .eq('id_usuario', usuario.id).maybeSingle();
  if (jugador.data) return { tipo: 'jugador', persona: jugador.data };

  return { tipo: null, persona: null };
}

// Para las páginas que exigen sesión: si no hay, vuelve al login.
// "soloEntrenador" = además, la cuenta tiene que ser de un entrenador.
async function exigirSesion({ soloEntrenador = false } = {}) {
  const { data } = await cliente.auth.getSession();
  if (!data.session) {
    window.location.href = 'index.html';
    return null;
  }
  const perfil = await obtenerPerfil(data.session.user);
  if (!perfil.tipo || (soloEntrenador && perfil.tipo !== 'entrenador')) {
    window.location.href = 'index.html';
    return null;
  }
  return perfil;
}

async function cerrarSesion() {
  await cliente.auth.signOut();
  window.location.href = 'index.html';
}
