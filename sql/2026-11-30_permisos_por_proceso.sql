-- Fase 1 — Permisos por proceso LEYENDO los permisos del ERP. APLICADA el 30-nov-2026 (migración so_permisos_lectura_por_proceso) con el sí de Jennifer.
-- No crea administrador de usuarios paralelo: usa public.permisos_modulos_usuario (la tabla del ERP).
-- Convención de claves (modulo_clave): 'so-proceso-PA-02', 'so-proceso-PM-02', ... (una por proceso).
-- Quién otorga la clave: la pantalla de permisos del ERP (Chat 9). Sara/Jennifer (administrador) ven todo, como hoy.
-- Alcance conservador: SOLO LECTURA por proceso. Escribir sigue siendo solo de administrador.
-- Excluye datos sensibles de personas (evaluaciones médicas y perfil sociodemográfico).
-- Pendiente del ERP: usuarios externos con VENCIMIENTO y MFA (permisos_modulos_usuario no tiene fecha de vencimiento).
begin;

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
         where pr.id = p_proceso and pm.user_id = auth.uid() and pm.otorgado and ur.activo)
$$;
revoke execute on function sistema_operativo.fn_puede_ver_proceso(uuid) from public, anon;
grant execute on function sistema_operativo.fn_puede_ver_proceso(uuid) to authenticated;

do $$ declare t text; begin
  for t in select c.table_name from information_schema.columns c
            where c.table_schema='sistema_operativo' and c.column_name='proceso_id'
              and c.table_name not in ('evaluaciones_medicas_ocupacionales','descripcion_sociodemografica') loop
    execute format('create policy so_lectura_por_proceso on sistema_operativo.%I for select to authenticated using (sistema_operativo.fn_puede_ver_proceso(proceso_id))', t);
  end loop;
end $$;
create policy so_lectura_por_proceso on sistema_operativo.procesos for select to authenticated
  using (sistema_operativo.fn_puede_ver_proceso(id));

commit;
-- REVERSA: drop policy so_lectura_por_proceso en cada tabla (ver 2026-11-30_permisos_por_proceso_REVERSA.sql) y drop function sistema_operativo.fn_puede_ver_proceso(uuid).
