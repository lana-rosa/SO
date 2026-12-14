-- APLICADA el 14-dic-2026 con sí de Jennifer (migración so_propiedad_intelectual); prueba previa con rollback OK.
-- Propiedad intelectual (marcas, diseños, derechos de autor…) con avisos a las administradoras. Encargo de Jennifer (8-dic-2026, vía Orquestador).
-- Los DATOS reales (titular, números de certificado) NO van en este repositorio público: se cargan directo en la base.
-- Avisos (motor de alertas diario, 6:30 Bogotá): hito = apertura de la ventana de renovación (si se renueva) o vencimiento (si no).
--   12 meses antes → baja · 6 meses antes → amarilla · 1 mes antes → roja · ventana abierta (renovables) → roja hasta el fin de la gracia.
--   Cada aviso sale UNA vez por etapa: si una administradora lo cierra con nota, no vuelve hasta la etapa siguiente.
create table sistema_operativo.propiedad_intelectual (
  id uuid primary key default gen_random_uuid(),
  tipo text not null check (tipo in ('marca','diseno_industrial','derecho_autor','patente','nombre_dominio','otro')),
  nombre text not null,
  numero_certificado text,
  expediente text,
  resolucion text,
  clases text,
  titular text,
  fecha_inicio date,
  fecha_vencimiento date not null,
  renovable boolean not null,
  meses_ventana_antes int not null default 6 check (meses_ventana_antes between 0 and 24),
  meses_gracia int not null default 6 check (meses_gracia between 0 and 24),
  enlace_pdf text check (enlace_pdf is null or enlace_pdf ~* '^https://'),
  notas text,
  estado text not null default 'vigente' check (estado in ('vigente','en_tramite','en_renovacion','vencido','abandonado')),
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);
alter table sistema_operativo.propiedad_intelectual enable row level security;
create policy so_admin_todo on sistema_operativo.propiedad_intelectual for all to authenticated
  using (sistema_operativo.fn_es_admin_so()) with check (sistema_operativo.fn_es_admin_so());
revoke all on sistema_operativo.propiedad_intelectual from anon, authenticated;
grant select, insert, update on sistema_operativo.propiedad_intelectual to authenticated;   -- sin borrar: se marca «abandonado»
grant select on sistema_operativo.propiedad_intelectual to service_role;

-- Fechas clave (para la pantalla y los avisos).
create or replace view sistema_operativo.v_propiedad_intelectual with (security_invoker = true) as
select p.*,
  case when p.renovable then (p.fecha_vencimiento - make_interval(months => p.meses_ventana_antes))::date end as ventana_desde,
  case when p.renovable then (p.fecha_vencimiento + make_interval(months => p.meses_gracia))::date end as gracia_hasta,
  case when p.renovable then (p.fecha_vencimiento - make_interval(months => p.meses_ventana_antes))::date else p.fecha_vencimiento end as hito
from sistema_operativo.propiedad_intelectual p;
revoke all on sistema_operativo.v_propiedad_intelectual from anon;
grant select on sistema_operativo.v_propiedad_intelectual to authenticated, service_role;

-- Motor de alertas: igual al vigente + la regla de propiedad intelectual (bloque marcado «PI»).
create or replace function sistema_operativo.fn_generar_alertas()
returns jsonb language plpgsql security definer set search_path = public, pg_temp
as $function$
declare hoy date := (now() at time zone 'America/Bogota')::date; n_nuevas int; n_auto int; n_esc int;
begin
  drop table if exists pg_temp._vigentes;
  create temporary table _vigentes on commit drop as
  select * from (
    select 'documento_por_vencer' regla, case when d.fecha_vencimiento - hoy <= 7 then 'roja' else 'amarilla' end severidad, 'documento' tipo, d.id eid, d.proceso_id pid,
           d.codigo||' vence el '||d.fecha_vencimiento titulo, 'Documento vigente próximo a vencer: revisar y renovar.' detalle, d.responsable resp
      from sistema_operativo.documentos d where d.estado='vigente' and d.fecha_vencimiento between hoy and hoy + 30
    union all select 'documento_en_revision_largo','amarilla','documento', d.id, d.proceso_id, d.codigo||' lleva más de 15 días en revisión','Aprobar o devolver a borrador.', d.responsable
      from sistema_operativo.documentos d where d.estado='en_revision' and d.actualizado_en < now() - interval '15 days'
    union all select 'tarea_atrasada', case when hoy - t.fecha_limite > 7 then 'roja' else 'amarilla' end, 'tarea', t.id, t.proceso_id, coalesce(t.codigo||' · ','')||t.titulo,'Atrasada '||(hoy - t.fecha_limite)||' día(s).', t.responsable
      from sistema_operativo.tareas t where t.estado in ('pendiente','en_curso') and t.fecha_limite < hoy
    union all select 'tarea_proxima','baja','tarea', t.id, t.proceso_id, coalesce(t.codigo||' · ','')||t.titulo,'Vence el '||t.fecha_limite||'.', t.responsable
      from sistema_operativo.tareas t where t.estado in ('pendiente','en_curso') and t.fecha_limite between hoy and hoy + 3
    union all select 'indicador_semaforo', case i.semaforo when 'rojo' then 'roja' else 'amarilla' end, 'indicador', i.id, i.proceso_id, i.codigo||' · '||i.nombre,'Indicador en '||i.semaforo||'.', i.responsable
      from sistema_operativo.indicadores i where i.semaforo in ('rojo','amarillo')
    union all select 'accion_correctiva_vencida', case when hoy - a.fecha_verificacion > 14 then 'roja' else 'amarilla' end, 'accion_correctiva', a.id, a.proceso_id, left(a.descripcion,80),'Verificación vencida hace '||(hoy - a.fecha_verificacion)||' día(s).', a.responsable
      from sistema_operativo.acciones_correctivas a where a.estado <> 'cerrada' and a.fecha_verificacion < hoy
    union all select 'no_conformidad_abierta','amarilla','no_conformidad', n.id, n.proceso_id, left(n.defecto,80),'Abierta desde '||n.fecha||'.', n.responsable
      from sistema_operativo.no_conformidades n where n.estado='abierta' and n.fecha < hoy - 30
    union all select 'riesgo_alto_sin_tratar','roja','riesgo', r.id, r.proceso_id, r.codigo||' · '||left(r.descripcion,70),'Riesgo alto sin tratamiento.', null
      from sistema_operativo.riesgos r where r.probabilidad='alta' and r.impacto='alto' and r.estado='identificado'
    -- PI: propiedad intelectual (solo administradoras: proceso_id null).
    union all select e.regla, e.sev, 'propiedad_intelectual', e.id, null::uuid, e.titulo, e.detalle, null::text
      from (
        select v.id,
          case when v.renovable and hoy >= v.ventana_desde then 'pi_ventana_abierta'
               when hoy >= (v.hito - interval '1 month')::date then 'pi_1_mes'
               when hoy >= (v.hito - interval '6 months')::date then 'pi_6_meses'
               else 'pi_12_meses' end regla,
          case when v.renovable and hoy >= v.ventana_desde then 'roja'
               when hoy >= (v.hito - interval '1 month')::date then 'roja'
               when hoy >= (v.hito - interval '6 months')::date then 'amarilla' else 'baja' end sev,
          case when v.renovable and hoy >= v.ventana_desde then 'Ya se puede renovar: '||v.nombre
               when v.renovable then 'Se acerca la renovación: '||v.nombre
               else 'Se acerca el vencimiento: '||v.nombre end titulo,
          case when v.renovable then 'Renovación desde el '||to_char(v.ventana_desde,'DD-MM-YYYY')||'; vence el '||to_char(v.fecha_vencimiento,'DD-MM-YYYY')||'; gracia hasta el '||to_char(v.gracia_hasta,'DD-MM-YYYY')||'.'
               else 'Vence el '||to_char(v.fecha_vencimiento,'DD-MM-YYYY')||' y NO se renueva: revisar con la abogada cómo seguir protegiéndolo.' end detalle
        from sistema_operativo.v_propiedad_intelectual v
        where v.estado in ('vigente','en_renovacion','en_tramite')
          and hoy >= (v.hito - interval '12 months')::date
          and hoy <= case when v.renovable then v.gracia_hasta else v.fecha_vencimiento end
      ) e
      where not exists (select 1 from sistema_operativo.alertas c where c.regla = e.regla and c.entidad_id = e.id and c.estado = 'cerrada')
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
end $function$;
revoke execute on function sistema_operativo.fn_generar_alertas() from public, anon, authenticated;
grant execute on function sistema_operativo.fn_generar_alertas() to service_role;
