# Notas del chat SO · Fase 0-2 (al 19-dic-2026)
Repo `lana-rosa/SO` (público: sin datos personales). Base Supabase del ERP `ngjoognzvehwjtpqwrqe`, schema `sistema_operativo`. Informe de auditoría: `docs/auditoria-fase0.md`. Cada migración aplicada está en `sql/` con su reversa.

## Hecho (publicado en main / aplicado en la base, con sí de Jennifer)
- Control documental: estados, versiones con huella, bitácora inmutable, cron de vigencia (6:00 Bogotá), PDF con QR + página pública de verificación, Excel.
- Acceso: solo administradoras o permiso `so-proceso-<CÓDIGO>` del ERP (con vencimiento); roles Gerencia SO/Taller SO retirados; entrar con Google; cierre por inactividad 15 min.
- Dashboard: resumen diario sin el Worker (cron 6:15), inventario solo mención + enlace al ERP, botón «atrás», aviso de versión nueva, tarjeta de alertas.
- Buscador global (texto completo), motor de alertas (cron 6:30, semáforo), tablero de indicadores con mediciones y semáforo automático.
- Seguridad: revisión con IA (no humana) y correcciones aplicadas; manual de consolas `docs/manual-consolas-pendientes.md`.
- SG-SST: borradores en `docs/borradores/` (paquete con datos de la empresa NO está en el repo: contiene datos personales).

- 8-dic-2026: ícono del SO (pestaña y app) cambiado al logo de LAROVA, copiado del ERP (lana-rosa/SO#5, sw v20); luego bordes suavizados y pestaña redonda con margen; final: oveja rosa fuerte sobre blanco con borde rosa (favicon-32/192, sw v22). El ícono de LAROVA/ERP tiene las esquinas dentadas: avisar al chat del ERP.

- 14-dic-2026: **Propiedad intelectual** (encargo del Orquestador): tabla `propiedad_intelectual` + vista `v_propiedad_intelectual` (solo administradoras), regla `pi_*` en `fn_generar_alertas` (12 m baja, 6 m amarilla, 1 m roja, ventana abierta roja; un aviso por etapa), sección en el menú (lana-rosa/SO#8, sw v23). Cargadas la marca (vence 21-ene-2036, renovable) y el diseño de Rosina (vence 29-jul-2035, no renovable); datos solo en la base. Primer aviso: jul-2034. Pendiente: avisos en el calendario del ERP (coordinar con ERP Menú/Interfaz, dueño del iCal).

## A medias / pendiente
- **Copiloto (8-dic-2026):** clave `copiloto-SO` de Sara (vence 8-mar-2027) en el secreto `COPILOTO_SO_KEY` (no `ANTHROPIC_API_KEY`: lo lee primero rosina-web). Con sí de Jennifer: tablas aplicadas (`so_copiloto_tablas`, rollback probado), función `copiloto` v1 desplegada, tarjeta publicada (lana-rosa/SO#3) y luego cambiada a botón flotante en todas las vistas (lana-rosa/SO#4, sw v19) y **ENCENDIDO** (`activo=true`, 300.000 tokens/mes, 20 preguntas/día, haiku). Primera pregunta real OK (8-dic, 304 tokens, sin error; respondió «no encontré» y era correcto: 18 documentos en borrador sin fecha, 0 indicadores, 0 alertas). Falta: seguir el piloto y revisar el gasto en la consola (tope USD 5/mes compartido con Rosina). Apagar: `activo=false`. Piloto de 2 semanas.
- Sara: revisar el resumen del Dashboard (ventas «redes», comprometido Fondo Emprender), el Worker y el manual de consolas (contraseñas filtradas, MFA, respaldos, accesos).
- ARL/Jennifer: confirmar estándares del SG-SST, contratar diseñador con licencia, curso de 50 h para quien administre; completar datos de los borradores.
- Chat 9 del ERP: permisos anchos de sus tablas. Dirección: suplentes y canal de avisos de alertas, responsables PA-07/PA-08/PEM-02/03/04/PM-05, tope de gasto, retención, RPO/RTO, responsable de migraciones, segundo revisor.
- Mío sin hacer: huella de PDF con contenido, versión visible en la pantalla de entrada.

## Decisiones de Jennifer (cortas)
Copiloto encendido como piloto de 2 semanas (8-dic), botón flotante; ícono del SO = logo LAROVA (pestaña: oveja rosa fuerte sobre blanco). Propiedad intelectual en el SO con avisos 12/6/1 meses (14-dic). Inauguración del 26-dic aplazada sin fecha.
Dirección = Jennifer y Sara. SO solo para administradoras. Entradas del Dashboard todas como efectivo. Copiloto con la API de Anthropic a nombre del negocio (Sara), no con cuentas personales. Siempre: «¿Lo aplico? Sí o no» antes de tocar la base; confirmación directa en el chat del SO.

## Texto de arranque (para el chat nuevo)
Eres el chat del SO (Lana Rosa, LAROVA «Gestión»). Español sencillo; pocos tokens. Lee primero `docs/NOTAS-SO.md` y `docs/RESUMEN-ORQUESTADOR.md` en lana-rosa/SO. El repo es público: nunca subas datos personales ni llaves. No toques la base sin prueba con rollback y el «sí» directo de Jennifer en tu chat; no sábados 9 a. m.–7 p. m. Con Jennifer: palabras sencillas, una pregunta de sí o no a la vez, foto antes de publicar algo visible y cerrar cada respuesta con la tarea sugerida y su esfuerzo. Pendientes: piloto del copiloto (revisar gasto en la consola de Anthropic y la tabla `copiloto_consultas`; clave vence 8-mar-2027); avisos de propiedad intelectual en el calendario del ERP (coordinar con ERP Menú/Interfaz); aviso al ERP de los bordes dentados del ícono LAROVA. Esperas: Sara (resumen del Dashboard y consolas), Jennifer/ARL (SG-SST), Chat 9 del ERP (permisos anchos). No empieces trabajo nuevo sin preguntar.
