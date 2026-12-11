# App del grupo 45

## Qué es

Aplicación para móvil que permite a los jugadores y entrenadores de un equipo
de fútbol ver el rendimiento de cada jugador en cada partido. Cada jugador
recibe una nota sobre 10 calculada a partir de las acciones que realiza en el
partido: cada acción suma o resta según los puntos que tiene asignados.

## Miembros del grupo

- Martin Navia
- Martin Plaza
- Daniel Nuñez

## Tecnología

- Página estática **HTML/CSS/JS sin compilación**: no hay npm, bundler ni build.
  Los archivos de `public/` se sirven tal cual.
- **supabase-js cargado desde CDN** (etiqueta `<script>`), no instalado con npm.
- Publicada en **Cloudflare Pages** (la configuración está en `wrangler.jsonc`,
  que sirve la carpeta `public/`).
- Base de datos en **Supabase** (PostgreSQL). Las migraciones están en
  `supabase/migraciones/`, numeradas y en orden (`001_...`, `002_...`).

## Proyecto de Supabase

- Proyecto: `app-grupo-45` (plan gratuito, región `eu-central-1`, Fráncfort).
- Project URL: `https://nncbopqhqbxvyicclxpn.supabase.co`
- Publishable key: `sb_publishable_b4qecmsxCXWYXQhqulTwxA_Cj9Qb1q4`

La publishable key es pública por diseño: va en el código de la app y la
seguridad la ponen las políticas RLS. La secret key nunca se anota aquí.

El cliente se crea una sola vez, en `public/js/supabase.js` (variable `cliente`).

Migraciones aplicadas: `001_tablas`, `002_seguridad`, `003_nota`,
`004_puntuacion_publica` (deshecha por la 005), `005_usuarios_y_permisos`,
`006_listas_cerradas`, `007_acceso_publico_e_invitaciones`.

Datos de ejemplo cargados: `supabase/datos_ejemplo.sql` (equipo "CD Ejemplo",
entrenador ficticio con DNI `00000000T`, 18 jugadores, 2 partidos). Se puede
volver a ejecutar en el SQL Editor: borra el ejemplo anterior y lo crea de nuevo
(ojo: el entrenador de ejemplo pierde su cuenta enlazada y recibe un código nuevo).

### Cuentas de entrenador (código de invitación)

Solo los entrenadores tienen cuenta; los jugadores no (ver datos no exige
sesión). Cada entrenador se registra solo, en `acceso.html`, con un código:

1. El administrador pone un código en su fila, en el SQL Editor (o en Table
   Editor → `entrenador` → `codigo_invitacion`):
   ```sql
   update entrenador set codigo_invitacion = upper(substr(md5(random()::text), 1, 8))
   where dni = '00000000T' returning codigo_invitacion;
   ```
2. Se lo da al entrenador en persona (nunca se publica).
3. El entrenador crea su cuenta con email, contraseña y código. La función
   `canjear_codigo` enlaza la cuenta (`entrenador.id_usuario`) y borra el
   código, que sirve una sola vez.

Una cuenta sin código válido puede iniciar sesión, pero no puede registrar
nada; `acceso.html` le pide el código.

Ajustes necesarios en el panel de Supabase (*Authentication*):
- *Sign In / Providers → Allow new users to sign up* = **on**.
- *Sign In / Providers → Email → Confirm email*: si está activado, el
  entrenador recibe un email y debe confirmarlo antes de entrar (el código se
  canjea solo al iniciar sesión por primera vez).
- *URL Configuration → Site URL* y *Redirect URLs*: la dirección de la app en
  Cloudflare (añadir `…/acceso.html`), para que el enlace del email lleve allí.

## Páginas (`public/`)

Todas son públicas (sin iniciar sesión) salvo `entrenador.html`, y tienen el
mismo menú inferior (`pintarMenu`: sin sesión muestra *Entrar*; con sesión de
entrenador, *Registrar* y *Salir*). Cada
página carga, en este orden, supabase-js desde
`https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2`, `js/supabase.js`,
`js/listas.js`, `js/comun.js` y su propio `<script>`; y los estilos de
`css/estilos.css`. El equipo elegido se recuerda entre páginas (localStorage).

| Archivo | Quién | Qué hace |
|---|---|---|
| `index.html` | todos | Inicio: elegir equipo, datos del equipo, entrenadores (sin DNI, con `entrenadores_equipo`), balance V/E/D, último y próximo partido, competiciones |
| `partidos.html` | todos | Partidos del equipo (próximos y jugados), filtro por competición |
| `acceso.html` | entrenadores (menú: Entrar) | Iniciar sesión, crear cuenta con código de invitación, o canjear el código si la cuenta no está enlazada |
| `entrenador.html` | solo entrenador con sesión (menú: Registrar) | Crear/editar partidos de sus equipos, convocatoria, registrar y borrar acciones, notas al momento, tabla de puntos de cada acción (solo lectura) |
| `js/supabase.js` | — | Cliente de Supabase (URL y publishable key) |
| `js/listas.js` | — | Listas de posiciones y acciones (nombre e icono) |
| `js/comun.js` | — | Ayudas (`el`, `mostrarMensaje`, `textoError`, `obtenerPerfil`, `perfilActual`, `exigirEntrenador`, `pintarMenu`, `todosLosEquipos`, `pintarSelectorEquipo`, `resultadoPartido`, `formatearFecha`) |
| `css/estilos.css` | — | Estilos comunes, primero para móvil |

Los textos se pintan siempre con `el(...)` / `textContent`, nunca con `innerHTML`.

## Modelo de datos

Diagrama: `docs/modelo-er.png`. SQL: `supabase/migraciones/001_tablas.sql`.
Nombres en español, en minúsculas y sin tildes.

| Tabla | Clave primaria | Claves foráneas | Qué guarda |
|---|---|---|---|
| `entrenador` | `dni` | `id_usuario` → auth.users | Entrenadores (en las pantallas se muestra el nombre, nunca el DNI), con `codigo_invitacion` (secreto, se borra al usarlo) |
| `equipo` | `id_equipo` | — | Un equipo en una temporada y categoría (`categoria_sexo`: `masculino` o `femenino`) |
| `jugador` | `id_jugador` | — | Jugadores (sin cuenta) |
| `competicion` | `id_competicion` | — | Ligas, copas, amistosos… |
| `puntuacion` | `tipo_accion` | — | Catálogo de acciones y sus puntos (+/−) |
| `dirige` | (`dni`, `id_equipo`) | → entrenador, equipo | N:M entrenador–equipo, con `tipo_entrenador` |
| `pertenece` | (`id_equipo`, `id_jugador`) | → equipo, jugador | N:M equipo–jugador, con `dorsal` (no es único, puede cambiar) |
| `partido` | `id_partido` | → equipo, competicion | Cada partido de un equipo |
| `participa` | (`id_partido`, `id_jugador`) | → partido, jugador | N:M partido–jugador, con `titularidad` y `posicion` |
| `acciones` | `id_accion` | → partido, jugador, puntuacion, participa | Cada acción de un jugador en un partido, con `minuto` y `segundo` (números) |

Relaciones: equipo 1:N partido · competicion 1:N partido · partido 1:N acciones ·
jugador 1:N acciones · puntuacion 1:N acciones.

Regla: una acción solo se puede registrar si ese jugador está en `participa`
para ese partido (clave foránea de dos columnas de `acciones` a `participa`).

**Nota del jugador en un partido:** no se guarda en ninguna tabla; se calcula
en el momento como `5 + suma de los puntos` de sus acciones en ese partido,
limitada entre 0 y 10. Está en la vista `nota_jugador_partido`
(`003_nota.sql`). `puntos` admite decimales y negativos.

**Listas cerradas** (`006_listas_cerradas.sql`, y en `public/js/comun.js` con
nombre e icono):
- `participa.posicion`: `POR`, `LD`, `DFC`, `LI`, `MCD`, `MC`, `MCO`, `ED`, `EI`, `DC`.
- `puntuacion.tipo_accion` (puntos iniciales, se ajustan en el panel):
  `gol` +1.5, `asistencia` +1, `penalti_parado` +1.5, `parada` +0.5,
  `ocasion_creada` +0.5, `tiro_a_puerta` +0.25, `regate_exitoso` +0.25,
  `recuperacion` +0.25, `perdida` −0.25, `falta_cometida` −0.25,
  `tarjeta_amarilla` −0.5, `penalti_cometido` −1, `penalti_fallado` −1,
  `gol_en_propia` −1.5, `tarjeta_roja` −2.
Añadir un valor nuevo a una lista requiere una migración (y actualizar `comun.js`).

Seguridad (`002_seguridad.sql`, `005_usuarios_y_permisos.sql`,
`007_acceso_publico_e_invitaciones.sql`): RLS activado en todas las tablas.
Funciones de ayuda en el esquema `privado` (no publicado en la API):
`es_entrenador()`, `dirige_equipo(id)`, `dirige_partido(id)`.
- Cualquiera, sin sesión: leer `equipo`, `jugador`, `competicion`,
  `puntuacion`, `pertenece`, `partido`, `participa`, `acciones` y la vista de
  notas. **No** puede leer `entrenador` ni `dirige` (tienen el DNI): el nombre
  de los entrenadores de un equipo se pide con la función pública
  `entrenadores_equipo(id_equipo)`, que no devuelve el DNI.
- Entrenador con sesión: además, leer `entrenador` (sin `codigo_invitacion`:
  permiso por columnas) y `dirige`; y solo en los equipos que dirige: crear y
  modificar `partido`; añadir, modificar y quitar en `participa`; añadir y
  borrar en `acciones`.
- Propuesta pendiente de aprobación (`008_entrenador_cambia_dorsal.sql`, aún
  no aplicada): el entrenador podrá cambiar solo la columna `dorsal` de
  `pertenece` en los equipos que dirige (desde la convocatoria).
- `canjear_codigo(codigo)`: solo con sesión; enlaza la cuenta al entrenador
  de ese código.
- Nadie modifica `puntuacion`, `equipo`, `jugador`, etc. desde la app: se hace
  en el panel de Supabase.

## Reglas para Claude

1. **Explica cada cambio pensando en principiantes**: qué se ha cambiado, por
   qué, y cualquier término técnico nuevo (clave foránea, RLS, política…).
2. **No cambies tablas sin aprobación del grupo.** Nada de crear, modificar o
   borrar tablas, columnas, políticas o datos en Supabase (ni con migraciones
   ni con SQL) sin que el grupo lo apruebe antes de forma explícita. Proponer
   el SQL en un archivo sí está permitido.
3. **No uses nunca la secret key de Supabase** (`sb_secret_...` o la antigua
   `service_role`): ni en el código, ni en commits, ni en comandos. En la app
   solo va la **publishable key** (`sb_publishable_...`), y la seguridad la
   ponen las políticas RLS.
