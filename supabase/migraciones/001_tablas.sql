-- =====================================================================
-- 001_tablas.sql
-- Traducción a PostgreSQL del modelo entidad-relación (docs/modelo-er.png)
-- App del grupo 45: notas de rendimiento de jugadores de fútbol.
--
-- Orden: primero las tablas que no dependen de nadie, después las que
-- tienen claves foráneas hacia ellas (una FK solo puede apuntar a una
-- tabla que ya existe).
--
-- Convenciones:
--   * Nombres en español, en minúsculas y sin tildes.
--   * Los "id_..." se generan solos (identity): la base de datos pone
--     1, 2, 3... al insertar, no hace falta inventarlos.
--   * ON DELETE CASCADE  = si se borra el "padre", se borran sus filas.
--     ON DELETE RESTRICT = no deja borrar el "padre" mientras tenga filas
--     que lo usen (protege el historial).
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- Tablas sin claves foráneas
-- ---------------------------------------------------------------------

create table entrenador (
  dni               text primary key,          -- clave natural, como en el diagrama (no se enseña en las pantallas)
  nombre_apellidos  text not null,
  imagen            text                       -- URL de la foto
);

create table equipo (
  id_equipo       bigint generated always as identity primary key,
  temporada       text not null,               -- p. ej. '2026/27'
  categoria_edad  text,                        -- p. ej. 'alevin', 'juvenil'
  categoria_sexo  text check (categoria_sexo in ('masculino', 'femenino')),
  nombre          text not null
);

create table jugador (
  id_jugador        bigint generated always as identity primary key,
  nombre_apellidos  text not null,
  imagen            text                       -- URL de la foto
);

create table competicion (
  id_competicion  bigint generated always as identity primary key,
  nombre          text not null,
  tipo            text                         -- p. ej. 'liga', 'copa', 'amistoso'
);

-- Catálogo de acciones y cuántos puntos suman (positivos) o restan (negativos).
-- La nota de un jugador en un partido NO se guarda: se calcula al vuelo
-- (ver 003_nota.sql).
create table puntuacion (
  tipo_accion  text primary key,               -- p. ej. 'gol', 'tarjeta_amarilla'
  puntos       numeric(4,2) not null           -- admite decimales: 0.5, -1.25...
);

-- ---------------------------------------------------------------------
-- Relaciones N:M -> tabla intermedia con clave primaria compuesta
-- ---------------------------------------------------------------------

-- Dirige: un entrenador puede dirigir varios equipos y un equipo
-- puede tener varios entrenadores.
create table dirige (
  dni              text   not null references entrenador (dni)
                          on update cascade on delete cascade,
  id_equipo        bigint not null references equipo (id_equipo)
                          on delete cascade,
  tipo_entrenador  text,                       -- p. ej. 'principal', 'segundo'
  primary key (dni, id_equipo)
);

-- Pertenece: un jugador puede estar en varios equipos y un equipo
-- tiene varios jugadores.
create table pertenece (
  id_equipo   bigint not null references equipo (id_equipo)
                     on delete cascade,
  id_jugador  bigint not null references jugador (id_jugador)
                     on delete cascade,
  dorsal      smallint check (dorsal between 1 and 99),
  primary key (id_equipo, id_jugador)
);

-- ---------------------------------------------------------------------
-- Partido: 1:N con equipo (Juega) y 1:N con competicion (Contiene)
-- ---------------------------------------------------------------------

create table partido (
  id_partido         bigint generated always as identity primary key,
  id_equipo          bigint not null references equipo (id_equipo)
                            on delete restrict,
  id_competicion     bigint not null references competicion (id_competicion)
                            on delete restrict,
  jornada_fase       text,                     -- p. ej. 'jornada 5', 'semifinal'
  fecha              date not null,
  hora               time,
  rival              text not null,            -- nombre del equipo contrario
  local_o_visitante  text not null
                     check (local_o_visitante in ('local', 'visitante')),
  goles_marcados     smallint check (goles_marcados  >= 0),
  goles_encajados    smallint check (goles_encajados >= 0),
  enlace_video       text,
  formacion          text                      -- p. ej. '4-4-2'
);

-- Participa: N:M entre partido y jugador (convocatoria / alineación).
create table participa (
  id_partido   bigint  not null references partido (id_partido)
                       on delete cascade,
  id_jugador   bigint  not null references jugador (id_jugador)
                       on delete restrict,
  titularidad  boolean not null default false, -- true = titular, false = suplente
  posicion     text,                           -- p. ej. 'portero', 'delantero'
  primary key (id_partido, id_jugador)
);

-- ---------------------------------------------------------------------
-- Acciones: 1:N con partido (Tiene), 1:N con jugador (Realiza)
-- y N:1 con puntuacion (Corresponde)
-- ---------------------------------------------------------------------

create table acciones (
  id_accion       bigint generated always as identity primary key,
  minuto          smallint not null check (minuto >= 0),               -- 45:30 -> minuto 45
  segundo         smallint not null default 0
                  check (segundo between 0 and 59),                    --          segundo 30
  tipo_accion     text   not null references puntuacion (tipo_accion)
                         on update cascade on delete restrict,
  id_jugador      bigint not null references jugador (id_jugador)
                         on delete restrict,
  id_partido      bigint not null references partido (id_partido)
                         on delete cascade,
  -- Regla: solo se pueden registrar acciones de un jugador que esté en
  -- "participa" para ese partido. Es una clave foránea de DOS columnas:
  -- la pareja (partido, jugador) tiene que existir en participa.
  -- (NO ACTION = se comprueba al final de cada operación, así borrar un
  -- partido, que borra a la vez sus participa y sus acciones, funciona.)
  foreign key (id_partido, id_jugador)
    references participa (id_partido, id_jugador)
    on delete no action
);

-- ---------------------------------------------------------------------
-- Índices en las claves foráneas
-- PostgreSQL crea índice para las claves primarias, pero no para las
-- foráneas. Sin ellos, buscar "las acciones de este partido" o borrar
-- un partido obliga a leer la tabla entera.
-- (Las FK que son la primera columna de una PK compuesta ya tienen índice.)
-- ---------------------------------------------------------------------

create index dirige_id_equipo_idx      on dirige    (id_equipo);
create index pertenece_id_jugador_idx  on pertenece (id_jugador);
create index partido_id_equipo_idx     on partido   (id_equipo);
create index partido_id_competicion_idx on partido  (id_competicion);
create index participa_id_jugador_idx  on participa (id_jugador);
create index acciones_partido_jugador_idx on acciones (id_partido, id_jugador);
create index acciones_id_jugador_idx   on acciones  (id_jugador);
create index acciones_tipo_accion_idx  on acciones  (tipo_accion);

commit;
