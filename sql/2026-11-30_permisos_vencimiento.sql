-- Fase 1 — El permiso por proceso respeta el «vence el…» del ERP. APLICADA el 30-nov-2026 (migración so_permisos_respetan_vencimiento) con el sí de Jennifer.
-- Agrega public.fn_so_acceso_vigente(user, clave) (del ERP, Chat 9) a fn_puede_ver_proceso.
-- Nota: fn_so_acceso_vigente compara con current_date (zona del servidor, UTC): el acceso vence unas 5 h antes
-- de la medianoche de Bogotá del último día. Es del ERP; se informa, no se cambia aquí.
create or replace function sistema_operativo.fn_puede_ver_proceso(p_proceso uuid)
returns boolean language sql stable security definer
set search_path = public, pg_temp
as $$
  select sistema_operativo.fn_es_admin_so()
      or exists (
        select 1
          from sistema_operativo.procesos pr
          join public.permisos_modulos_usuario pm on pm.modulo_clave = 'so-proceso-' || pr.codigo
          join public.usuarios_roles ur on ur.user_id = pm.user_id
         where pr.id = p_proceso and pm.user_id = auth.uid() and pm.otorgado and ur.activo
           and public.fn_so_acceso_vigente(pm.user_id, pm.modulo_clave))
$$;
-- REVERSA: volver a la versión de sql/2026-11-30_permisos_por_proceso.sql (sin la línea de fn_so_acceso_vigente).
