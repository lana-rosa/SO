# Copiloto del SO — pasos para Sara (cuenta de la API de Anthropic)
Estado: **nada está activado.** Estos pasos los hace Sara con su cuenta. **Nunca pegues la llave en un chat, correo ni documento.** Los nombres de los menús pueden cambiar; el precio y el tope se ven en la consola de Anthropic.

1. **Crear la cuenta de la API** (consola para desarrolladores de Anthropic, aparte de la app Claude.ai) con el correo de Sara y los datos del negocio (SARA LOAIZA MUÑOZ, NIT). Confirmar cómo se paga (créditos prepagados o tarjeta) y **fijar un tope mensual bajo** en la consola. Anotar el valor.
2. **Crear una llave de la API** y copiarla una sola vez.
3. **Guardarla como secreto en Supabase:** proyecto del ERP → Edge Functions → Secrets → nombre `ANTHROPIC_API_KEY` → pegar la llave → guardar. (Ahí queda cifrada; el SO nunca la ve en pantalla.)
4. Avisar al chat del SO «llave guardada». Entonces se despliega la función `copiloto` (cambio en el proyecto compartido con el ERP: lo aprueba Jennifer antes) y se aplica la tabla de configuración.
5. **Encenderlo:** el copiloto nace APAGADO. Para activarlo, en la tabla `copiloto_config` poner `activo = true` (el SO lo hace con la aprobación de Jennifer o Sara). Ajustar `tope_tokens_mes` (tokens = unidades de texto que cobra el proveedor) según el tope de dinero de la consola, y `max_preguntas_dia_por_persona`.
6. **Piloto de 2 semanas:** usarlo con preguntas reales, revisar el gasto en la consola y la tabla `copiloto_consultas` (quién preguntó qué), y decidir si se sigue o se apaga (`activo = false`).

**Cuidados:** no se envían datos de salud ni evaluaciones de personas; el copiloto solo ve lo que cada persona ya puede ver; cada respuesta cita sus fuentes y dice cuando no hay información; el registro de consultas no se puede editar ni borrar. Retención del registro: decisión de la Dirección.
