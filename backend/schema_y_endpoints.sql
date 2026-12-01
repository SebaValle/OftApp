-- ============================================================================
-- OftApp VcM - Esquema de Base de Datos PostgreSQL (InsForge Backend)
-- Criterio de Evaluación: IE 3.1.2 / IE 3.1.3 (Persistencia y Sincronización)
-- Estándares: Terminología LOINC e Interoperabilidad HAPI FHIR R4
-- ============================================================================

-- 1. Tabla de Usuarios Clínicos y Pacientes
CREATE TABLE IF NOT EXISTS usuarios (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    nombre_completo VARCHAR(120) NOT NULL,
    rut VARCHAR(20) UNIQUE NOT NULL,
    rol VARCHAR(20) NOT NULL CHECK (rol IN ('TECNOLOGO', 'MEDICO', 'ADMINISTRADOR', 'PACIENTE')),
    activo BOOLEAN DEFAULT TRUE,
    creado_en TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Índices para autenticación y búsqueda rápida por RUT
CREATE INDEX IF NOT EXISTS idx_usuarios_username ON usuarios(username);
CREATE INDEX IF NOT EXISTS idx_usuarios_rut ON usuarios(rut);

-- 2. Tabla de Exámenes Oftalmológicos (Trazabilidad Clínica)
CREATE TABLE IF NOT EXISTS examenes (
    id SERIAL PRIMARY KEY,
    paciente_nombre VARCHAR(120) NOT NULL,
    rut VARCHAR(20) NOT NULL,
    tipo_examen VARCHAR(120) NOT NULL,
    codigo_loinc VARCHAR(20),
    fecha VARCHAR(20) NOT NULL,
    observaciones TEXT NOT NULL,
    documento_uri TEXT,
    validado BOOLEAN DEFAULT FALSE,
    validado_por VARCHAR(120),
    fhir_diagnostic_report_id VARCHAR(100),
    actualizado_en TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Índices para filtrado en Historial y Portal Paciente
CREATE INDEX IF NOT EXISTS idx_examenes_rut ON examenes(rut);
CREATE INDEX IF NOT EXISTS idx_examenes_tipo ON examenes(tipo_examen);

-- 3. Datos Semilla (Usuarios Iniciales del Operativo VcM)
INSERT INTO usuarios (username, password_hash, nombre_completo, rut, rol)
VALUES
    ('admin', 'admin123', 'Coordinador Operativo VcM', '11.111.111-1', 'ADMINISTRADOR'),
    ('tecnologo', 'tec123', 'TM. Camila Rojas', '15.432.876-2', 'TECNOLOGO'),
    ('medico', 'med123', 'Dr. Sebastián Muñoz', '12.987.654-3', 'MEDICO')
ON CONFLICT (username) DO NOTHING;

-- ============================================================================
-- 4. DOCUMENTACIÓN DE ENDPOINTS REST (InsForge PostgREST API)
-- ============================================================================

-- [POST] Subir nuevo examen desde Room local hacia InsForge
-- Endpoint: POST /api/database/records/examenes
-- Headers: apikey: <INSFORGE_ANON_KEY> | Authorization: Bearer <INSFORGE_ANON_KEY> | Content-Type: application/json
-- Body JSON:
-- {
--   "paciente_nombre": "María González",
--   "rut": "16.789.432-1",
--   "tipo_examen": "OCT Macular - Ojo Derecho (OD)",
--   "codigo_loinc": "57109-1",
--   "fecha": "01/12/2026",
--   "observaciones": "Pendiente de validación médica",
--   "validado": false
-- }

-- [GET] Descargar historial actualizado desde InsForge (Sincronización bidireccional)
-- Endpoint: GET /api/database/records/examenes?select=*&order=id.desc

-- [PATCH] Validación y firma médica remota (Actualiza estado en la nube)
-- Endpoint: PATCH /api/database/records/examenes?rut=eq.16.789.432-1&fecha=eq.01/12/2026
-- Body JSON:
-- {
--   "observaciones": "VALIDADO POR DR. SEBASTIÁN MUÑOZ - Sin hallazgos patológicos",
--   "validado": true,
--   "validado_por": "Dr. Sebastián Muñoz"
-- }