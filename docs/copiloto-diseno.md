# Copiloto gerencial del SO — diseño propuesto (4-dic-2026)
Estado: **PAUSADO por decisión de Jennifer (4-dic-2026): no se hará la prueba con la cuenta personal de Google. Nada construido.** Se retoma cuando la Dirección decida proveedor y a nombre de quién queda la cuenta (idealmente el negocio).

Estado anterior: **DISEÑO, nada construido.** Falta una decisión de la Dirección: **proveedor de IA** (y tope de gasto y retención). Esta página es neutral entre proveedores; quien la escribió es un modelo de Anthropic, así que la Dirección debe valorar esa comparación con ojo crítico.

## Qué hace (y qué no)
- **Solo lectura:** responde preguntas como «¿qué documentos vencen este mes?», «¿cómo van los indicadores de PM-02?», «¿qué alertas rojas hay?». **No crea, edita ni borra nada.**
- **Siempre con fuentes:** cada respuesta cita de dónde salió (código del documento, indicador, alerta o proceso) con enlace dentro del SO. Si no hay datos, dice «no encontré información» y no inventa.
- **Respeta permisos:** usa la sesión de la persona; si no puede ver un proceso, el copiloto tampoco lo ve.
- **Reglas fijas primero:** las alertas, el semáforo y la búsqueda ya funcionan sin IA. La IA solo redacta y resume sobre esos datos.

## Cómo funciona (sin cambiar de tecnología)
1. La persona escribe la pregunta en el SO.
2. Una **función segura de Supabase (Edge Function)** recibe la pregunta con la sesión de la persona.
3. La función busca los datos relevantes con las funciones que ya existen (`fn_buscar`, indicadores, alertas, documentos), **bajo los permisos de esa persona**.
4. Envía al proveedor de IA solo esos fragmentos, con la instrucción «responde solo con estas fuentes y cítalas».
5. Devuelve la respuesta con las fuentes. Las llaves del proveedor viven como **secreto de la función**, nunca en la página.

## Protección de datos (Ley 1581 de 2012 — confirmar con asesor legal)
- No se envían datos de salud ni evaluaciones de personas (esas tablas quedan fuera del copiloto).
- Se minimiza lo que se envía: títulos, estados, fechas y extractos cortos; no archivos completos.
- Se registra quién preguntó y cuándo (para auditar y controlar gasto). **Retención del registro: decisión de la Dirección.**
- Elegir un plan de API que **no use los datos para entrenar** y revisar el contrato de tratamiento de datos con el proveedor (verificación humana pendiente).

## Control de gasto
- **Tope mensual** (decisión de la Dirección) con corte automático: al llegar al tope, el copiloto se apaga hasta el mes siguiente.
- Límite de preguntas por persona y día; respuestas cortas; modelo económico por defecto.
- Costo estimado: depende del proveedor y del uso; **no lo invento**. Con 2 a 5 personas y respuestas cortas debería ser bajo, pero se mide en una prueba de 2 semanas.

## Opciones de proveedor (para decidir)
| Opción | A favor | En contra / a verificar |
|---|---|---|
| Claude (Anthropic) | Buen seguimiento de instrucciones y de «solo con estas fuentes»; API con política de no entrenar con datos de API | Costo y términos a verificar en su página; hay que abrir cuenta y facturación |
| OpenAI | Muy conocido, amplia documentación | Costo, términos y ubicación de datos a verificar |
| Google (Gemini) | Ya usan Google (Calendar, Drive, ingreso con Google) | Costo, términos y ubicación de datos a verificar |
| Sin IA por ahora | Cero costo y cero riesgo de datos; el buscador, las alertas y el tablero cubren lo esencial | No hay respuestas en lenguaje natural |
Recomendación de método (no de marca): hacer una **prueba de 2 semanas con un solo proveedor, tope bajo y solo datos no sensibles**, y decidir con costos y calidad reales.

## Pasos si la Dirección aprueba
1. Decidir proveedor, tope mensual y retención del registro.
2. Abrir la cuenta del proveedor y guardar la llave como secreto de Supabase (la persona dueña de la cuenta, no el SO).
3. Construir la función, la caja de preguntas y la tabla de registro; probar con rollback y con preguntas reales.
4. Piloto de 2 semanas; revisar gasto, calidad y fuentes; decidir seguir o apagar.
