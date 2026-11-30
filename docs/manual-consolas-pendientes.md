# Manual de una página — pendientes de seguridad en consolas (para Sara y Jennifer)

Fecha: 30-nov-2026. Estos pasos NO se pueden hacer desde el SO: solo en las páginas de cada servicio, con la cuenta de dueña/administradora. Los nombres de los menús pueden cambiar; si algo no aparece, puede depender del plan contratado (anótalo y no pagues nada sin decidirlo antes).
Marca cada paso: ✔ hecho · ✖ no disponible en el plan · ? duda. Después de cada paso, avisa al chat del SO.

## 1. Supabase (proyecto del ERP) — Sara
1. **Contraseñas filtradas:** Authentication → configuración de contraseñas / «Sign in» → activar la protección contra contraseñas filtradas («leaked password protection»). *Puede requerir plan de pago.*
2. **MFA (segundo paso de seguridad):** Authentication → MFA → activar «TOTP». Luego cada administradora lo configura con una app autenticadora. *El ERP espera esto; depende del plan.*
3. **Sesiones:** Authentication → Sessions → revisar «tiempo máximo de sesión» y «cierre por inactividad». Anotar los valores actuales (el SO no los controla). *Algunas opciones requieren plan de pago.*
4. **Respaldos:** Database → Backups → anotar: ¿hay copias diarias? ¿hasta cuántos días atrás? ¿hay restauración a un punto en el tiempo (PITR)? Si solo hay copias de Supabase, **falta una copia en otro lugar** (decisión de Jennifer: dónde y cada cuánto).
5. **Quién tiene acceso:** Organization → Team / Members → lista de personas con acceso al panel. Dejar solo a quienes lo necesitan y exigir 2FA en sus cuentas. Quien tenga acceso al SQL del proyecto puede desactivar los candados de los documentos: tratar ese acceso como llave maestra.
6. **Esquemas expuestos:** Settings → API → «Exposed schemas»: debe incluir `sistema_operativo` (el SO deja de funcionar si se apaga; ya pasó una vez).

## 2. GitHub — Sara
1. Repositorio lana-rosa/SO → Settings → Pages: confirmar que sigue activo (ya se apagó solo una vez) y el dominio.
2. Settings → Collaborators / Organization → People: revisar quién puede publicar en `main` (publicar = cambiar lo que ve el equipo). Exigir verificación en dos pasos a esas cuentas.

## 3. Cloudflare (Worker del ERP) — Sara
1. Revisar quién tiene acceso a la cuenta y que tenga 2FA.
2. Mirar los registros (logs) del Worker `lana-rosa-os-pos`: por qué el Dashboard del SO pide datos y recibe error. Esto arregla el Dashboard con datos de septiembre.

## 4. Decisiones de la Dirección (Jennifer y Sara)
Retención de datos · RPO/RTO (cuánto tiempo se tolera sin sistema y cuántos datos se aceptan perder) · responsable de migraciones · segundo revisor · asesor humano de seguridad (si se contrata, repite la revisión hecha con IA el 30-nov).

## 5. Cada trimestre
Revisar: quién tiene acceso (Supabase, GitHub, Cloudflare), copias de respaldo (restaurar una de prueba), usuarios del ERP activos que ya no trabajan aquí, y permisos `so-proceso-*` con fecha de vencimiento.
