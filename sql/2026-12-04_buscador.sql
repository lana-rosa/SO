-- Fase 1 — Buscador global (texto completo de PostgreSQL, español). APLICADA el 4-dic-2026 (migración so_buscador_global) con el sí de Jennifer.
-- SECURITY INVOKER: respeta las políticas RLS; cada persona solo encuentra lo que ya puede ver
-- (administradoras todo; con permiso so-proceso-X solo ese proceso). No guarda nada. Sin extensiones nuevas.
create or replace function sistema_operativo.fn_buscar(p_q text)
returns table (tipo text, id uuid, titulo text, detalle text, proceso_codigo text, rango real)
language sql stable security invoker
set search_path = sistema_operativo, public, pg_temp
as $$
  with q as (select websearch_to_tsquery('spanish', left(btrim(coalesce(p_q,'')), 120)) tsq, left(btrim(coalesce(p_q,'')), 120) txt),
  todo as (
    select 'documento'::text tipo, d.id, d.codigo||' · '||d.nombre titulo, coalesce(d.estado,'') detalle, d.proceso_id,
           to_tsvector('spanish', coalesce(d.codigo,'')||' '||coalesce(d.nombre,'')||' '||coalesce(d.responsable,'')||' '||coalesce(d.aprobador,'')) vec, d.codigo cod from documentos d
    union all select 'proceso', p.id, p.codigo||' · '||p.nombre, coalesce(left(p.objetivo,160),''), p.id,
           to_tsvector('spanish', coalesce(p.codigo,'')||' '||coalesce(p.nombre,'')||' '||coalesce(p.objetivo,'')||' '||coalesce(p.responsable,'')), p.codigo from procesos p
    union all select 'proyecto', y.id, y.codigo||' · '||y.nombre, coalesce(left(y.objetivo,160),''), y.proceso_id,
           to_tsvector('spanish', coalesce(y.codigo,'')||' '||coalesce(y.nombre,'')||' '||coalesce(y.objetivo,'')||' '||coalesce(y.responsable,'')), y.codigo from proyectos y
    union all select 'riesgo', r.id, r.codigo||' · '||left(r.descripcion,80), coalesce(left(r.controles,160),''), r.proceso_id,
           to_tsvector('spanish', coalesce(r.codigo,'')||' '||coalesce(r.descripcion,'')||' '||coalesce(r.categoria,'')||' '||coalesce(r.controles,'')), r.codigo from riesgos r
    union all select 'tarea', t.id, t.codigo||' · '||t.titulo, coalesce(left(t.descripcion,160),''), t.proceso_id,
           to_tsvector('spanish', coalesce(t.codigo,'')||' '||coalesce(t.titulo,'')||' '||coalesce(t.descripcion,'')||' '||coalesce(t.responsable,'')), t.codigo from tareas t
    union all select 'indicador', i.id, i.codigo||' · '||i.nombre, coalesce(left(i.formula,160),''), i.proceso_id,
           to_tsvector('spanish', coalesce(i.codigo,'')||' '||coalesce(i.nombre,'')||' '||coalesce(i.formula,'')||' '||coalesce(i.responsable,'')), i.codigo from indicadores i
    union all select 'no conformidad', n.id, left(n.defecto,90), coalesce(left(n.causa_raiz,160),''), n.proceso_id,
           to_tsvector('spanish', coalesce(n.defecto,'')||' '||coalesce(n.causa_raiz,'')||' '||coalesce(n.decision,'')||' '||coalesce(n.responsable,'')), '' from no_conformidades n
    union all select 'oportunidad de mejora', o.id, left(o.descripcion,90), coalesce(left(o.beneficio_esperado,160),''), o.proceso_id,
           to_tsvector('spanish', coalesce(o.descripcion,'')||' '||coalesce(o.beneficio_esperado,'')||' '||coalesce(o.resultado_obtenido,'')||' '||coalesce(o.responsable,'')), '' from oportunidades_mejora o
    union all select 'línea estratégica', l.id, l.codigo||' · '||l.nombre, coalesce(left(l.descripcion,160),''), null::uuid,
           to_tsvector('spanish', coalesce(l.codigo,'')||' '||coalesce(l.nombre,'')||' '||coalesce(l.descripcion,'')), l.codigo from lineas_estrategicas l
  )
  select t.tipo, t.id, t.titulo, t.detalle, pr.codigo, (ts_rank(t.vec, q.tsq) + case when t.cod <> '' and t.cod ilike '%'||q.txt||'%' then 1 else 0 end)::real
    from todo t cross join q left join procesos pr on pr.id = t.proceso_id
   where length(q.txt) >= 2 and (t.vec @@ q.tsq or (t.cod <> '' and t.cod ilike '%'||q.txt||'%'))
   order by 6 desc, t.titulo limit 40
$$;
revoke execute on function sistema_operativo.fn_buscar(text) from public, anon;
grant execute on function sistema_operativo.fn_buscar(text) to authenticated;
-- REVERSA: drop function sistema_operativo.fn_buscar(text);
