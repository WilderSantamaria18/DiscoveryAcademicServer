-- =====================================================
-- auth_service: Usuarios y autenticación con JWT
-- HU-01: Registro de usuario
-- HU-02: Inicio de sesión
-- HU-09: Consulta de usuarios (rol ADMIN)
-- =====================================================
CREATE DATABASE IF NOT EXISTS auth_service;
USE auth_service;

-- ========================================
-- Tabla de Roles
-- ========================================
CREATE TABLE rol (
                     id INT AUTO_INCREMENT PRIMARY KEY,
                     nombre VARCHAR(50) NOT NULL UNIQUE
);

-- Datos semilla: Nombres de roles estándar
INSERT INTO rol (nombre) VALUES
                             ('ROLE_ESTUDIANTE'),
                             ('ROLE_ADMIN');

-- ========================================
-- Tabla de Usuarios
-- ========================================
CREATE TABLE usuario (
                         id            INT AUTO_INCREMENT PRIMARY KEY,
                         nombre        VARCHAR(100)  NOT NULL,
                         email         VARCHAR(100)  NOT NULL UNIQUE,      -- HU-01: validar formato y unicidad
                         password      VARCHAR(255)  NOT NULL,             -- HU-01: almacenada con BCrypt
                         fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ========================================
-- Tabla Intermedia (Roles asignados a Usuarios)
-- ========================================
CREATE TABLE usuario_rol (
                             usuario_id INT NOT NULL,
                             rol_id     INT NOT NULL,
                             PRIMARY KEY (usuario_id, rol_id),
                             FOREIGN KEY (usuario_id) REFERENCES usuario(id) ON DELETE CASCADE,
                             FOREIGN KEY (rol_id)     REFERENCES rol(id)     ON DELETE CASCADE
);

-- ========================================
-- Usuarios de Prueba (password: 123456)
-- ========================================

-- 1. Insertar Usuario ADMIN
INSERT INTO usuario (id, nombre, email, password)
VALUES (1, 'Administrador', 'admin@admin.com',
        '$2a$12$SlQ94LIw1mjJ0Y24DpQ5aOUIq8.CftNY3KnzdfGkEkCcQqSq0kZPy');

-- Asignar rol ADMIN al usuario 1 (rol_id = 2)
INSERT INTO usuario_rol (usuario_id, rol_id) VALUES (1, 2);

-- 2. Insertar Usuario ESTUDIANTE
INSERT INTO usuario (id, nombre, email, password)
VALUES (2, 'Test Estudiante', 'estudiante@test.com',
        '$2a$12$SlQ94LIw1mjJ0Y24DpQ5aOUIq8.CftNY3KnzdfGkEkCcQqSq0kZPy');

-- Asignar rol ESTUDIANTE al usuario 2 (rol_id = 1)
INSERT INTO usuario_rol (usuario_id, rol_id) VALUES (2, 1);



-- task_service: Tareas académicas

CREATE DATABASE IF NOT EXISTS task_service;
USE task_service;

CREATE TABLE tarea (
                       id               INT AUTO_INCREMENT PRIMARY KEY,
                       titulo           VARCHAR(200) NOT NULL,
                       descripcion      TEXT,
                       fecha_limite     DATE         NOT NULL,
                       prioridad        ENUM('ALTA', 'MEDIA', 'BAJA')
                     NOT NULL DEFAULT 'MEDIA',
                       estado           ENUM('PENDIENTE', 'COMPLETADA')
                     NOT NULL DEFAULT 'PENDIENTE',
                       usuario_id       INT          NOT NULL,
                       google_event_id  VARCHAR(255),
                       google_event_link VARCHAR(500)
);



-- academic_service: Asignaturas, ponderaciones y evaluaciones

CREATE DATABASE IF NOT EXISTS academic_service;
USE academic_service;

-- Asignatura por estudiante
CREATE TABLE asignatura (
                            id         INT AUTO_INCREMENT PRIMARY KEY,
                            nombre     VARCHAR(100) NOT NULL,
                            usuario_id INT          NOT NULL    -- referencia lógica a auth_service (sin FK cruzada)
);

-- HU-04: Ponderaciones por asignatura
--        Por defecto: [0.04, 0.12, 0.24, 0.60] si el usuario no las especifica
CREATE TABLE ponderacion (
                             id            INT AUTO_INCREMENT PRIMARY KEY,
                             asignatura_id INT            NOT NULL,
                             porcentaje    DECIMAL(3,2)   NOT NULL,     -- HU-04: valores entre 0.00 y 1.00
                             orden         INT            NOT NULL,     -- HU-04: orden de la ponderación (1,2,3,4...)
                             FOREIGN KEY (asignatura_id) REFERENCES asignatura(id) ON DELETE CASCADE,
                             UNIQUE KEY uq_asignatura_orden (asignatura_id, orden),  -- evita duplicar orden
                             UNIQUE KEY uq_asignatura_ponderacion_id (asignatura_id, id), -- Soporte para FK compuesta en evaluacion
                             CONSTRAINT chk_porcentaje CHECK (porcentaje >= 0 AND porcentaje <= 1)
);

-- HU-05: Evaluaciones registradas por ponderación
--        UNIQUE(asignatura_id, ponderacion_id) permite sustitución automática (HU-05)
CREATE TABLE evaluacion (
                            id             INT AUTO_INCREMENT PRIMARY KEY,
                            asignatura_id  INT           NOT NULL,
                            ponderacion_id INT           NOT NULL,
                            nombre         VARCHAR(100)  NOT NULL,      -- HU-05: nombre de la evaluación
                            nota           DECIMAL(4,2)  NOT NULL,      -- HU-05: rango 0.00 a 20.00
                            fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    -- HU-05: Validación DB de que la ponderación pertenece a la asignatura
                            CONSTRAINT fk_evaluacion_ponderacion_check
                                FOREIGN KEY (asignatura_id, ponderacion_id)
                                    REFERENCES ponderacion(asignatura_id, id) ON DELETE CASCADE,

    -- HU-05: Permite sustitución automática al ser 1 nota por cada ponderación
                            UNIQUE KEY uq_ponderacion_unica (ponderacion_id),

                            CONSTRAINT chk_nota CHECK (nota >= 0 AND nota <= 20)
);

-- Índices para consultas de HU-06
CREATE INDEX idx_asignatura_usuario    ON asignatura(usuario_id);
CREATE INDEX idx_ponderacion_asignatura ON ponderacion(asignatura_id);
CREATE INDEX idx_evaluacion_asignatura  ON evaluacion(asignatura_id);




-- =====================================================
-- finance_service: Gestión financiera personal
-- HU-07: Registrar ingresos y gastos, consultar balance
--         y resúmenes por categoría, historial con filtros
-- =====================================================
CREATE DATABASE IF NOT EXISTS finance_service;
USE finance_service;

-- HU-07: Categorías para ingresos y gastos
CREATE TABLE categoria (
                           id          INT AUTO_INCREMENT PRIMARY KEY,
                           nombre      VARCHAR(50)   NOT NULL UNIQUE,
                           tipo        VARCHAR(10)   NOT NULL,       -- 'INGRESO', 'GASTO', 'AMBOS'
                           descripcion VARCHAR(255)
);

-- Datos semilla alineados a HU-07
INSERT INTO categoria (nombre, tipo, descripcion) VALUES
                                                      ('TRABAJO',        'INGRESO', 'Ingresos por trabajo'),
                                                      ('PADRES',         'INGRESO', 'Dinero de padres'),
                                                      ('BECA',           'INGRESO', 'Beca de estudios'),
                                                      ('OTROS_INGRESOS', 'INGRESO', 'Otros ingresos'),
                                                      ('PASAJES',        'GASTO',   'Gastos en transporte'),
                                                      ('COMIDA',         'GASTO',   'Gastos en alimentación'),
                                                      ('DESAYUNO',       'GASTO',   'Desayuno diario'),
                                                      ('FOTOCOPIAS',     'GASTO',   'Fotocopias e impresiones'),
                                                      ('MATERIAL',       'GASTO',   'Material de estudio'),
                                                      ('OCIO',           'GASTO',   'Gastos en entretenimiento'),
                                                      ('OTROS_GASTOS',   'GASTO',   'Otros gastos');

-- HU-07: Métodos de pago disponibles
CREATE TABLE metodo_pago (
                             id     INT AUTO_INCREMENT PRIMARY KEY,
                             nombre VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO metodo_pago (nombre) VALUES
                                     ('EFECTIVO'), ('TARJETA_DEBITO'), ('TARJETA_CREDITO'),
                                     ('TRANSFERENCIA'), ('YAPE'), ('PLIN'), ('OTRO');

-- HU-07: Movimiento unificado (INGRESO o GASTO)
--        usuario_id referencia lógica a auth_service (sin FK cruzada)
CREATE TABLE movimiento (
                            id             INT AUTO_INCREMENT PRIMARY KEY,
                            usuario_id     INT              NOT NULL,          -- vinculado al usuario autenticado
                            tipo           ENUM('INGRESO', 'GASTO') NOT NULL, -- HU-07: distingue ingreso de gasto
                            concepto       VARCHAR(200)     NOT NULL,
                            monto          DECIMAL(10,2)    NOT NULL,          -- HU-07: validado como positivo
                            fecha          DATE             NOT NULL,          -- HU-07: filtro por rango de fechas
                            categoria_id   INT              NOT NULL,          -- HU-07: desglose por categoría
                            metodo_pago_id INT,
                            descripcion    TEXT,
                            lugar          VARCHAR(100),
                            es_recurrente  BOOLEAN DEFAULT FALSE,
                            fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                            FOREIGN KEY (categoria_id)   REFERENCES categoria(id),
                            FOREIGN KEY (metodo_pago_id) REFERENCES metodo_pago(id),
                            CONSTRAINT chk_monto_positivo CHECK (monto > 0)   -- HU-07: monto debe ser positivo
);

-- HU-07: Etiquetas opcionales por usuario
CREATE TABLE etiqueta (
                          id         INT AUTO_INCREMENT PRIMARY KEY,
                          nombre     VARCHAR(50) NOT NULL UNIQUE,
                          usuario_id INT NULL
);

-- HU-07: Relación movimiento ↔ etiqueta (N:N)
CREATE TABLE movimiento_etiqueta (
                                     movimiento_id INT NOT NULL,
                                     etiqueta_id   INT NOT NULL,
                                     PRIMARY KEY (movimiento_id, etiqueta_id),
                                     FOREIGN KEY (movimiento_id) REFERENCES movimiento(id) ON DELETE CASCADE,
                                     FOREIGN KEY (etiqueta_id)   REFERENCES etiqueta(id)   ON DELETE CASCADE
);

-- Índices para filtros y resumen de HU-07
CREATE INDEX idx_movimiento_usuario   ON movimiento(usuario_id);
CREATE INDEX idx_movimiento_tipo      ON movimiento(tipo);
CREATE INDEX idx_movimiento_fecha     ON movimiento(fecha);
CREATE INDEX idx_movimiento_categoria ON movimiento(categoria_id);


use auth_service;
select * from usuario;


use task_service;
select * from tarea