-- ============================================================
-- FLETES YA — PostgreSQL Schema (Raw SQL)
-- Generado para rama: feature/leandro/postgresql-schema
-- Compatible con Prisma schema.prisma existente
-- ============================================================

-- ────────────────────────────────────────────────────────────
-- EXTENSIONES
-- ────────────────────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "pgcrypto";   -- para gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS "pg_trgm";    -- para búsquedas de texto similares (futuro)

-- ────────────────────────────────────────────────────────────
-- ENUMS
-- ────────────────────────────────────────────────────────────
CREATE TYPE metodo_registro_enum    AS ENUM ('EMAIL', 'GOOGLE', 'APPLE');
CREATE TYPE estado_usuario_enum     AS ENUM ('ACTIVO', 'SUSPENDIDO', 'ELIMINADO');
CREATE TYPE estado_verificacion_enum AS ENUM ('PENDIENTE', 'APROBADO', 'RECHAZADO', 'SUSPENDIDO');
CREATE TYPE tipo_vehiculo_enum      AS ENUM ('FURGON', 'CAMIONETA', 'CAMION_PEQUENO');
CREATE TYPE estado_vehiculo_enum    AS ENUM ('ACTIVO', 'BAJA');
CREATE TYPE tipo_carga_enum         AS ENUM ('MUEBLES', 'ELECTRODOMESTICOS', 'CONSTRUCCION', 'FRAGIL', 'OTROS');
CREATE TYPE estado_viaje_enum       AS ENUM ('PENDIENTE', 'ACEPTADO', 'EN_CAMINO', 'CARGA_RECOGIDA', 'COMPLETADO', 'CANCELADO');
CREATE TYPE metodo_pago_enum        AS ENUM ('EFECTIVO', 'TRANSFERENCIA', 'TARJETA');
CREATE TYPE tipo_calificador_enum   AS ENUM ('USUARIO', 'CONDUCTOR');

-- ────────────────────────────────────────────────────────────
-- TABLA: usuarios
-- Representa tanto clientes como conductores (un conductor
-- SIEMPRE es también un usuario — relación 1:0..1)
-- ────────────────────────────────────────────────────────────
CREATE TABLE usuarios (
    id                   UUID                  PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre               VARCHAR(100)          NOT NULL,
    apellido             VARCHAR(100)          NOT NULL,
    email                VARCHAR(150)          NOT NULL UNIQUE,
    telefono             VARCHAR(20),
    password_hash        TEXT                  NOT NULL,
    foto_perfil_url      TEXT,
    metodo_registro      metodo_registro_enum  NOT NULL DEFAULT 'EMAIL',
    estado               estado_usuario_enum   NOT NULL DEFAULT 'ACTIVO',
    verificado           BOOLEAN               NOT NULL DEFAULT FALSE,
    calificacion_promedio NUMERIC(3, 2)        NOT NULL DEFAULT 0.00
                            CHECK (calificacion_promedio >= 0 AND calificacion_promedio <= 5),
    created_at           TIMESTAMPTZ           NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ           NOT NULL DEFAULT NOW()
);

-- Índice para búsquedas por email (login)
CREATE INDEX idx_usuarios_email  ON usuarios (email);
CREATE INDEX idx_usuarios_estado ON usuarios (estado);

-- ────────────────────────────────────────────────────────────
-- TABLA: conductores
-- Extiende usuarios. Un usuario puede convertirse en conductor
-- completando su perfil y siendo verificado por el sistema.
-- ────────────────────────────────────────────────────────────
CREATE TABLE conductores (
    id                   UUID                      PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id           UUID                      NOT NULL UNIQUE
                            REFERENCES usuarios(id) ON DELETE CASCADE,
    dni                  VARCHAR(20)               NOT NULL UNIQUE,
    estado_verificacion  estado_verificacion_enum  NOT NULL DEFAULT 'PENDIENTE',

    -- URLs de documentación (almacenadas en S3 / Cloudinary / etc.)
    url_licencia         TEXT,
    url_seguro           TEXT,
    url_vtv              TEXT,
    url_antecedentes     TEXT,

    -- Métricas de desempeño
    viajes_completados   INTEGER                   NOT NULL DEFAULT 0 CHECK (viajes_completados >= 0),
    calificacion_promedio NUMERIC(3, 2)            NOT NULL DEFAULT 0.00
                            CHECK (calificacion_promedio >= 0 AND calificacion_promedio <= 5),
    disponible           BOOLEAN                   NOT NULL DEFAULT FALSE,

    -- Geolocalización en tiempo real (se actualiza vía WebSocket / polling)
    latitud_actual       NUMERIC(10, 8),
    longitud_actual      NUMERIC(11, 8),

    created_at           TIMESTAMPTZ               NOT NULL DEFAULT NOW(),
    updated_at           TIMESTAMPTZ               NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_conductores_estado_verificacion ON conductores (estado_verificacion);
CREATE INDEX idx_conductores_disponible          ON conductores (disponible);
-- Índice para consultas geoespaciales (conductores cercanos)
CREATE INDEX idx_conductores_geo ON conductores (latitud_actual, longitud_actual)
    WHERE disponible = TRUE AND estado_verificacion = 'APROBADO';

-- ────────────────────────────────────────────────────────────
-- TABLA: vehiculos
-- Un conductor puede tener múltiples vehículos (ej. camioneta
-- y camión), pero solo uno puede estar activo por viaje.
-- ────────────────────────────────────────────────────────────
CREATE TABLE vehiculos (
    id           UUID                  PRIMARY KEY DEFAULT gen_random_uuid(),
    conductor_id UUID                  NOT NULL
                    REFERENCES conductores(id) ON DELETE CASCADE,
    tipo         tipo_vehiculo_enum    NOT NULL,
    marca        VARCHAR(50)           NOT NULL,
    modelo       VARCHAR(50)           NOT NULL,
    anio         SMALLINT              NOT NULL CHECK (anio >= 1990 AND anio <= EXTRACT(YEAR FROM NOW()) + 1),
    patente      VARCHAR(10)           NOT NULL UNIQUE,
    color        VARCHAR(30),
    capacidad_kg NUMERIC(8, 2)         NOT NULL CHECK (capacidad_kg > 0),
    capacidad_m3 NUMERIC(6, 2)         CHECK (capacidad_m3 > 0),
    estado       estado_vehiculo_enum  NOT NULL DEFAULT 'ACTIVO',
    foto_url     TEXT,
    created_at   TIMESTAMPTZ           NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ           NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_vehiculos_conductor_id ON vehiculos (conductor_id);
CREATE INDEX idx_vehiculos_tipo_estado  ON vehiculos (tipo, estado);

-- ────────────────────────────────────────────────────────────
-- TABLA: viajes
-- Núcleo del sistema. Ciclo de vida completo de una solicitud
-- de flete desde la cotización hasta la entrega confirmada.
-- ────────────────────────────────────────────────────────────
CREATE TABLE viajes (
    id                  UUID               PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id          UUID               NOT NULL
                            REFERENCES usuarios(id)   ON DELETE RESTRICT,
    conductor_id        UUID
                            REFERENCES conductores(id) ON DELETE SET NULL,
    vehiculo_id         UUID
                            REFERENCES vehiculos(id)   ON DELETE SET NULL,

    -- Origen
    origen_direccion    VARCHAR(300)       NOT NULL,
    origen_latitud      NUMERIC(10, 8)     NOT NULL,
    origen_longitud     NUMERIC(11, 8)     NOT NULL,

    -- Destino
    destino_direccion   VARCHAR(300)       NOT NULL,
    destino_latitud     NUMERIC(10, 8)     NOT NULL,
    destino_longitud    NUMERIC(11, 8)     NOT NULL,

    -- Detalles de carga
    tipo_carga          tipo_carga_enum    NOT NULL,
    descripcion_carga   TEXT,
    peso_estimado_kg    NUMERIC(8, 2)      CHECK (peso_estimado_kg > 0),
    fotos_carga         TEXT[]             DEFAULT '{}',   -- array de URLs

    -- Precios (estimado al cotizar, final al completar)
    distancia_km        NUMERIC(8, 2)      CHECK (distancia_km > 0),
    precio_estimado     NUMERIC(10, 2)     CHECK (precio_estimado >= 0),
    precio_final        NUMERIC(10, 2)     CHECK (precio_final >= 0),

    -- Estado y pago
    estado              estado_viaje_enum  NOT NULL DEFAULT 'PENDIENTE',
    metodo_pago         metodo_pago_enum,

    -- Timestamps del ciclo de vida del viaje
    fecha_solicitud     TIMESTAMPTZ        NOT NULL DEFAULT NOW(),
    fecha_aceptacion    TIMESTAMPTZ,
    fecha_inicio        TIMESTAMPTZ,
    fecha_recogida      TIMESTAMPTZ,
    fecha_completado    TIMESTAMPTZ,

    -- Prueba de entrega (foto + firma digital)
    foto_entrega_url    TEXT,
    firma_receptor_url  TEXT,

    created_at          TIMESTAMPTZ        NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ        NOT NULL DEFAULT NOW(),

    -- Constraint: fecha_aceptacion sólo si conductor asignado
    CONSTRAINT chk_aceptacion_requiere_conductor
        CHECK (fecha_aceptacion IS NULL OR conductor_id IS NOT NULL),

    -- Constraint: precio_final sólo en viajes completados
    CONSTRAINT chk_precio_final_en_completado
        CHECK (precio_final IS NULL OR estado = 'COMPLETADO')
);

CREATE INDEX idx_viajes_usuario_id    ON viajes (usuario_id);
CREATE INDEX idx_viajes_conductor_id  ON viajes (conductor_id);
CREATE INDEX idx_viajes_estado        ON viajes (estado);
CREATE INDEX idx_viajes_fecha_sol     ON viajes (fecha_solicitud DESC);

-- ────────────────────────────────────────────────────────────
-- TABLA: calificaciones
-- Bidireccional: el usuario califica al conductor Y viceversa.
-- El constraint unique garantiza un solo review por parte por viaje.
-- ────────────────────────────────────────────────────────────
CREATE TABLE calificaciones (
    id               UUID                    PRIMARY KEY DEFAULT gen_random_uuid(),
    viaje_id         UUID                    NOT NULL
                        REFERENCES viajes(id) ON DELETE CASCADE,
    tipo_calificador tipo_calificador_enum   NOT NULL,
    calificador_id   UUID                    NOT NULL,   -- FK lógica (usuario o conductor)
    calificado_id    UUID                    NOT NULL,   -- FK lógica (usuario o conductor)
    puntaje          SMALLINT                NOT NULL CHECK (puntaje BETWEEN 1 AND 5),
    comentario       TEXT,
    created_at       TIMESTAMPTZ             NOT NULL DEFAULT NOW(),

    -- Garantiza un solo review por viaje por cada parte
    CONSTRAINT uq_calificacion_viaje_tipo UNIQUE (viaje_id, tipo_calificador)
);

CREATE INDEX idx_calificaciones_viaje_id      ON calificaciones (viaje_id);
CREATE INDEX idx_calificaciones_calificado_id ON calificaciones (calificado_id);

-- ────────────────────────────────────────────────────────────
-- TRIGGERS: actualizar updated_at automáticamente
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_usuarios_updated_at
    BEFORE UPDATE ON usuarios
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_conductores_updated_at
    BEFORE UPDATE ON conductores
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_vehiculos_updated_at
    BEFORE UPDATE ON vehiculos
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_viajes_updated_at
    BEFORE UPDATE ON viajes
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ────────────────────────────────────────────────────────────
-- TRIGGER: actualizar calificacion_promedio automáticamente
-- al insertar una calificacion nueva
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION actualizar_calificacion_promedio()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo_calificador tipo_calificador_enum;
    v_calificado_id    UUID;
    v_nuevo_promedio   NUMERIC(3, 2);
BEGIN
    v_tipo_calificador := NEW.tipo_calificador;
    v_calificado_id    := NEW.calificado_id;

    -- Calculamos el promedio de todas las calificaciones del calificado
    SELECT ROUND(AVG(puntaje)::NUMERIC, 2)
    INTO v_nuevo_promedio
    FROM calificaciones
    WHERE calificado_id = v_calificado_id;

    IF v_tipo_calificador = 'USUARIO' THEN
        -- El calificado es un usuario
        UPDATE usuarios
        SET calificacion_promedio = v_nuevo_promedio
        WHERE id = v_calificado_id;
    ELSIF v_tipo_calificador = 'CONDUCTOR' THEN
        -- El calificado es un conductor
        UPDATE conductores
        SET calificacion_promedio = v_nuevo_promedio
        WHERE id = v_calificado_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_actualizar_calificacion
    AFTER INSERT ON calificaciones
    FOR EACH ROW EXECUTE FUNCTION actualizar_calificacion_promedio();

-- ────────────────────────────────────────────────────────────
-- DATOS SEMILLA (seed mínimo para desarrollo)
-- ────────────────────────────────────────────────────────────
-- Nota: el password_hash corresponde a 'password123' con bcrypt (10 rounds)
INSERT INTO usuarios (nombre, apellido, email, password_hash, metodo_registro, estado, verificado)
VALUES
  ('Admin',    'Sistema',   'admin@fletesya.com',   '$2b$10$K7L0a4JQZQ6tVL3.3mO3B.pJqWj.sSxhTgFMQ7C0p.bT7XJWlXZhW', 'EMAIL', 'ACTIVO', TRUE),
  ('Juan',     'Pérez',     'juan@example.com',     '$2b$10$K7L0a4JQZQ6tVL3.3mO3B.pJqWj.sSxhTgFMQ7C0p.bT7XJWlXZhW', 'EMAIL', 'ACTIVO', TRUE),
  ('Carlos',   'González',  'carlos@example.com',   '$2b$10$K7L0a4JQZQ6tVL3.3mO3B.pJqWj.sSxhTgFMQ7C0p.bT7XJWlXZhW', 'EMAIL', 'ACTIVO', TRUE);

-- Carlos es también conductor
INSERT INTO conductores (usuario_id, dni, estado_verificacion, disponible)
SELECT id, '30123456', 'APROBADO', TRUE
FROM usuarios WHERE email = 'carlos@example.com';

-- Vehículo para Carlos
INSERT INTO vehiculos (conductor_id, tipo, marca, modelo, anio, patente, color, capacidad_kg)
SELECT id, 'CAMIONETA', 'Ford', 'Ranger', 2020, 'AB123CD', 'Blanco', 1000.00
FROM conductores WHERE dni = '30123456';
