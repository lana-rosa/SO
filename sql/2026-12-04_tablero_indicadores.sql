-- Fase 1 — Tablero de indicadores (PEM-01): historial de mediciones y semáforo automático. APLICADA el 4-dic-2026 (migración so_tablero_indicadores) con el sí de Jennifer; además se revocaron update/delete/truncate a authenticated en mediciones y delete/truncate en alertas.
-- Hoy cada indicador guarda solo «resultado_actual» y un semáforo manual; no hay historial ni tendencia.
-- Regla del semáforo (fija, sin IA): sentido 'mayor' (más es mejor) → verde si valor ≥ meta; amarillo si está dentro de la tolerancia
-- (por defecto 10 % por debajo de la meta); rojo si no. Sentido 'menor' (menos es mejor): verde si valor ≤ meta; amarillo hasta +tolerancia; rojo si no.
alter table sistema_operativo.indicadores
  add column if not exists sentido text not null default 'mayor' check (sentido in ('mayor','menor')),
  add column if not exists tolerancia_pct numeric not null default 10 check (tolerancia_pct >= 0);

create or replace function sistema_operativo.fn_semaforo_indicador(p_valor numeric, p_meta numeric, p_sentido text, p_tol numeric)
returns text language sql immutable set search_path = pg_temp
as $$
  select case
    when p_valor is null or p_meta is null then null
    when p_sentido = 'menor' then case when p_valor <= p_meta then 'verde' when p_valor <= p_meta * (1 + p_tol/100) then 'amarillo' else 'rojo' end
    else case when p_valor >= p_meta then 'verde' when p_valor >= p_meta * (1 - p_tol/100) then 'amarillo' else 'rojo' end
  end
$$;

create table sistema_operativo.indicadores_mediciones (
  id uuid primary key default gen_random_uuid(),
  indicador_id uuid not null references sistema_operativo.indicadores(id) on delete restrict,
  fecha date not null default (now() at time zone 'America/Bogota')::date,
  valor numeric not null,
  nota text,
  registrado_por uuid default auth.uid(),
  creado_en timestamptz not null default now()
);
create index on sistema_operativo.indicadores_mediciones (indicador_id, fecha desc);
alter table sistema_operativo.indicadores_mediciones enable row level security;
create policy so_admin_todo on sistema_operativo.indicadores_mediciones for all to authenticated
  using (sistema_operativo.fn_es_admin_so()) with check (sistema_operativo.fn_es_admin_so());
create policy so_lectura_por_proceso on sistema_operativo.indicadores_mediciones for select to authenticated
  using (exists (select 1 from sistema_operativo.indicadores i where i.id = indicador_id and sistema_operativo.fn_puede_ver_proceso(i.proceso_id)));
revoke all on sistema_operativo.indicadores_mediciones from anon;
grant select, insert on sistema_operativo.indicadores_mediciones to authenticated;
grant select, insert on sistema_operativo.indicadores_mediciones to service_role;

-- Las mediciones son un registro: solo se agregan (una corrección es una medición nueva).
create or replace function sistema_operativo.fn_medicion_bloquear() returns trigger language plpgsql set search_path = pg_temp
as $$ begin raise exception 'Las mediciones no se editan ni se borran: registra una nueva'; end $$;
create trigger trg_medicion_inmutable before update or delete on sistema_operativo.indicadores_mediciones for each row execute function sistema_operativo.fn_medicion_bloquear();
create trigger trg_medicion_no_truncate before truncate on sistema_operativo.indicadores_mediciones for each statement execute function sistema_operativo.fn_medicion_bloquear();
revoke execute on function sistema_operativo.fn_medicion_bloquear() from public, anon, authenticated;

-- Al registrar una medición, si es la más reciente (por fecha), actualiza resultado y semáforo del indicador.
create or replace function sistema_operativo.fn_medicion_actualiza_indicador() returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$ begin
  if new.fecha >= coalesce((select max(m.fecha) from sistema_operativo.indicadores_mediciones m where m.indicador_id = new.indicador_id and m.id <> new.id), new.fecha) then
    update sistema_operativo.indicadores i
       set resultado_actual = new.valor,
           semaforo = coalesce(sistema_operativo.fn_semaforo_indicador(new.valor, i.meta, i.sentido, i.tolerancia_pct), i.semaforo),
           actualizado_en = now()
     where i.id = new.indicador_id;
  end if;
  return new;
end $$;
create trigger trg_medicion_actualiza after insert on sistema_operativo.indicadores_mediciones for each row execute function sistema_operativo.fn_medicion_actualiza_indicador();
revoke execute on function sistema_operativo.fn_medicion_actualiza_indicador() from public, anon, authenticated;
-- REVERSA: drop table sistema_operativo.indicadores_mediciones; drop function sistema_operativo.fn_semaforo_indicador(numeric,numeric,text,numeric), sistema_operativo.fn_medicion_actualiza_indicador(), sistema_operativo.fn_medicion_bloquear(); alter table sistema_operativo.indicadores drop column sentido, drop column tolerancia_pct;
