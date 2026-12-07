# Notas del chat SO · Fase 0-2 (7-dic-2026)
Repo `lana-rosa/SO` (público: sin datos personales). Base Supabase del ERP `ngjoognzvehwjtpqwrqe`, schema `sistema_operativo`. Informe de auditoría: `docs/auditoria-fase0.md`. Cada migración aplicada está en `sql/` con su reversa.

## Hecho (publicado en main / aplicado en la base, con sí de Jennifer)
- Control documental: estados, versiones con huella, bitácora inmutable, cron de vigencia (6:00 Bogotá), PDF con QR + página pública de verificación, Excel.
- Acceso: solo administradoras o permiso `so-proceso-<CÓDIGO>` del ERP (con vencimiento); roles Gerencia SO/Taller SO retirados; entrar con Google; cierre por inactividad 15 min.
- Dashboard: resumen diario sin el Worker (cron 6:15), inventario solo mención + enlace al ERP, botón «atrás», aviso de versión nueva, tarjeta de alertas.
- Buscador global (texto completo), motor de alertas (cron 6:30, semáforo), tablero de indicadores con mediciones y semáforo automático.
- Seguridad: revisión con IA (no humana) y correcciones aplicadas; manual de consolas `docs/manual-consolas-pendientes.md`.
- SG-SST: borradores en `docs/borradores/` (paquete con datos de la empresa NO está en el repo: contiene datos personales).

## A medias / pendiente
- **Copiloto (piloto con API de Anthropic):** construido en la rama `fase2-copiloto` SIN publicar ni desplegar (función `supabase/functions/copiloto`, `sql/2026-12-04_copiloto_PROPUESTA.sql`, tarjeta en el Dashboard, `docs/copiloto-pasos-sara.md`). **Pregunta pendiente a Jennifer: ¿le pasa a Sara los pasos y avisa cuando guarde la llave `ANTHROPIC_API_KEY` en Supabase?** Con «llave guardada»: pedir sí para desplegar la función y aplicar las tablas, y encender (`activo=true`). Nunca recibir la llave por chat.
- Sara: revisar el resumen del Dashboard (ventas «redes», comprometido Fondo Emprender), el Worker y el manual de consolas (contraseñas filtradas, MFA, respaldos, accesos).
- ARL/Jennifer: confirmar estándares del SG-SST, contratar diseñador con licencia, curso de 50 h para quien administre; completar datos de los borradores.
- Chat 9 del ERP: permisos anchos de sus tablas. Dirección: suplentes y canal de avisos de alertas, responsables PA-07/PA-08/PEM-02/03/04/PM-05, tope de gasto, retención, RPO/RTO, responsable de migraciones, segundo revisor.
- Mío sin hacer: huella de PDF con contenido, versión visible en la pantalla de entrada.

## Decisiones de Jennifer (cortas)
Dirección = Jennifer y Sara. SO solo para administradoras. Entradas del Dashboard todas como efectivo. Copiloto con la API de Anthropic a nombre del negocio (Sara), no con cuentas personales. Siempre: «¿Lo aplico? Sí o no» antes de tocar la base; confirmación directa en el chat del SO.

## Texto de arranque (para el chat nuevo)
Eres el chat del SO (Lana Rosa, LAROVA «Gestión»). Español sencillo; pocos tokens. Lee primero `docs/NOTAS-SO.md` y `docs/RESUMEN-ORQUESTADOR.md` en lana-rosa/SO. El repo es público: nunca subas datos personales ni llaves. No toques la base sin prueba con rollback y el «sí» directo de Jennifer en tu chat; no sábados 9 a. m.–7 p. m. ni 12–13-dic. Pendiente principal: copiloto (rama `fase2-copiloto`): Jennifer debe pasarle a Sara `docs/copiloto-pasos-sara.md`; al decir «llave guardada», pide el sí para desplegar la función y aplicar la SQL. Esperas de Sara: revisión del resumen del Dashboard y consolas; de Jennifer/ARL: SG-SST; del Chat 9 del ERP: permisos anchos. No empieces trabajo nuevo sin preguntar.
