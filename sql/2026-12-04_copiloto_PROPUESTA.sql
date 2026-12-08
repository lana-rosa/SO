-- Copiloto gerencial (piloto de 2 semanas con la API de Anthropic abierta por Sara a nombre del negocio). APLICADA el 8-dic-2026 con sí de Jennifer (migración so_copiloto_tablas); prueba previa con rollback OK.
-- Solo lectura sobre los datos del SO. Aquí: configuración con tope y registro de consultas.
-- El tope se mide en TOKENS (no en dinero, porque no verifiqué precios): Sara lo fija según el tope que ponga en la consola de Anthropic.
create table sistema_operativo.copiloto_config (
  id boolean primary key default true check (id),            -- una sola fila
  activo boolean not null default false,                      -- apagado hasta que Sara lo encienda
  modelo text not null default 'claude-haiku-5-5',
  tope_tokens_mes bigint not null default 300000,
  max_preguntas_dia_por_persona int not null default 20,
  actualizado_en timestamptz not null default now()
);
insert into sistema_operativo.copiloto_config default values;
create table sistema_operativo.copiloto_consultas (
  id uuid primary key default gen_random_uuid(),
  usuario uuid,
  pregunta text not null,
  respuesta text,
  fuentes jsonb,
  tokens_entrada int not null default 0,
  tokens_salida int not null default 0,
  error text,
  creado_en timestamptz not null default now()
);
create index on sistema_operativo.copiloto_consultas (creado_en);
alter table sistema_operativo.copiloto_config enable row level security;
alter table sistema_operativo.copiloto_consultas enable row level security;
create policy so_admin_todo on sistema_operativo.copiloto_config for all to authenticated using (sistema_operativo.fn_es_admin_so()) with check (sistema_operativo.fn_es_admin_so());
create policy so_lectura_config on sistema_operativo.copiloto_config for select to authenticated using (true);   -- para saber si el copiloto está activo
create policy so_admin_leer on sistema_operativo.copiloto_consultas for select to authenticated using (sistema_operativo.fn_es_admin_so());
revoke all on sistema_operativo.copiloto_config, sistema_operativo.copiloto_consultas from anon;
revoke all on sistema_operativo.copiloto_consultas from authenticated;
grant select on sistema_operativo.copiloto_consultas to authenticated;
revoke all on sistema_operativo.copiloto_config from authenticated;
grant select, update on sistema_operativo.copiloto_config to authenticated;
grant select, insert on sistema_operativo.copiloto_consultas to service_role;
grant select on sistema_operativo.copiloto_config to service_role;
-- El registro solo se agrega (auditoría): nadie lo edita ni lo borra.
create or replace function sistema_operativo.fn_consulta_bloquear() returns trigger language plpgsql set search_path = pg_temp
as $$ begin raise exception 'El registro de consultas no se edita ni se borra'; end $$;
create trigger trg_consulta_inmutable before update or delete on sistema_operativo.copiloto_consultas for each row execute function sistema_operativo.fn_consulta_bloquear();
revoke execute on function sistema_operativo.fn_consulta_bloquear() from public, anon, authenticated;
-- Uso del mes y de hoy (lo lee la función del copiloto con su llave de servicio).
create or replace function sistema_operativo.fn_copiloto_uso(p_usuario uuid)
returns jsonb language sql stable security definer set search_path = public, pg_temp
as $$ select jsonb_build_object(
  'tokens_mes', coalesce((select sum(tokens_entrada + tokens_salida) from sistema_operativo.copiloto_consultas where creado_en >= date_trunc('month', now() at time zone 'America/Bogota') at time zone 'America/Bogota'),0),
  'preguntas_hoy', (select count(*) from sistema_operativo.copiloto_consultas where usuario = p_usuario and creado_en >= date_trunc('day', now() at time zone 'America/Bogota') at time zone 'America/Bogota')) $$;
revoke execute on function sistema_operativo.fn_copiloto_uso(uuid) from public, anon, authenticated;
grant execute on function sistema_operativo.fn_copiloto_uso(uuid) to service_role;
-- REVERSA: drop function sistema_operativo.fn_copiloto_uso(uuid), sistema_operativo.fn_consulta_bloquear(); drop table sistema_operativo.copiloto_consultas, sistema_operativo.copiloto_config;
