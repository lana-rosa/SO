-- Fase 1 — Resumen diario del Dashboard SIN el Worker. APLICADA el 30-nov-2026 (migración so_resumen_dashboard_diario + cron so-resumen-dashboard 15 11 * * *) con el sí de Jennifer.
-- Requiere: revisión de Sara (dueña del ERP/Worker), prueba con rollback y el «¿Lo aplico?» de Jennifer.
-- Solo LEE tablas del ERP y escribe la fila 'principal' de sistema_operativo.cache_resumen_negocio.
-- Conserva resumen_crm y alertas_activas actuales (su fuente no está en esta función).
-- Datos aproximados a CONFIRMAR con el ERP antes de aplicar: ver notas [VERIFICAR].
begin;

create or replace function sistema_operativo.fn_refrescar_resumen_negocio()
returns timestamptz language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  hoy date := (now() at time zone 'America/Bogota')::date;
  ini_mes date := date_trunc('month', (now() at time zone 'America/Bogota'))::date;
  ini_ant date := (date_trunc('month', (now() at time zone 'America/Bogota')) - interval '1 month')::date;
  v_ventas jsonb; v_flujo jsonb; v_inv jsonb; v_fondo jsonb; v_ahora timestamptz := now();
begin
  -- Ventas: tienda (POS completadas), redes (pedidos por canal) y clases (academia). [VERIFICAR] que "redes" = whatsapp/instagram/facebook
  v_ventas := jsonb_build_object(
    'tienda', jsonb_build_object(
      'mes_actual',  (select jsonb_build_object('num', count(*), 'total', coalesce(sum(total),0)) from ventas_pos where estado='completada' and (fecha at time zone 'America/Bogota')::date >= ini_mes),
      'mes_anterior',(select jsonb_build_object('num', count(*), 'total', coalesce(sum(total),0)) from ventas_pos where estado='completada' and (fecha at time zone 'America/Bogota')::date >= ini_ant and (fecha at time zone 'America/Bogota')::date < ini_mes),
      'top_producto', null),
    'redes', jsonb_build_object(
      'por_canal', coalesce((select jsonb_agg(jsonb_build_object('canal', canal::text, 'total', t)) from (select canal, sum(total_pedido) t from pedidos_canal_venta where (created_at at time zone 'America/Bogota')::date >= ini_mes group by canal) x),'[]'::jsonb),
      'mes_actual',  (select jsonb_build_object('num', count(*), 'total', coalesce(sum(total_pedido),0)) from pedidos_canal_venta where (created_at at time zone 'America/Bogota')::date >= ini_mes),
      'mes_anterior',(select jsonb_build_object('num', count(*), 'total', coalesce(sum(total_pedido),0)) from pedidos_canal_venta where (created_at at time zone 'America/Bogota')::date >= ini_ant and (created_at at time zone 'America/Bogota')::date < ini_mes)),
    'clases', jsonb_build_object(
      'por_area', '[]'::jsonb,
      'mes_actual',  (select jsonb_build_object('num', count(*), 'total', coalesce(sum(monto),0)) from ventas_academia where fecha >= ini_mes),
      'mes_anterior',(select jsonb_build_object('num', count(*), 'total', coalesce(sum(monto),0)) from ventas_academia where fecha >= ini_ant and fecha < ini_mes)));

  -- Flujo 30 días. Verificado contra la caché de septiembre: SALIDAS = gastos_departamentales (efectivo vs otros métodos) coincide exacto;
  -- ENTRADAS (total) = movimientos_caja_departamental tipo 'venta_externa_ingreso' coincide exacto (385.000 en la ventana de la caché).
  -- DECISIÓN DE JENNIFER (30-nov-2026, relayada por el Orquestador): todas las entradas cuentan como EFECTIVO; bancos = 0 (solo para este resumen; no cambia el ERP, el Worker ni la contabilidad).
  v_flujo := (select jsonb_build_object(
      'periodo', jsonb_build_object('desde', hoy - 30, 'hasta', hoy),
      'efectivo', jsonb_build_object('entradas', e_tot, 'salidas', s_ef),
      'bancos',   jsonb_build_object('entradas', 0, 'salidas', s_tot - s_ef),
      'total_entradas', e_tot, 'total_salidas', s_tot, 'flujo_neto', e_tot - s_tot,
      'fuente', 'entradas: caja departamental (venta_externa_ingreso), todas como efectivo; salidas: gastos departamentales')
    from (select
      coalesce((select sum(monto) from movimientos_caja_departamental where tipo::text = 'venta_externa_ingreso' and (created_at at time zone 'America/Bogota')::date >= hoy-30),0) e_tot,
      coalesce((select sum(monto) from gastos_departamentales where (created_at at time zone 'America/Bogota')::date >= hoy-30),0) s_tot,
      coalesce((select sum(monto) from gastos_departamentales where metodo_pago ilike 'efectivo' and (created_at at time zone 'America/Bogota')::date >= hoy-30),0) s_ef) q);

  -- Inventario crítico: solo la cantidad (el inventario es del ERP; el SO no lo duplica)
  v_inv := jsonb_build_object('total_alertas', (select count(*) from inventario_items where activo and stock_minimo > 0 and stock_actual < stock_minimo), 'items_stock_bajo', '[]'::jsonb);

  -- Fondo Emprender: monto y próximos hitos pendientes; conserva lo comprometido de la caché actual. [VERIFICAR] cómo calcula el ERP lo comprometido
  v_fondo := (select jsonb_build_object(
      'saldo', coalesce(c.fondo_emprender->'saldo','{}'::jsonb) || jsonb_build_object('monto_asignado', f.monto_asignado),
      'proximos_hitos', coalesce((select jsonb_agg(jsonb_build_object('nombre', h.titulo, 'dias_restantes', h.fecha - hoy) order by h.fecha)
                                  from fe_hitos h where h.estado='pendiente' and h.fecha is not null), '[]'::jsonb))
    from fondo_emprender_proyecto f, sistema_operativo.cache_resumen_negocio c where c.id='principal' order by f.created_at desc limit 1);

  update sistema_operativo.cache_resumen_negocio set
    resumen_financiero = jsonb_build_object('ventas', v_ventas, 'flujo_caja_30_dias', v_flujo, 'generado_en', v_ahora),
    inventario_critico = v_inv,
    fondo_emprender = coalesce(v_fondo, fondo_emprender),
    actualizado_en = v_ahora
  where id='principal';
  return v_ahora;
end $$;

-- Mínimo privilegio: solo el trabajo programado (postgres/service_role) la ejecuta
revoke execute on function sistema_operativo.fn_refrescar_resumen_negocio() from public, anon, authenticated;
grant execute on function sistema_operativo.fn_refrescar_resumen_negocio() to service_role;

commit;

-- Trabajo diario (se propone aparte, tras aprobar): 6:15 a. m. Bogotá = 11:15 UTC (cae fuera de sábados 9-7)
-- select cron.schedule('so-resumen-dashboard', '15 11 * * *', $$select sistema_operativo.fn_refrescar_resumen_negocio()$$);
-- REVERSA: select cron.unschedule('so-resumen-dashboard'); drop function sistema_operativo.fn_refrescar_resumen_negocio();
-- Estado: la función corrió una vez el 30-nov (caché actualizada). REVERSA: select cron.unschedule('so-resumen-dashboard'); drop function sistema_operativo.fn_refrescar_resumen_negocio();
