# SG-SST de Lana Rosa — revisión frente al texto de Jennifer (30-nov-2026)
Base de la revisión: el texto que Jennifer pegó (7 estándares mínimos de la Res. 0312/2019 para ≤10 trabajadores en riesgo I-III, carpeta documental recomendada, Vigía, Comité de Convivencia). **El texto no está verificado por mí contra la norma oficial** (el sitio no es accesible desde la sesión): confirmar con la ARL. Revisé solo el estado del SO y de los registros del ERP (solo conteos; sin datos personales).

**Hechos:** 3 empleadas activas en el ERP, las 3 con riesgo ARL clase I (dato del ERP; confirmar con la ARL). Todas las tablas SG-SST del SO tienen **0 registros**. El SO ya trae una autoevaluación con las mismas 7 columnas de los estándares.

## A. Los 7 estándares mínimos
| # | Estándar | Dónde vive hoy | Estado | Falta |
|---|---|---|---|---|
| 1 | Responsable del SG-SST | tabla `responsable_sst` (nombre, curso 50 h, contacto) | ✖ vacía | Decidir quién diseña (licencia + experiencia + curso 50 h) y quién administra (curso 50 h). La tabla no guarda licencia ni experiencia: agregar campos |
| 2 | Seguridad social (EPS, pensión, ARL) | ERP `empleados` (campos eps, pensión, ARL) | ? campos existen | Verificar que cada empleada tenga afiliación y soporte (lo hace el ERP; el SO solo la menciona) |
| 3 | Capacitación | `capacitaciones_sst` | ✖ vacía | Programa anual + registros de asistencia |
| 4 | Plan anual de trabajo | solo una casilla en autoevaluación | ✖ sin documento | Redactar plan anual (objetivos, metas, responsables, recursos, cronograma) |
| 5 | Exámenes médicos ocupacionales | `evaluaciones_medicas_ocupacionales` (solo administradoras) | ✖ vacía | Ingreso/periódicos/egreso; manejo confidencial |
| 6 | Identificación de peligros | `identificacion_peligros` | ✖ vacía | Matriz con acompañamiento de la ARL (tejido, postura, iluminación, eléctrico, almacenamiento) |
| 7 | Medidas de prevención y control | `acciones_correctivas`, `entrega_epp` | ✖ vacías | Acciones por cada riesgo de la matriz |

## B. Carpeta documental recomendada
| Documento | Estado en el SO / repo |
|---|---|
| Política de SST | DOC-SST-001: borrador 0.2 en `docs/borradores/` (faltan datos de la empresa y firma) |
| Objetivos del SG-SST | no existe |
| Designación del responsable | no existe (decisión de la Dirección) |
| Evaluación inicial / autoevaluación estándares mínimos | tabla lista, 0 registros |
| Plan anual de trabajo; asignación de recursos | no existen |
| Soportes de afiliación, exámenes, perfiles de cargo | afiliación en ERP; perfiles: DOC-TH-002 (borrador 0.1 vacío) |
| Registro de inducción/reinducción | no hay tabla (usar capacitaciones) |
| Matriz de peligros; inspecciones; EPP; medidas | matriz y EPP: tablas vacías; inspecciones: no existe |
| Plan de emergencias, rutas, señalización, botiquín | DOC-SST-003 (0.1 sin redactar); resto sin registro |
| Reporte e investigación de accidentes | DOC-SST-006 (0.1 sin redactar); tabla vacía |
| Vigía de SST | **no existe** (designar y registrar) |
| Comité de Convivencia Laboral | **no existe** (el texto indica conformarlo; la modificación de 2025 que menciona no está verificada) |

## C. Plan simplificado (propuesto; se aplica sin tocar los 21 procesos)
1. **Mantener y redactar:** DOC-SST-001 (política), DOC-SST-003 (emergencias), DOC-SST-006 (investigación), y **crear** «Plan anual de trabajo SG-SST» y «Designación del Vigía de SST» (en PA-07).
2. **Opcionales (no anular, quedan en borrador):** DOC-SST-002 reglamento de higiene (CST 349 exige desde 10 trabajadores), DOC-SST-004 matriz legal, DOC-SST-007 (se solapa con 003). Decide la Dirección tras hablar con la ARL.
3. **Registrar en el SO:** responsable (+ licencia/experiencia: cambio de tabla 🔴), matriz de peligros con la ARL, plan de capacitación, exámenes médicos y primera autoevaluación.
4. **Pedir a la ARL:** confirmar clase de riesgo y los 7 estándares, asesoría de matriz, capacitación de primeros auxilios/emergencias, y la autoevaluación.
5. **Decidir (Dirección):** quién diseña el SG-SST (externo con licencia) y quién lo administra; Vigía; Comité de Convivencia.

## Cumplimiento hoy
Puntaje honesto: **0 de 7 estándares evidenciados en el SO**. La estructura existe; falta la operación y los documentos. No afirma incumplimiento legal: parte puede estar en carpetas físicas o en el ERP que no revisé.
