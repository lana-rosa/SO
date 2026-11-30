-- Fase 1 — Correcciones de la revisión de seguridad (IA, 30-nov-2026). APLICADA el 30-nov-2026 (migración so_correcciones_seguridad_ia) con el sí de Jennifer.
-- 1) Lectura por proceso: se excluyen tablas con datos de personas o finanzas (solo administradoras).
do $$ declare t text; begin
  foreach t in array array['evaluaciones_desempeno','competencias_empleado','accidentes_incidentes','gestion_accesos','cierres_financieros'] loop
    execute format('drop policy if exists so_lectura_por_proceso on sistema_operativo.%I', t);
  end loop;
end $$;

-- 2) Control documental: INSERT solo en borrador; aprobador/tipo congelados; cambios de campos clave quedan en la bitácora.
create or replace function sistema_operativo.fn_documento_reglas()
returns trigger language plpgsql set search_path = pg_temp
as $$ begin
  if tg_op = 'INSERT' then
    if new.estado <> 'borrador' then raise exception 'Un documento nuevo debe empezar en borrador'; end if;
    return new;
  end if;
  if tg_op = 'DELETE' then
    if old.estado <> 'borrador' then raise exception 'No se puede borrar un documento en estado %; use ANULADO', old.estado; end if;
    return old;
  end if;
  if new.estado is distinct from old.estado then
    if not ((old.estado,new.estado) in (('borrador','en_revision'),('borrador','anulado'),('en_revision','borrador'),('en_revision','aprobado'),('aprobado','vigente'),('aprobado','en_revision'),('vigente','obsoleto'),('vigente','anulado'))) then
      raise exception 'Transición no permitida: % → %', old.estado, new.estado; end if;
  end if;
  if old.estado in ('aprobado','vigente','obsoleto','anulado') and (
       new.codigo is distinct from old.codigo or new.nombre is distinct from old.nombre or new.version is distinct from old.version
    or new.proceso_id is distinct from old.proceso_id or new.url_archivo is distinct from old.url_archivo
    or new.aprobador is distinct from old.aprobador or new.tipo_documento is distinct from old.tipo_documento) then
    raise exception 'Documento % congelado: cree una nueva versión', old.estado;
  end if;
  return new;
end $$;

drop trigger if exists trg_documento_reglas on sistema_operativo.documentos;
create trigger trg_documento_reglas before insert or update or delete on sistema_operativo.documentos
  for each row execute function sistema_operativo.fn_documento_reglas();

create or replace function sistema_operativo.fn_documento_bitacora()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$ begin
  if tg_op = 'INSERT' then
    insert into sistema_operativo.documento_eventos(documento_id,evento,estado_nuevo) values (new.id,'creado',new.estado);
  else
    if new.estado is distinct from old.estado then
      insert into sistema_operativo.documento_eventos(documento_id,evento,estado_anterior,estado_nuevo) values (new.id,'cambio_estado',old.estado,new.estado);
    end if;
    if new.fecha_vencimiento is distinct from old.fecha_vencimiento or new.responsable is distinct from old.responsable
       or new.aprobador is distinct from old.aprobador or new.fecha_revision is distinct from old.fecha_revision then
      insert into sistema_operativo.documento_eventos(documento_id,evento,detalle) values (new.id,'cambio_campo',
        jsonb_build_object('fecha_vencimiento',jsonb_build_array(old.fecha_vencimiento,new.fecha_vencimiento),
                           'responsable',jsonb_build_array(old.responsable,new.responsable),
                           'aprobador',jsonb_build_array(old.aprobador,new.aprobador),
                           'fecha_revision',jsonb_build_array(old.fecha_revision,new.fecha_revision)));
    end if;
  end if;
  return new;
end $$;

-- 3) La huella siempre la calcula la base (se ignora la que envíe el cliente); el usuario de la bitácora siempre es quien hizo el cambio.
create or replace function sistema_operativo.fn_version_hash()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$ declare d record; begin
  select codigo, nombre into d from sistema_operativo.documentos where id = new.documento_id;
  new.hash_sha256 := sistema_operativo.fn_hash_texto(coalesce(d.codigo,'')||'|'||coalesce(d.nombre,'')||'|'||new.version||'|'||coalesce(new.archivo_ref,'')||'|'||coalesce(new.cambios,''));
  new.creado_por := auth.uid();
  return new;
end $$;
create or replace function sistema_operativo.fn_evento_usuario()
returns trigger language plpgsql set search_path = public, pg_temp
as $$ begin new.usuario := auth.uid(); return new; end $$;
create trigger trg_evento_usuario before insert on sistema_operativo.documento_eventos for each row execute function sistema_operativo.fn_evento_usuario();
revoke execute on function sistema_operativo.fn_evento_usuario() from public, anon, authenticated;
revoke update, delete, truncate on sistema_operativo.documento_eventos, sistema_operativo.historial_versiones_documento from authenticated, service_role;

-- 4) QR público: borradores y documentos en revisión no se verifican; índices para rendimiento.
create or replace function sistema_operativo.fn_verificar_documento(p_codigo text, p_version text, p_huella text)
returns jsonb language sql stable security definer set search_path = public, pg_temp
as $$
  select coalesce((
    select jsonb_build_object('valido', true, 'codigo', d.codigo, 'nombre', d.nombre, 'version', h.version,
           'estado', d.estado, 'vigente_hasta', d.fecha_vencimiento, 'es_version_actual', (d.version = h.version), 'verificado_en', now())
      from sistema_operativo.documentos d join sistema_operativo.historial_versiones_documento h on h.documento_id = d.id
     where lower(coalesce(p_huella,'')) ~ '^[0-9a-f]{16,64}$' and d.estado not in ('borrador','en_revision')
       and d.codigo = p_codigo and h.version = p_version and h.hash_sha256 like lower(p_huella) || '%'
     limit 1), jsonb_build_object('valido', false))
$$;
create index if not exists idx_documentos_codigo on sistema_operativo.documentos (codigo);
create index if not exists idx_historial_doc_version on sistema_operativo.historial_versiones_documento (documento_id, version);

-- 5) Funciones sin uso o con más permiso del necesario.
revoke execute on function sistema_operativo.fn_codigo_documento(uuid,text,int) from authenticated;
drop function if exists sistema_operativo.fn_es_taller_so(), sistema_operativo.fn_proceso_visible_taller(uuid), sistema_operativo.fn_proceso_editable_taller(uuid);
-- Nota: fn_so_acceso_vigente y los grants anchos de tablas del ERP son del ERP (Chat 9): se informan, no se cambian aquí.
-- REVERSA: volver a las versiones de sql/2026-11-24_documentos_inmutables.sql y sql/2026-11-30_*; recrear políticas con
-- create policy so_lectura_por_proceso ... using (sistema_operativo.fn_puede_ver_proceso(proceso_id)); las 3 funciones taller están en sql/2026-11-14_seguridad_rls_so.sql.
