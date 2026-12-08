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

```js
const supabase = window.supabase.createClient(
  'https://nncbopqhqbxvyicclxpn.supabase.co',
  'sb_publishable_b4qecmsxCXWYXQhqulTwxA_Cj9Qb1q4'
);
```

Migraciones aplicadas: `001_tablas`, `002_seguridad`, `003_nota`, `004_puntuacion_publica`.

## Página (`public/index.html`)

Sin login: muestra la tabla `puntuacion` y un formulario para añadir una
acción. supabase-js se carga desde `https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2`.

## Modelo de datos

Diagrama: `docs/modelo-er.png`. SQL: `supabase/migraciones/001_tablas.sql`.
Nombres en español, en minúsculas y sin tildes.

| Tabla | Clave primaria | Claves foráneas | Qué guarda |
|---|---|---|---|
| `entrenador` | `dni` | — | Entrenadores (en las pantallas se muestra el nombre, nunca el DNI) |
| `equipo` | `id_equipo` | — | Un equipo en una temporada y categoría (`categoria_sexo`: `masculino` o `femenino`) |
| `jugador` | `id_jugador` | — | Jugadores |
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


Seguridad (`002_seguridad.sql`, `004_puntuacion_publica.sql`): RLS activado en
todas las tablas. No hay diferencia entre usuarios entrenadores y jugadores.
- `puntuacion`: cualquiera, con o sin sesión, puede leer y añadir filas
  (no modificar ni borrar).
- Resto de tablas: sin sesión no se ve nada; con sesión se puede leer todo;
  nadie escribe desde la app (los datos se cargan desde el panel de Supabase).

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
