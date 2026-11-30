begin;
do $$ declare pol record; begin
  for pol in select tablename from pg_policies where schemaname='sistema_operativo' and policyname='so_lectura_por_proceso' loop
    execute format('drop policy so_lectura_por_proceso on sistema_operativo.%I', pol.tablename);
  end loop;
end $$;
drop function if exists sistema_operativo.fn_puede_ver_proceso(uuid);
commit;
