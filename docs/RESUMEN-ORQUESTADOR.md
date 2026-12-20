# SO (Lana Rosa OS) — resumen para el orquestador general · 17-nov-2026 (chat del SO archivado; lo retoma el Orquestador General)

**Qué es:** gestión del negocio (21 procesos, 6 líneas, riesgos, indicadores, documentos, SG-SST, calidad). Front `lana-rosa.github.io/SO/` (repo `lana-rosa/SO`, un `index.html`); BD = Supabase del ERP `ngjoognzvehwjtpqwrqe`, schema `sistema_operativo` (54 tablas); usa endpoints `/api/pos/so/*` del Worker del ERP.

**Chats del SO:** solo "Chat 0. Orquestador SO" (este); no hay chats temáticos del SO abiertos.

**Decisiones vigentes**
- Integración fase 1 = enlace "Sistema Operativo" en el menú del ERP; lo hace el Chat 8 del ERP. El SO no toca el repo ERP ni el Worker.
- Ven el SO: administrador y "Gerencia SO" todo; "Taller SO" solo PM-02 y PA-07; cajero, contador y clientas nada. Para el menú se usa el mecanismo de permisos del Chat 9 del ERP.
- 5S y SG-SST viven en el SO; el ERP no los duplica.
- Seguridad RLS por rol APLICADA el 14-nov (`so_seguridad_rls_por_rol`; reversa en `sql/`). Verificado: clienta 0, admin todo, taller limitado, anon denegado.
- Cambios a la BD del SO: primero prueba con rollback y después el sí de Sara.

**Pendientes de la dueña**
- Aprobar el PR lana-rosa/SO#2 (tarjeta "Ventas del período" con datos reales y fecha en "Actualizado"). El PR #1 ya está fusionado.
- Entrar al SO y confirmar que todo carga tras el cambio de seguridad.
- Definir el rol "Tienda SO" (Manuela) cuando el Chat 9 cierre los permisos de Tienda.

**Pendientes técnicos del SO**
- La caché `cache_resumen_negocio` está congelada desde el 19-sep (el cron del Worker no la refresca); ya se avisó al Orquestador General. El Dashboard compensa trayendo los datos en vivo.
- "Goku" de prueba aparece en Inventario crítico (se corrige en el ERP).
- Documentos en borrador: DOC-SST-001..007, Reglamento Interno, Manual de Funciones, manuales PM-01..05, TEC, CAL, AMB.
- Botón "Volver" siempre lleva al Dashboard; el diagrama de flujo no tiene ramas.

**Riesgos para la apertura (13-dic)**
- Mudanza del ERP a otro dominio: el SO pedirá iniciar sesión otra vez. Decidir dónde vive el SO (p. ej. `erp.lanarosacrochet.com/so/`).
- Fondo Emprender exige SG-SST y documentos formales: los borradores siguen sin redactar.
- Historial de incidentes en esta configuración: GitHub Pages del SO y "Exposed schemas" de Supabase ya se apagaron solos una vez; revisarlos antes de la apertura.
- Si alguien queda con rol taller sin "Taller SO", verá Producción y SST; revisar los roles al crear empleados.

## Decisiones y cambios recientes (24-nov a 30-nov-2026)
- Dirección = Jennifer y Sara. Acceso al SO: administradoras siempre; otros solo lectura con claves `so-proceso-<CÓDIGO>` del ERP (con vencimiento). Roles «Gerencia SO» y «Taller SO» retirados; políticas del rol taller quitadas.
- Aplicado en la base (con rollback y sí de Jennifer): documentos inmutables (hash, bitácora, estados), cron diario de vigencia (6:00 Bogotá), permisos de lectura por proceso, vencimiento de accesos.
- Publicado: arreglo del Dashboard (conserva caché y avisa), inventario crítico solo mención + enlace al ERP, estados de documentos, acceso solo administradoras / por permiso.
- Preparado sin publicar: PDF con QR y Excel de documentos (rama fase1-pdf-excel); resumen diario sin Worker (espera revisión de Sara y el flujo de caja).
- Pendiente: revisión del asesor de seguridad de las migraciones; QR público de verificación (decisión de Jennifer/Sara); MFA (plan de Supabase).

## Revisión de seguridad con IA (30-nov-2026) — NO es una revisión humana
Revisor: agente de IA independiente, solo lectura. Hallazgos principales: (1) falta escapar textos en index.html (XSS) y política CSP; (2) el service worker guarda en caché datos autenticados; (3) lectura por proceso demasiado amplia (incluye tablas con datos de personas); (4) inmutabilidad: se puede crear un documento directo en «vigente», y cambios de vigencia/aprobador no quedan en bitácora; (5) QR: la huella no incluye el contenido del PDF; (6) funciones y grants anchos (ERP); (7) protección de contraseñas filtradas desactivada. Sin comprobar: consolas (sesión, MFA, respaldos), Worker. Correcciones: pendientes del sí de Jennifer. Se repite si la Dirección contrata un asesor humano.

## Manual de consolas entregado (30-nov-2026)
Jennifer confirmó que hará llegar a Sara `docs/manual-consolas-pendientes.md` (contraseñas filtradas, MFA, sesiones, respaldos, accesos, Pages, Worker). Estado de los pasos: pendiente de que Sara los marque.

## Entrar con Google y /gestion/ (4-dic-2026)
- «Iniciar sesión con Google» publicado (main 10379c6, sw.js v12) y probado por Jennifer: llega al Dashboard. Requiere en Supabase → Authentication → URL Configuration → Redirect URLs: `https://larova.lanarosacrochet.com/gestion/`, `.../gestion/**`, `https://lana-rosa.github.io/SO/`, `.../SO/**` (no cambiar la Site URL, es de la tienda).
- Acceso: administradora o permiso so-proceso-* vigente; otra cuenta de Google ve «Esta cuenta de Google no tiene acceso» y se cierra la sesión. Cierre por inactividad: 15 min.
- /gestion/ (LAROVA) reenvía en vivo a GitHub Pages del SO (Cloudflare Pages del ERP). Si algo publicado no aparece, primero borrar datos del sitio en el navegador (copia vieja del service worker).
- Pendiente: mostrar «Versión N» en la pantalla de entrada (propuesto, sin publicar).

## Copiloto gerencial (4-dic-2026)
Diseño en docs/copiloto-diseno.md. Jennifer decidió NO hacer por ahora la prueba con su cuenta personal de Google. Queda pausado hasta que la Dirección decida proveedor, tope de gasto, retención y a nombre de quién queda la cuenta (el negocio). Buscador, alertas y tablero de indicadores ya funcionan sin IA.

## Estado del SO (7-dic-2026) — ver docs/NOTAS-SO.md
Hecho: control documental, acceso por permisos, Dashboard, buscador, alertas, indicadores, seguridad. A medias: copiloto en la rama `fase2-copiloto` (falta que Sara guarde la llave de la API). Chat renovado por tamaño.

## Estado del SO (19-dic-2026)
Hecho: copiloto con API de Anthropic encendido (piloto, botón flotante, llave `COPILOTO_SO_KEY`); ícono LAROVA; sección «Propiedad intelectual» con marca y diseño de Rosina y avisos 12/6/1 meses en Alertas de gestión.
Pendiente: avisos de PI en el calendario del ERP (con ERP Menú/Interfaz); revisar gasto del piloto. Inauguración del 26-dic aplazada sin fecha. Chat renovado: «Chat SO Lana Rosa 2».
