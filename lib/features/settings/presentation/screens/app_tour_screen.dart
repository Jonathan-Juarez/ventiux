import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/tonal_pill.dart';
import '../../../../core/widgets/display/badge_format.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';

const _hasSeenTourKey = 'settings_has_seen_tour';

// Guía inicial interactiva en pantalla completa con los flujos reales de la app
class AppTourScreen extends StatefulWidget {
  final bool isFirstLaunch;

  const AppTourScreen({super.key, this.isFirstLaunch = false});

  static Future<bool> hasSeenTour() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasSeenTourKey) ?? false;
  }

  static Future<void> markTourSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasSeenTourKey, true);
  }

  static Future<void> show(BuildContext context, {bool isFirstLaunch = false}) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AppTourScreen(isFirstLaunch: isFirstLaunch)),
    );
  }

  @override
  State<AppTourScreen> createState() => _AppTourScreenState();
}

class _TourStep {
  final IconData icon;
  final String title;
  final String description;
  final String? hint;
  final Widget preview;
  final bool customContainer;

  const _TourStep({
    required this.icon,
    required this.title,
    required this.description,
    this.hint,
    required this.preview,
    this.customContainer = false,
  });
}

class _AppTourScreenState extends State<AppTourScreen> {
  final _pageController = PageController();
  int _index = 0;

  static final _steps = [
    const _TourStep(
      icon: AppIcons.inventory,
      title: 'Productos y pedidos',
      description: 'Registra productos con foto, precio, costo y stock. Si no alcanza el inventario, la app cambia automáticamente a Pedido y descuenta stock solo al entregar.',
      hint: 'Prueba tocar + hasta superar el stock disponible (2)',
      preview: _ProductsInteractivePreview(),
    ),
    const _TourStep(
      icon: AppIcons.layers,
      title: 'Combos y paquetes',
      description: 'Combo agrupa productos distintos a un precio especial. Paquete baja el precio al llevar varias unidades del mismo producto. Ambos se aplican solos en el carrito.',
      hint: 'Prueba ambos ejemplos para ver cómo cambia el total',
      preview: _CombosInteractivePreview(),
    ),
    const _TourStep(
      icon: AppIcons.sales,
      title: 'Jornadas, pedidos y cobros',
      description: 'Organiza ventas por jornada con entrega (Entregado, Apartado o Pedido) y pago (Contado, Abono o Pendiente). Los pedidos solo pueden entregarse cuando ya hay stock.',
      hint: 'Toca los filtros para ver cómo se separan los estados',
      preview: _SalesInteractivePreview(),
    ),
    const _TourStep(
      icon: AppIcons.receipt,
      title: 'Cierre, comparativa y PDF',
      description: 'Al finalizar una jornada (desde el menú o tocando Activa) cuenta tu efectivo para ver el cuadre. También puedes comparar dos jornadas y exportar reportes o catálogo en PDF.',
      hint: 'Elige un monto contado para ver el cuadre en vivo',
      preview: _CloseInteractivePreview(),
    ),
    const _TourStep(
      icon: AppIcons.bell,
      title: 'Recordatorios automáticos',
      description: 'Recibe recordatorios programados en tu hora local: respaldo cada 14 días, pedidos diarios hasta entregarlos y saldos pendientes cada 3 días desde la fecha del cobro.',
      hint: 'Toca el aviso de ejemplo para marcarlo como leído',
      preview: _NotificationsInteractivePreview(),
      customContainer: true,
    ),
    const _TourStep(
      icon: AppIcons.settings,
      title: 'Clientes y respaldos',
      description: 'Todo funciona sin internet en tu teléfono. Guarda clientes frecuentes con historial, define tu stock mínimo global, cambia de tema y respalda tus datos en un archivo ZIP.',
      preview: _BackupPreview(),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await AppTourScreen.markTourSeen();
    if (mounted) Navigator.of(context).pop();
  }

  void _next() {
    if (_index >= _steps.length - 1) {
      _finish();
      return;
    }
    _pageController.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  void _prev() {
    if (_index <= 0) return;
    _pageController.previousPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _steps.length - 1;
    final bottomPadding = ScaffoldFormat.bottomPadding(context);

    return PopScope(
      canPop: !widget.isFirstLaunch,
      child: ScaffoldFormat(
        showBackButton: !widget.isFirstLaunch,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: TextButton(onPressed: _finish, child: const Text('Omitir')),
          ),
        ],
        body: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _steps.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final step = _steps[i];
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (step.customContainer)
                            step.preview
                          else
                            ContainerFormat(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: step.preview,
                            ),
                          if (step.hint != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              step.hint!,
                              style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.primary),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppIcon(step.icon, size: 20, color: context.colorScheme.primary),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  step.title,
                                  style: context.textTheme.headlineSmall,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            step.description,
                            style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurfaceVariant),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, bottomPadding),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _steps.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _index ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? context.colorScheme.primary : AppColor.tonalBorder(context),
                            borderRadius: AppSpacing.borderPill,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      if (_index > 0) ...[
                        Expanded(
                          child: ButtonFormat(
                            label: 'Anterior',
                            variant: ButtonFormatVariant.secondary,
                            isExpanded: true,
                            onPressed: _prev,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Expanded(
                        child: ButtonFormat(
                          label: isLast ? 'Comenzar' : 'Siguiente',
                          isExpanded: true,
                          onPressed: _next,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductsInteractivePreview extends StatefulWidget {
  const _ProductsInteractivePreview();

  @override
  State<_ProductsInteractivePreview> createState() => _ProductsInteractivePreviewState();
}

class _ProductsInteractivePreviewState extends State<_ProductsInteractivePreview> {
  static const _stock = 2;
  int _qty = 0;

  @override
  Widget build(BuildContext context) {
    final remaining = _stock - _qty;
    final isOrder = _qty > _stock;
    final label = isOrder
        ? 'Como pedido'
        : (remaining <= 0 ? 'Sin stock' : '$remaining ${remaining == 1 ? "unidad" : "unidades"}');
    final labelColor = isOrder
        ? AppColor.orderDot(context)
        : (remaining <= 0 ? AppColor.closedDot(context) : context.colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pastel de chocolate', style: context.textTheme.titleSmall),
                Text('\$180.00', style: context.textTheme.bodySmall),
              ],
            ),
            Text(label, style: context.textTheme.labelSmall?.copyWith(color: labelColor, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_qty == 0)
          SizedBox(
            height: 36,
            child: Material(
              color: AppColor.tonalBg(context),
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.borderPill,
                side: BorderSide(color: AppColor.tonalBorder(context)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _qty = 1),
                child: Center(child: Text('Agregar', style: context.textTheme.labelMedium)),
              ),
            ),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton.filledTonal(
                style: IconButton.styleFrom(backgroundColor: AppColor.tonalBg(context)),
                icon: AppIcon(AppIcons.minus, size: 16, color: context.colorScheme.error),
                onPressed: () => setState(() => _qty = _qty > 0 ? _qty - 1 : 0),
              ),
              Text(
                '$_qty',
                style: context.textTheme.titleSmall?.copyWith(
                  color: isOrder ? AppColor.orderDot(context) : AppColor.navActiveFg(context),
                ),
              ),
              IconButton.filledTonal(
                style: IconButton.styleFrom(backgroundColor: AppColor.tonalBg(context)),
                icon: AppIcon(AppIcons.plus, size: 16, color: context.colorScheme.onSurface),
                onPressed: () => setState(() => _qty = _qty < 5 ? _qty + 1 : 0),
              ),
            ],
          ),
      ],
    );
  }
}

class _CombosInteractivePreview extends StatefulWidget {
  const _CombosInteractivePreview();

  @override
  State<_CombosInteractivePreview> createState() => _CombosInteractivePreviewState();
}

class _CombosInteractivePreviewState extends State<_CombosInteractivePreview> {
  bool _comboApplied = true;
  int _packQty = 1;

  @override
  Widget build(BuildContext context) {
    final packTotal = (_packQty ~/ 2) * 25.0 + (_packQty % 2) * 15.0;
    final packSaved = _packQty * 15.0 - packTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppIcon(AppIcons.layers, size: 16, color: context.colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text('Combo · productos distintos', style: context.textTheme.labelMedium)),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Café (\$30) + Pan (\$25)', style: context.textTheme.titleSmall),
            Text(
              _comboApplied ? '\$45.00' : '\$55.00',
              style: context.textTheme.titleSmall?.copyWith(
                color: _comboApplied ? context.colorScheme.primary : context.colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                _comboApplied ? 'Ahorras \$10.00 al llevar ambos' : 'Precio normal por separado',
                style: context.textTheme.labelSmall?.copyWith(
                  color: _comboApplied ? AppColor.activeDot(context) : context.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            TonalPill(
              label: _comboApplied ? 'Quitar' : 'Juntar',
              onTap: () => setState(() => _comboApplied = !_comboApplied),
            ),
          ],
        ),
        Divider(height: AppSpacing.md, color: AppColor.divider(context)),
        Row(
          children: [
            AppIcon(AppIcons.package, size: 16, color: context.colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text('Paquete · mismo producto', style: context.textTheme.labelMedium)),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Galleta (\$15)', style: context.textTheme.titleSmall),
                Text(
                  'Paquete: 2× \$25.00',
                  style: context.textTheme.labelSmall?.copyWith(color: AppColor.activeDot(context)),
                ),
              ],
            ),
            Text(
              '\$${packTotal.toStringAsFixed(2)}',
              style: context.textTheme.titleSmall?.copyWith(
                color: packSaved > 0 ? context.colorScheme.primary : context.colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                packSaved > 0 ? 'Ahorras \$${packSaved.toStringAsFixed(2)}' : 'Agrega 2 para activar paquete',
                style: context.textTheme.labelSmall?.copyWith(
                  color: packSaved > 0 ? AppColor.activeDot(context) : context.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColor.tonalBg(context),
                    minimumSize: const Size(32, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: AppIcon(AppIcons.minus, size: 14, color: context.colorScheme.error),
                  onPressed: _packQty > 1 ? () => setState(() => _packQty--) : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: Text('$_packQty', style: context.textTheme.titleSmall),
                ),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColor.tonalBg(context),
                    minimumSize: const Size(32, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: AppIcon(AppIcons.plus, size: 14, color: context.colorScheme.onSurface),
                  onPressed: _packQty < 4 ? () => setState(() => _packQty++) : null,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _SalesInteractivePreview extends StatefulWidget {
  const _SalesInteractivePreview();

  @override
  State<_SalesInteractivePreview> createState() => _SalesInteractivePreviewState();
}

class _SalesInteractivePreviewState extends State<_SalesInteractivePreview> {
  String _filter = 'Todos';

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Entregados', AppIcons.receipt, AppColor.activeDot(context), 'Entregado', 'Efectivo', false),
      ('Apartados', AppIcons.bookmark, AppColor.pendingDot(context), 'Apartado', 'Debe \$120.00', true),
      ('Pedidos', AppIcons.package, AppColor.orderDot(context), 'Sin stock', 'Debe \$180.00', true),
    ];
    final visible = _filter == 'Todos' ? rows : rows.where((r) => r.$1 == _filter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (key, count) in [('Todos', 3), ('Pedidos', 1), ('Apartados', 1), ('Entregados', 1)]) ...[
                ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(key),
                      const SizedBox(width: 5),
                      BadgeFormat.count(count: count, selected: _filter == key),
                    ],
                  ),
                  selected: _filter == key,
                  showCheckmark: false,
                  selectedColor: context.colorScheme.onSurface,
                  labelStyle: TextStyle(
                    color: _filter == key ? context.colorScheme.surface : context.colorScheme.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  backgroundColor: AppColor.tonalBg(context),
                  side: BorderSide(color: AppColor.tonalBorder(context)),
                  onSelected: (v) {
                    if (v) setState(() => _filter = key);
                  },
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var i = 0; i < visible.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                AppIcon(visible[i].$2, size: 17, color: visible[i].$3),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: StatusIndicator(
                    label: visible[i].$4,
                    dotColor: visible[i].$1 == 'Pedidos' ? AppColor.closedDot(context) : visible[i].$3,
                  ),
                ),
                Text(
                  visible[i].$5,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: visible[i].$6 ? context.colorScheme.error : context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (i < visible.length - 1) Divider(height: 1, color: AppColor.divider(context)),
        ],
      ],
    );
  }
}

class _CloseInteractivePreview extends StatefulWidget {
  const _CloseInteractivePreview();

  @override
  State<_CloseInteractivePreview> createState() => _CloseInteractivePreviewState();
}

class _CloseInteractivePreviewState extends State<_CloseInteractivePreview> {
  static const _expected = 1200.0;
  double _counted = 1200.0;

  @override
  Widget build(BuildContext context) {
    final diff = _counted - _expected;
    final isExact = diff.abs() < 0.01;
    final statusColor = isExact || diff > 0 ? context.colorScheme.primary : context.colorScheme.error;
    final statusLabel = isExact
        ? 'Exacto'
        : '${diff > 0 ? "Sobrante +\$" : "Faltante -\$"}${diff.abs().toStringAsFixed(0)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Efectivo esperado', style: context.textTheme.bodySmall),
            Text('\$1,200.00', style: context.textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Cuadre de caja', style: context.textTheme.labelMedium),
            Text(statusLabel, style: context.textTheme.labelMedium?.copyWith(color: statusColor)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final amount in [1150.0, 1200.0, 1250.0])
              TonalPill(
                label: '\$${amount.toStringAsFixed(0)}',
                onTap: () => setState(() => _counted = amount),
              ),
          ],
        ),
      ],
    );
  }
}

class _NotificationsInteractivePreview extends StatefulWidget {
  const _NotificationsInteractivePreview();

  @override
  State<_NotificationsInteractivePreview> createState() => _NotificationsInteractivePreviewState();
}

class _NotificationsInteractivePreviewState extends State<_NotificationsInteractivePreview> {
  bool _isRead = false;

  @override
  Widget build(BuildContext context) {
    final unread = !_isRead;
    return ContainerFormat(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => setState(() => _isRead = !_isRead),
      child: Opacity(
        opacity: unread ? 1.0 : 0.62,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              AppIcons.package,
              size: 20,
              color: unread ? AppColor.orderDot(context) : context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (unread) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: context.colorScheme.primary, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Expanded(
                        child: Text(
                          'Pedido listo para entregar · María',
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Ya tienes stock suficiente para entregar este pedido.', style: context.textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(unread ? 'Sin leer · Toca para leer' : 'Leída · Toca para restablecer', style: context.textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupPreview extends StatelessWidget {
  const _BackupPreview();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppIcon(AppIcons.user, size: 18, color: context.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text('Clientes frecuentes', style: context.textTheme.titleSmall)),
            Text('Historial', style: context.textTheme.labelSmall?.copyWith(color: context.colorScheme.primary)),
          ],
        ),
        Divider(height: AppSpacing.md, color: AppColor.divider(context)),
        Row(
          children: [
            AppIcon(AppIcons.alert, size: 18, color: context.colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Respaldo local ZIP', style: context.textTheme.titleSmall),
                  Text('Recordatorio automático cada 14 días', style: context.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
