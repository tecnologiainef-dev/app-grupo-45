// =====================================================================
// comun.js — ayudas que usan todas las páginas: pintar, mensajes,
// sesión, menú y equipo elegido. Orden de carga en cada página:
//   supabase-js (CDN) -> js/supabase.js -> js/listas.js -> js/comun.js
// =====================================================================

// ---------------------------------------------------------------------
// 1. Ayudas para pintar la página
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
// 2. Sesión y tipo de cuenta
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

// ---------------------------------------------------------------------
// 3. Menú inferior (igual en todas las páginas con sesión)
// "activa" = archivo de la página actual, para resaltarla.
// El enlace de entrenador solo lo ve un entrenador (y aunque alguien
// abriera la página a mano, RLS no le dejaría guardar nada).
// ---------------------------------------------------------------------
function pintarMenu(perfil, activa) {
  const enlaces = [
    ['index.html', '🏠', 'Inicio'],
    ['partidos.html', '📅', 'Partidos'],
    ['puntuaciones.html', '📋', 'Puntos'],
  ];
  if (perfil.tipo === 'entrenador') enlaces.push(['entrenador.html', '🧑‍🏫', 'Registrar']);

  const salir = el('button', { type: 'button' }, el('span', {}, '🚪'), 'Salir');
  salir.addEventListener('click', cerrarSesion);

  document.body.append(el('nav', { className: 'menu-inferior' },
    ...enlaces.map(([archivo, icono, texto]) =>
      el('a', { href: archivo, className: archivo === activa ? 'activa' : '' }, el('span', {}, icono), texto)),
    salir));
}

// ---------------------------------------------------------------------
// 4. Equipo elegido (el mismo en todas las páginas)
// Entrenador: los equipos que dirige. Jugador: los equipos a los que
// pertenece. El elegido se recuerda en el navegador (localStorage).
// ---------------------------------------------------------------------
async function equiposDelPerfil(perfil) {
  const consulta = perfil.tipo === 'entrenador'
    ? cliente.from('dirige').select('equipo(id_equipo, nombre, temporada)').eq('dni', perfil.persona.dni)
    : cliente.from('pertenece').select('equipo(id_equipo, nombre, temporada)').eq('id_jugador', perfil.persona.id_jugador);
  const { data, error } = await consulta;
  if (error) throw error;
  return data.map((fila) => fila.equipo);
}

// Rellena el desplegable (si hay más de un equipo) y devuelve el id elegido.
// "alCambiar" se llama con el nuevo id cuando el usuario cambia de equipo.
function pintarSelectorEquipo(idSelect, equipos, alCambiar) {
  const select = document.getElementById(idSelect);
  const guardado = Number(localStorage.getItem('equipo'));
  const elegido = equipos.some((e) => e.id_equipo === guardado) ? guardado : equipos[0].id_equipo;

  select.replaceChildren(...equipos.map((e) =>
    el('option', { value: e.id_equipo }, e.nombre + ' (' + e.temporada + ')')));
  select.value = elegido;
  select.parentElement.classList.toggle('oculto', equipos.length < 2);   // con uno solo, no hace falta elegir
  select.addEventListener('change', () => {
    localStorage.setItem('equipo', select.value);
    alCambiar(Number(select.value));
  });
  localStorage.setItem('equipo', elegido);
  return elegido;
}

// Resultado de un partido desde el punto de vista del equipo:
// 'victoria' | 'empate' | 'derrota' | null (aún sin resultado).
function resultadoPartido(p) {
  if (p.goles_marcados === null || p.goles_encajados === null) return null;
  if (p.goles_marcados > p.goles_encajados) return 'victoria';
  if (p.goles_marcados < p.goles_encajados) return 'derrota';
  return 'empate';
}

// Fecha de hoy en formato 'AAAA-MM-DD' (hora local), para comparar con partido.fecha.
function hoy() {
  const d = new Date();
  return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
}

// '2026-09-13' -> 'dom 13 sep 2026'
function formatearFecha(fecha) {
  return new Date(fecha + 'T12:00:00').toLocaleDateString('es-ES',
    { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' });
}
