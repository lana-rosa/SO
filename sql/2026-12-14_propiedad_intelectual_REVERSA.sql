-- REVERSA de 2026-12-14_propiedad_intelectual.sql: vuelve el motor de alertas a su versión del 4-dic y quita la tabla y la vista.
-- Las alertas «pi_*» ya generadas no se borran (las alertas son inmutables); quedan como historial.
create or replace function sistema_operativo.fn_generar_alertas()
returns jsonb language plpgsql security definer set search_path = public, pg_temp
as $$
declare hoy date := (now() at time zone 'America/Bogota')::date; n_nuevas int; n_auto int; n_esc int;
begin
  drop table if exists pg_temp._vigentes;
  create temporary table _vigentes on commit drop as
  select * from (
    -- Documentos vigentes por vencer: ≤7 días roja, ≤30 amarilla
    select 'documento_por_vencer' regla, case when d.fecha_vencimiento - hoy <= 7 then 'roja' else 'amarilla' end severidad, 'documento' tipo, d.id eid, d.proceso_id pid,
           d.codigo||' vence el '||d.fecha_vencimiento titulo, 'Documento vigente próximo a vencer: revisar y renovar.' detalle, d.responsable resp
      from sistema_operativo.documentos d where d.estado='vigente' and d.fecha_vencimiento between hoy and hoy + 30
    union all -- Documentos en revisión hace más de 15 días
    select 'documento_en_revision_largo','amarilla','documento', d.id, d.proceso_id, d.codigo||' lleva más de 15 días en revisión','Aprobar o devolver a borrador.', d.responsable
      from sistema_operativo.documentos d where d.estado='en_revision' and d.actualizado_en < now() - interval '15 days'
    union all -- Tareas atrasadas (≤7 días amarilla, >7 roja) y próximas (≤3 días baja)
    select 'tarea_atrasada', case when hoy - t.fecha_limite > 7 then 'roja' else 'amarilla' end, 'tarea', t.id, t.proceso_id, coalesce(t.codigo||' · ','')||t.titulo,'Atrasada '||(hoy - t.fecha_limite)||' día(s).', t.responsable
      from sistema_operativo.tareas t where t.estado in ('pendiente','en_curso') and t.fecha_limite < hoy
    union all
    select 'tarea_proxima','baja','tarea', t.id, t.proceso_id, coalesce(t.codigo||' · ','')||t.titulo,'Vence el '||t.fecha_limite||'.', t.responsable
      from sistema_operativo.tareas t where t.estado in ('pendiente','en_curso') and t.fecha_limite between hoy and hoy + 3
    union all -- Indicadores en semáforo rojo/amarillo
    select 'indicador_semaforo', case i.semaforo when 'rojo' then 'roja' else 'amarilla' end, 'indicador', i.id, i.proceso_id, i.codigo||' · '||i.nombre,'Indicador en '||i.semaforo||'.', i.responsable
      from sistema_operativo.indicadores i where i.semaforo in ('rojo','amarillo')
    union all -- Acciones correctivas con verificación vencida (>14 días roja)
    select 'accion_correctiva_vencida', case when hoy - a.fecha_verificacion > 14 then 'roja' else 'amarilla' end, 'accion_correctiva', a.id, a.proceso_id, left(a.descripcion,80),'Verificación vencida hace '||(hoy - a.fecha_verificacion)||' día(s).', a.responsable
      from sistema_operativo.acciones_correctivas a where a.estado <> 'cerrada' and a.fecha_verificacion < hoy
    union all -- No conformidades abiertas hace más de 30 días
    select 'no_conformidad_abierta','amarilla','no_conformidad', n.id, n.proceso_id, left(n.defecto,80),'Abierta desde '||n.fecha||'.', n.responsable
      from sistema_operativo.no_conformidades n where n.estado='abierta' and n.fecha < hoy - 30
    union all -- Riesgos altos (probabilidad alta + impacto alto) sin tratar
    select 'riesgo_alto_sin_tratar','roja','riesgo', r.id, r.proceso_id, r.codigo||' · '||left(r.descripcion,70),'Riesgo alto sin tratamiento.', null
      from sistema_operativo.riesgos r where r.probabilidad='alta' and r.impacto='alto' and r.estado='identificado'
  ) x;

  insert into sistema_operativo.alertas(regla, severidad, entidad_tipo, entidad_id, proceso_id, titulo, detalle, responsable)
  select regla, severidad, tipo, eid, pid, titulo, detalle, resp from _vigentes
  on conflict (regla, entidad_id) where estado = 'abierta'
  do update set severidad = excluded.severidad, titulo = excluded.titulo, detalle = excluded.detalle, responsable = excluded.responsable, actualizada_en = now();
  get diagnostics n_nuevas = row_count;

  update sistema_operativo.alertas a set estado = 'resuelta_auto', actualizada_en = now()
   where a.estado = 'abierta' and not exists (select 1 from _vigentes v where v.regla = a.regla and v.eid = a.entidad_id);
  get diagnostics n_auto = row_count;

  update sistema_operativo.alertas set escalada_en = now()
   where estado = 'abierta' and severidad = 'roja' and escalada_en is null and generada_en < now() - interval '3 days';
  get diagnostics n_esc = row_count;
  return jsonb_build_object('generadas_o_actualizadas', n_nuevas, 'resueltas_solas', n_auto, 'escaladas', n_esc,
    'abiertas', (select count(*) from sistema_operativo.alertas where estado='abierta'));
end $$;
revoke execute on function sistema_operativo.fn_generar_alertas() from public, anon, authenticated;
grant execute on function sistema_operativo.fn_generar_alertas() to service_role;
drop view sistema_operativo.v_propiedad_intelectual;
drop table sistema_operativo.propiedad_intelectual;
