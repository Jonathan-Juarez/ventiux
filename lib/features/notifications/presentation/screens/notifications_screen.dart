import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../providers/notifications_provider.dart';

// Centro de notificaciones locales con estado leído/sin leer y borrado por deslizamiento
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  static final _dateFormat = DateFormat('dd/MM/yyyy · HH:mm', 'es');

  IconData _iconFor(String type) => switch (type) {
        'overdue' => AppIcons.clock,
        'orders' => AppIcons.package,
        'backup' => AppIcons.alert,
        _ => AppIcons.bell,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    final unreadCount = items.where((n) => !n.isRead).length;

    return ScaffoldFormat(
      title: Text('Notificaciones', style: context.textTheme.titleLarge),
      actions: [
        if (unreadCount > 0)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: TextButton(
              onPressed: () => ref.read(notificationsProvider.notifier).markAllAsRead(),
              child: const Text('Leer todo'),
            ),
          ),
      ],
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(AppIcons.bell, size: 40, color: context.colorScheme.onSurfaceVariant),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Sin notificaciones', style: context.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Aquí verás avisos de apartados vencidos, stock bajo y respaldos pendientes.',
                      style: context.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = items[index];
                final unread = !item.isRead;
                return Dismissible(
                  key: ValueKey(item.key),
                  direction: DismissDirection.horizontal,
                  background: _DeleteBackground(alignment: Alignment.centerLeft),
                  secondaryBackground: _DeleteBackground(alignment: Alignment.centerRight),
                  onDismissed: (_) => ref.read(notificationsProvider.notifier).remove(item.key),
                  child: ContainerFormat(
                    borderColor: unread ? AppColor.navActiveBorder(context) : null,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    onTap: unread ? () => ref.read(notificationsProvider.notifier).markAsRead(item.key) : null,
                    child: Opacity(
                      opacity: unread ? 1.0 : 0.62,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: AppIcon(
                              _iconFor(item.type),
                              size: 20,
                              color: unread
                                  ? (item.type == 'orders' ? AppColor.orderDot(context) : context.colorScheme.primary)
                                  : context.colorScheme.onSurfaceVariant,
                            ),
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
                                        decoration: BoxDecoration(
                                          color: context.colorScheme.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                    ],
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: context.textTheme.titleSmall?.copyWith(
                                          fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
                                          color: unread
                                              ? context.colorScheme.onSurface
                                              : context.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(item.message, style: context.textTheme.bodySmall),
                                const SizedBox(height: 4),
                                Text(
                                  '${_dateFormat.format(item.createdAt)}${unread ? " · Sin leer" : " · Leída"}',
                                  style: context.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  final Alignment alignment;
  const _DeleteBackground({required this.alignment});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colorScheme.error,
        borderRadius: AppSpacing.borderMedium,
      ),
      child: const AppIcon(AppIcons.delete, size: 22, color: AppColor.white),
    );
  }
}
