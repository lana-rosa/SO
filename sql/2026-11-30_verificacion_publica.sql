-- Fase 1 — Verificación pública del QR. APLICADA el 30-nov-2026 (migración so_verificacion_publica_documentos) con el sí de Jennifer (abre UNA función a anon).
-- Solo responde si código + versión + huella (≥16 hex de SHA-256) coinciden; si no, {"valido": false}.
-- Devuelve únicamente: código, nombre, versión, estado, vigencia y si es la versión actual. Nada de personas ni archivos.
create or replace function sistema_operativo.fn_verificar_documento(p_codigo text, p_version text, p_huella text)
returns jsonb language sql stable security definer
set search_path = public, pg_temp
as $$
  select coalesce((
    select jsonb_build_object('valido', true, 'codigo', d.codigo, 'nombre', d.nombre, 'version', h.version,
           'estado', d.estado, 'vigente_hasta', d.fecha_vencimiento, 'es_version_actual', (d.version = h.version),
           'verificado_en', now())
      from sistema_operativo.documentos d
      join sistema_operativo.historial_versiones_documento h on h.documento_id = d.id
     where lower(coalesce(p_huella,'')) ~ '^[0-9a-f]{16,64}$'
       and d.codigo = p_codigo and h.version = p_version
       and h.hash_sha256 like lower(p_huella) || '%'
     limit 1), jsonb_build_object('valido', false))
$$;
revoke execute on function sistema_operativo.fn_verificar_documento(text,text,text) from public;
grant execute on function sistema_operativo.fn_verificar_documento(text,text,text) to anon, authenticated;
-- REVERSA: drop function sistema_operativo.fn_verificar_documento(text,text,text);
