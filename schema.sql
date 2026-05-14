-- Fase I: Diseño del Modelo de Datos (PostgreSQL)

-- Tabla para Unidades de Medida
CREATE TABLE unidades_medida (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) UNIQUE NOT NULL,
    abreviatura VARCHAR(10) UNIQUE NOT NULL
);

-- Tabla para Categorías de Insumos/Herramientas
CREATE TABLE categorias (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) UNIQUE NOT NULL
);

-- Tabla para Ubicaciones en Bodega
CREATE TABLE ubicaciones (
    id SERIAL PRIMARY KEY,
    pasillo VARCHAR(10) NOT NULL,
    estante VARCHAR(10) NOT NULL,
    seccion VARCHAR(10) NOT NULL,
    UNIQUE (pasillo, estante, seccion)
);

-- Tabla para Insumos
CREATE TABLE insumos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(255) NOT NULL,
    descripcion TEXT,
    categoria_id INTEGER NOT NULL REFERENCES categorias(id),
    unidad_medida_id INTEGER NOT NULL REFERENCES unidades_medida(id),
    stock_minimo INTEGER DEFAULT 0,
    fecha_creacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tabla para Herramientas
CREATE TABLE herramientas (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(255) NOT NULL,
    descripcion TEXT,
    categoria_id INTEGER NOT NULL REFERENCES categorias(id),
    estado VARCHAR(50) DEFAULT 'Disponible', -- e.g., Disponible, En Uso, Mantenimiento, Baja
    fecha_creacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tabla para Kits (Agrupaciones de Insumos)
CREATE TABLE kits (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(255) UNIQUE NOT NULL,
    descripcion TEXT,
    fecha_creacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tabla de detalle para los insumos que componen un kit
CREATE TABLE kit_detalle (
    kit_id INTEGER NOT NULL REFERENCES kits(id) ON DELETE CASCADE,
    insumo_id INTEGER NOT NULL REFERENCES insumos(id) ON DELETE CASCADE,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    PRIMARY KEY (kit_id, insumo_id)
);

-- Tabla para Usuarios
CREATE TABLE usuarios (
    id SERIAL PRIMARY KEY,
    nombre_usuario VARCHAR(50) UNIQUE NOT NULL,
    contrasena_hash VARCHAR(255) NOT NULL,
    rol VARCHAR(50) NOT NULL, -- e.g., bodega, administrativo, tecnico
    email VARCHAR(100) UNIQUE,
    fecha_creacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Tabla para Bodega General (Inventario Actual)
CREATE TABLE bodega_inventario (
    id SERIAL PRIMARY KEY,
    insumo_id INTEGER REFERENCES insumos(id) ON DELETE CASCADE,
    herramienta_id INTEGER REFERENCES herramientas(id) ON DELETE CASCADE,
    ubicacion_id INTEGER NOT NULL REFERENCES ubicaciones(id),
    cantidad INTEGER NOT NULL CHECK (cantidad >= 0),
    fecha_entrada TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    -- Restricción para asegurar que solo insumo_id O herramienta_id está presente
    CONSTRAINT chk_insumo_herramienta_id CHECK (
        (insumo_id IS NOT NULL AND herramienta_id IS NULL) OR
        (insumo_id IS NULL AND herramienta_id IS NOT NULL)
    )
);

-- Tabla para Movimientos de Inventario
CREATE TABLE movimientos_inventario (
    id SERIAL PRIMARY KEY,
    tipo_movimiento VARCHAR(50) NOT NULL, -- e.g., Entrada, Salida, Transferencia, Ajuste
    insumo_id INTEGER REFERENCES insumos(id) ON DELETE SET NULL,
    herramienta_id INTEGER REFERENCES herramientas(id) ON DELETE SET NULL,
    cantidad INTEGER NOT NULL,
    usuario_id INTEGER NOT NULL REFERENCES usuarios(id),
    ubicacion_origen_id INTEGER REFERENCES ubicaciones(id),
    ubicacion_destino_id INTEGER REFERENCES ubicaciones(id),
    comentarios TEXT,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_movimiento_insumo_herramienta CHECK (
        (insumo_id IS NOT NULL AND herramienta_id IS NULL) OR
        (insumo_id IS NULL AND herramienta_id IS NOT NULL)
    )
);

-- Tabla para Obras/Proyectos
CREATE TABLE obras (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(255) UNIQUE NOT NULL,
    descripcion TEXT,
    fecha_inicio DATE,
    fecha_fin DATE,
    estado VARCHAR(50) DEFAULT 'Activa'
);

-- Tabla para Asignaciones de materiales/herramientas a obras/técnicos
CREATE TABLE asignaciones_obra (
    id SERIAL PRIMARY KEY,
    obra_id INTEGER NOT NULL REFERENCES obras(id) ON DELETE CASCADE,
    insumo_id INTEGER REFERENCES insumos(id) ON DELETE CASCADE,
    herramienta_id INTEGER REFERENCES herramientas(id) ON DELETE CASCADE,
    cantidad_asignada INTEGER NOT NULL CHECK (cantidad_asignada > 0),
    cantidad_consumida INTEGER DEFAULT 0 CHECK (cantidad_consumida >= 0),
    usuario_tecnico_id INTEGER REFERENCES usuarios(id), -- Técnico asignado
    fecha_asignacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_asignacion_insumo_herramienta CHECK (
        (insumo_id IS NOT NULL AND herramienta_id IS NULL) OR
        (insumo_id IS NULL AND herramienta_id IS NOT NULL)
    )
);

-- Tabla para Sobrantes de Obras
CREATE TABLE sobrantes_obra (
    id SERIAL PRIMARY KEY,
    asignacion_id INTEGER NOT NULL REFERENCES asignaciones_obra(id) ON DELETE CASCADE,
    cantidad_sobrante INTEGER NOT NULL CHECK (cantidad_sobrante > 0),
    fecha_registro TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    ubicacion_destino_id INTEGER REFERENCES ubicaciones(id), -- A dónde regresa el sobrante
    registrado_por INTEGER NOT NULL REFERENCES usuarios(id) -- Quién registra el sobrante
);

-- Índices para mejorar el rendimiento de las consultas
CREATE INDEX idx_insumos_categoria ON insumos(categoria_id);
CREATE INDEX idx_herramientas_categoria ON herramientas(categoria_id);
CREATE INDEX idx_bodega_ubicacion ON bodega_inventario(ubicacion_id);
CREATE INDEX idx_movimientos_timestamp ON movimientos_inventario(timestamp);
CREATE INDEX idx_asignaciones_obra ON asignaciones_obra(obra_id, usuario_tecnico_id);
