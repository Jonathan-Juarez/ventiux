# Reglas del Proyecto — Ventiux

Complementa el `GEMINI.md` global con las reglas de negocio, flujos e invariantes propios de **Ventiux** que siempre deben respetarse.

## 1. Formato de moneda
* Usar siempre `AppCurrency` / `AppCurrency.formatter` (`lib/core/utils/app_currency.dart`).
* Nunca instanciar `NumberFormat.currency(...)` directamente: los montos omiten `.00` (`$50`, `$0`, `$1,250`) y conservan 2 decimales solo cuando existen centavos (`$50.10`, `$50.50`).

## 2. Privacidad del recibo del cliente vs. vista del vendedor
* **`SaleTicketReceiptSheet`** (recibo compartible para el cliente):
  * **Nunca** mostrar `Ganancia extra` ni `Comisión de terminal`.
  * Si `sale.extraProfit > 0`, distribuir ese monto proporcionalmente dentro del precio mostrado de los artículos pagados (`subtotal > 0`), ajustando centavos en el último para que coincida exacto con el **Total** (sin modificar SQLite).
* **`TicketDetailsSheet`** (vista interna del vendedor):
  * Mantener formato sumatoria: **Productos** (+ sellos y canjes ligados a `sale_id`) → descuentos / `Ganancia extra` → **Total de la venta** → **Pagos y neto recibido** (`Comisión de terminal` en rojo → `Neto recibido` → `Saldo pendiente` en rojo si aplica).

## 3. Comisión de terminal (`sale_payments.fee_amount`)
* El porcentaje (`cardFeePercent`) lo configura el usuario en Ajustes (vacío / `0` = sin comisión).
* Todo cobro o abono con **Tarjeta** congela su `fee_amount` al momento de registrarse (`monto * cardFeePercent / 100`) en `CheckoutSheet` y `DeliverApartadoSheet`.
* `SaleState.netProfit = totalCollected - totalExpenses - totalCardFees`.

## 4. Tarjeta de Jornada (`FinancialSummaryCard`)
* Mantener la tarjeta principal limpia con **3 desgloses independientes y simétricos**:
  1. **Total cobrado** → `Cobrado por método` (sumatoria de `Efectivo`, `Tarjeta` con comisión/neto, `Transferencia`, `Incluye +$X extra` por método y `Total cobrado` al final).
  2. **Ganancia neta** → `Detalle de ganancia` (sumatoria general: `Cobrado en productos` + `Ganancia extra` si aplica, `Inversión` y `Comisión de terminal` en rojo `colorScheme.error`, y `Ganancia neta` al final).
  3. **Inversión** → `InvestmentSheet`.
* No volver a encimar subtextos ni las 3 tarjetitas de método de pago fuera del sheet.
* Toda cifra que **reste dinero** en los resúmenes se muestra en rojo (`colorScheme.error`).

## 5. Tarjeta de lealtad y regalos / cortesías
* En `ProductFormSheet`, la tarjeta de lealtad solo pide la **meta numérica** (`loyalty_goal >= 2`). No reintroducir el campo `Etiqueta (opcional)`.
* Al canjear (en `CheckoutSheet` o desde `CustomersSheet`), el vendedor elige **qué producto y cuántas piezas regalar** (`sourceProductId` = producto de sellos, `productId` = producto entregado descontando su stock real).
* Cortesías manuales usan `unitsRedeemed: 0` → `(Regalo)`; canjes de lealtad usan `unitsRedeemed > 0` → `(Regalo · Lealtad)`. Ambos se guardan con `unit_price: 0`, `unit_cost` real, descuentan stock (salvo `Pedido`) y **no** suman sellos.
* **No** agregar un botón «Deshacer último canje»: la única fuente de verdad es el ticket (`deleteSale` revierte stock y `customer_loyalty_redemptions` por `sale_id`).
* En `EditTicketSheet`, mantener separados `_items` (`unitPrice > 0`) y `_giftItems` (`unitPrice <= 0`), sumando ambos en `_originalQty` para no romper stock ni combos.

## 6. Transferencia bancaria y QR local
* Reutilizar `BankTransferCard` (`transfer_info_card.dart`) en Ajustes (vista previa en vivo) y al cobrar por transferencia.
* Usar la etiqueta **`Concepto`** (nunca *Nota para quien transfiere*).
* En `AppSettings.copyableTransferText`: **18 dígitos** → `CLABE: ...`, **16 dígitos** → `Tarjeta: ...`, otro caso → `Cuenta: ...`.
* El QR se genera localmente con `pw.Barcode.qrCode()` (sin paquetes extra) y siempre envuelto en `SingleChildScrollView` con tamaño adaptado en horizontal.

## 7. Formularios y detalles
* En `CheckoutSheet`, mantener **Regalo / cortesía**, **Ganancia extra** y **Nota** dentro del bloque desplegable **`Más opciones`**.
* En `ProductDetailsSheet` y `ComboDetailsSheet`, exponer Editar/Eliminar mediante `AppMoreMenu` en el parámetro `headerAction` de `BottomSheetFormat.show`.
* Mantener `hintText` y mensajes de `validator` breves para que nunca se trunquen.

## 8. Datos locales, rendimiento y entorno
* SQLite por cuenta: `food_sales_<uid>.db` (versión actual **v15**). Cualquier cambio de esquema requiere subir `version` y agregar `if (oldVersion < N)` en `database_helper.dart`.
* `SharedPreferences` aislado por prefijo de usuario (`SettingsNotifier`).
* Respaldo en la nube: **Supabase Storage** (bucket privado `backups`, `{uid}/backup.zip`, cooldown de 24h en servidor). En una instalación vacía solo restaurar automáticamente; nunca subir sobre la nube.
* Imágenes de producto en **WebP `800×800` q80**; usar `cacheWidth` en `Image.file` y evitar `File.existsSync()` en `build()`.
* `glassBlurProvider` apagado por defecto (modo ligero).
* Supabase remoto: proyecto `qlnskykyomywenkeimpq` (`public.user_subscriptions` con RLS estricto, Edge Functions `stripe-webhook` y `delete-account`). Documentos legales en `docs/privacidad.md` y `docs/terminos.md`.
* En este entorno Windows, ejecutar `flutter analyze`, `flutter test` y comandos `git` de escritura con `BypassSandbox: true`.
