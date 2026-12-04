-- Fase 1 — Motor de alertas determinístico con semáforo. APLICADA el 4-dic-2026 (migración so_motor_alertas) con el sí de Jennifer. La tarea diaria (cron) NO está activada.
-- Reglas fijas (sin IA). Corre una vez al día a las 6:30 a. m. hora de Bogotá (11:30 UTC; fuera de sábados 9-7).
-- Semáforo: baja / amarilla / roja. Escalamiento: roja abierta >3 días queda marcada «escalada» (el aviso al suplente
-- depende de decisiones de la Dirección: suplentes y canal de aviso; por ahora solo se marca y se ve en el SO).
-- Cierre: solo administradoras, con nota (≥10 caracteres) y evidencia opcional (evidencias.id). Una alerta cerrada no se modifica.
create table sistema_operativo.alertas (
  id uuid primary key default gen_random_uuid(),
  regla text not null,
  severidad text not null check (severidad in ('baja','amarilla','roja')),
  entidad_tipo text not null,
  entidad_id uuid not null,
  proceso_id uuid references sistema_operativo.procesos(id),
  titulo text not null,
  detalle text,
  responsable text,
  estado text not null default 'abierta' check (estado in ('abierta','cerrada','resuelta_auto')),
  generada_en timestamptz not null default now(),
  actualizada_en timestamptz not null default now(),
  escalada_en timestamptz,
  cerrada_en timestamptz,
  cerrada_por uuid,
  nota_cierre text,
  evidencia_id uuid references sistema_operativo.evidencias(id)
);
create unique index alertas_abierta_unica on sistema_operativo.alertas (regla, entidad_id) where estado = 'abierta';
create index alertas_estado_sev on sistema_operativo.alertas (estado, severidad);
alter table sistema_operativo.alertas enable row level security;
create policy so_admin_todo on sistema_operativo.alertas for all to authenticated
  using (sistema_operativo.fn_es_admin_so()) with check (sistema_operativo.fn_es_admin_so());
create policy so_lectura_por_proceso on sistema_operativo.alertas for select to authenticated
  using (proceso_id is not null and sistema_operativo.fn_puede_ver_proceso(proceso_id));
revoke all on sistema_operativo.alertas from anon;
grant select, update on sistema_operativo.alertas to authenticated;
grant select, insert, update on sistema_operativo.alertas to service_role;

create or replace function sistema_operativo.fn_alertas_proteger()
returns trigger language plpgsql set search_path = pg_temp
as $$ begin
  if tg_op = 'DELETE' then raise exception 'Las alertas no se borran'; end if;
  if old.estado = 'cerrada' then raise exception 'Una alerta cerrada no se modifica'; end if;
  if new.estado = 'cerrada' and (coalesce(length(btrim(new.nota_cierre)),0) < 10) then
    raise exception 'Para cerrar una alerta escribe una nota de cierre (mínimo 10 caracteres)'; end if;
  return new;
end $$;
create trigger trg_alertas_proteger before update or delete on sistema_operativo.alertas for each row execute function sistema_operativo.fn_alertas_proteger();
revoke execute on function sistema_operativo.fn_alertas_proteger() from public, anon, authenticated;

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

-- Cierre con nota (y evidencia opcional). Solo administradoras (lo exige la política RLS).
create or replace function sistema_operativo.fn_cerrar_alerta(p_id uuid, p_nota text, p_evidencia uuid default null)
returns void language plpgsql security invoker set search_path = sistema_operativo, public, pg_temp
as $$ begin
  update alertas set estado='cerrada', cerrada_en=now(), cerrada_por=auth.uid(), nota_cierre=p_nota, evidencia_id=p_evidencia, actualizada_en=now()
   where id = p_id and estado = 'abierta';
  if not found then raise exception 'No se pudo cerrar: la alerta no existe, ya está cerrada o no tienes permiso'; end if;
end $$;
revoke execute on function sistema_operativo.fn_cerrar_alerta(uuid,text,uuid) from public, anon;
grant execute on function sistema_operativo.fn_cerrar_alerta(uuid,text,uuid) to authenticated;

-- Tarea diaria (se propone aparte, tras aprobar): select cron.schedule('so-alertas-diarias', '30 11 * * *', $$select sistema_operativo.fn_generar_alertas()$$);
-- REVERSA: select cron.unschedule('so-alertas-diarias'); drop function sistema_operativo.fn_cerrar_alerta(uuid,text,uuid), sistema_operativo.fn_generar_alertas(), sistema_operativo.fn_alertas_proteger(); drop table sistema_operativo.alertas;
