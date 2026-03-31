
-- auth_service: Usuarios y autenticación con JWT

CREATE DATABASE IF NOT EXISTS auth_service;
USE auth_service;

-- Tabla de Roles
CREATE TABLE rol (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE
);


INSERT INTO rol (nombre) VALUES 
('ROLE_ESTUDIANTE'), 
('ROLE_ADMIN');


-- Tabla de Usuarios

CREATE TABLE usuario (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    nombre        VARCHAR(100)  NOT NULL,
    email         VARCHAR(100)  NOT NULL UNIQUE,      
    password      VARCHAR(255)  NOT NULL,             -- almacenada con BCrypt
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabla Intermedia (Roles asignados a Usuarios)

CREATE TABLE usuario_rol (
    usuario_id INT NOT NULL,
    rol_id     INT NOT NULL,
    PRIMARY KEY (usuario_id, rol_id),
    FOREIGN KEY (usuario_id) REFERENCES usuario(id) ON DELETE CASCADE,
    FOREIGN KEY (rol_id)     REFERENCES rol(id)     ON DELETE CASCADE
);

-- Usuarios de Prueba (password: 123456)
-- 1. Usuario ADMIN 
INSERT INTO usuario (id, nombre, email, password)
VALUES (1, 'Administrador', 'admin@admin.com', 
        '$2a$12$SlQ94LIw1mjJ0Y24DpQ5aOUIq8.CftNY3KnzdfGkEkCcQqSq0kZPy');

-- Asignar rol ADMIN al usuario 1 
INSERT INTO usuario_rol (usuario_id, rol_id) VALUES (1, 2);

-- 2. Usuario ESTUDIANTE
INSERT INTO usuario (id, nombre, email, password)
VALUES (2, 'Test Estudiante', 'estudiante@test.com', 
        '$2a$12$SlQ94LIw1mjJ0Y24DpQ5aOUIq8.CftNY3KnzdfGkEkCcQqSq0kZPy');

-- Asignar rol ESTUDIANTE al usuario 2 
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

--  Ponderaciones por asignatura
--        Por defecto: [0.04, 0.12, 0.24, 0.60] si el usuario no las especifica
CREATE TABLE ponderacion (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    asignatura_id INT            NOT NULL,
    porcentaje    DECIMAL(3,2)   NOT NULL,     --  valores entre 0.00 y 1.00
    orden         INT            NOT NULL,     --  orden de la ponderación (1,2,3,4...)
    FOREIGN KEY (asignatura_id) REFERENCES asignatura(id) ON DELETE CASCADE,
    UNIQUE KEY uq_asignatura_orden (asignatura_id, orden),  -- evita duplicar orden
    UNIQUE KEY uq_asignatura_ponderacion_id (asignatura_id, id), --  FK compuesta en evaluacion
    CONSTRAINT chk_porcentaje CHECK (porcentaje >= 0 AND porcentaje <= 1)
);

--  Evaluaciones registradas por ponderación
--        UNIQUE(asignatura_id, ponderacion_id) permite sustitución automática 
CREATE TABLE evaluacion (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    asignatura_id  INT           NOT NULL,
    ponderacion_id INT           NOT NULL,
    nombre         VARCHAR(100)  NOT NULL,      --  nombre de la evaluación
    nota           DECIMAL(4,2)  NOT NULL,      --  rango 0.00 a 20.00
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    --  Validación DB de que la ponderación pertenece a la asignatura
    CONSTRAINT fk_evaluacion_ponderacion_check 
        FOREIGN KEY (asignatura_id, ponderacion_id) 
        REFERENCES ponderacion(asignatura_id, id) ON DELETE CASCADE,
        
    -- Permite sustitución automática al ser 1 nota por cada ponderación
    UNIQUE KEY uq_ponderacion_unica (ponderacion_id), 
    
    CONSTRAINT chk_nota CHECK (nota >= 0 AND nota <= 20)
);


-- finance_service: Gestión financiera personal

CREATE DATABASE IF NOT EXISTS finance_service;
USE finance_service;

--  Categorías para ingresos y gastos
CREATE TABLE categoria (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    nombre      VARCHAR(50)   NOT NULL UNIQUE,
    tipo        VARCHAR(10)   NOT NULL,       -- 'INGRESO', 'GASTO'
    descripcion VARCHAR(255)
);

-- Datos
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

--  Métodos de pago disponibles
CREATE TABLE metodo_pago (
    id     INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO metodo_pago (nombre) VALUES
    ('EFECTIVO'), ('TARJETA_DEBITO'), ('TARJETA_CREDITO'),
    ('TRANSFERENCIA'), ('YAPE'), ('PLIN'), ('OTRO');

--  Movimiento unificado (INGRESO o GASTO)
--        usuario_id referencia lógica a auth_service 
CREATE TABLE movimiento (
    id             INT AUTO_INCREMENT PRIMARY KEY,
    usuario_id     INT              NOT NULL,          -- vinculado al usuario autenticado
    tipo           ENUM('INGRESO', 'GASTO') NOT NULL, --  distingue ingreso de gasto
    concepto       VARCHAR(200)     NOT NULL,
    monto          DECIMAL(10,2)    NOT NULL,          
    fecha          DATE             NOT NULL,          
    categoria_id   INT              NOT NULL,          -- desglose por categoría
    metodo_pago_id INT,
    descripcion    TEXT,
    lugar          VARCHAR(100),
    es_recurrente  BOOLEAN DEFAULT FALSE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (categoria_id)   REFERENCES categoria(id),
    FOREIGN KEY (metodo_pago_id) REFERENCES metodo_pago(id),
    CONSTRAINT chk_monto_positivo CHECK (monto > 0)   
);

--  Etiquetas opcionales por usuario
CREATE TABLE etiqueta (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    nombre     VARCHAR(50) NOT NULL UNIQUE,
    usuario_id INT NULL
);

-- Relación movimiento ↔ etiqueta (N:N)
CREATE TABLE movimiento_etiqueta (
    movimiento_id INT NOT NULL,
    etiqueta_id   INT NOT NULL,
    PRIMARY KEY (movimiento_id, etiqueta_id),
    FOREIGN KEY (movimiento_id) REFERENCES movimiento(id) ON DELETE CASCADE,
    FOREIGN KEY (etiqueta_id)   REFERENCES etiqueta(id)   ON DELETE CASCADE
);

