# Para Sara — revisión del resumen diario del Dashboard (SO) · 30-nov-2026

Jennifer pidió que revises esto antes de aplicarlo. **No está aplicado.** Archivo: `sql/2026-11-30_resumen_dashboard_PROPUESTA.sql` (rama `fase1-resumen-diario` de lana-rosa/SO).

**Por qué:** `cache_resumen_negocio` no se actualiza desde el 19-sep-2026 y el Dashboard del SO muestra datos viejos. Se propone una función de base que la recalcula cada día (6:15 a. m. Bogotá) sin depender del Worker. El Worker no se toca.

**Qué necesito que confirmes (ERP):**
1. **Flujo de caja 30 días (actualizado 30-nov):** comprobé contra la caché de septiembre que las *salidas* salen de `gastos_departamentales` (coincide exacto) y las *entradas totales* de `movimientos_caja_departamental` tipo `venta_externa_ingreso` (coincide exacto: 385.000). Las salidas en 0 de hoy son reales (último gasto 14-oct). **Falta:** ¿cómo reparte el Worker las entradas entre efectivo (94.000) y bancos (291.000)? No coincide con el método de pago de las ventas POS.
2. **Ventas «redes»:** se tomó `pedidos_canal_venta` (whatsapp, instagram, facebook, tienda_virtual). ¿Es correcto? ¿Qué estados cuentan como venta?
3. **Fondo Emprender:** «comprometido» se conserva de la caché vieja; ¿de qué tabla se calcula?
4. **CRM y alertas:** la función no los recalcula (conserva los de septiembre). ¿Quién los alimenta?
5. **Inventario crítico:** se cuenta `stock_actual < stock_minimo` en items activos (hoy 39). ¿Coincide con tu criterio?

**Seguridad:** solo lee tablas del ERP y escribe 1 fila del SO; EXECUTE solo para `service_role`. Reversa: `cron.unschedule('so-resumen-dashboard')` y `drop function`.
Después de tu revisión, Jennifer decide «¿Lo aplico?».
