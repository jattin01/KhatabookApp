import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hisabwalla/app/themes/app_colors.dart';
import 'package:hisabwalla/app/themes/app_dimensions.dart';
import 'package:hisabwalla/core/utils/extensions/context_extension.dart';
import 'package:hisabwalla/core/utils/extensions/date_extension.dart';
import 'package:hisabwalla/domain/entities/notification_entity.dart';
import 'package:hisabwalla/presentation/blocs/notifications/notifications_bloc.dart';
import 'package:hisabwalla/presentation/widgets/error_views/branded_error_view.dart';
import 'package:hisabwalla/presentation/widgets/error_views/empty_state_view.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: false,
      ),
      body: BlocBuilder<NotificationsBloc, NotificationsState>(
        builder: (BuildContext context, NotificationsState state) {
          return switch (state) {
            NotificationsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            NotificationsEmpty() => const EmptyStateView(
                title: 'No notifications yet',
                message:
                    'Payment reminders aur account alerts yahan dikhenge.',
              ),
            NotificationsFailure() => BrandedErrorView(
                message: state.message,
                onRetry: () => context
                    .read<NotificationsBloc>()
                    .add(const NotificationsRefreshed()),
              ),
            NotificationsSuccess() =>
              _NotificationsList(notifications: state.notifications),
            _ => const SizedBox.shrink(),
          };
        },
      ),
    );
  }
}

class _NotificationsList extends StatelessWidget {
  const _NotificationsList({required this.notifications});

  final List<NotificationEntity> notifications;

  @override
  Widget build(BuildContext context) {
    // Group notifications by calendar day.
    final Map<String, List<NotificationEntity>> grouped =
        <String, List<NotificationEntity>>{};
    for (final NotificationEntity n in notifications) {
      final String key = n.sentAt.toLocal().relativeLabel;
      grouped.putIfAbsent(key, () => <NotificationEntity>[]).add(n);
    }
    final List<String> keys = grouped.keys.toList(growable: false);

    return RefreshIndicator(
      onRefresh: () async => context
          .read<NotificationsBloc>()
          .add(const NotificationsRefreshed()),
      child: ListView.builder(
        padding: const EdgeInsets.only(
          top: AppDimensions.spaceSM,
          bottom: AppDimensions.space4XL,
        ),
        itemCount: keys.length,
        itemBuilder: (BuildContext context, int index) {
          final String day = keys[index];
          final List<NotificationEntity> dayItems = grouped[day]!;
          return _DaySection(day: day, items: dayItems);
        },
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({required this.day, required this.items});

  final String day;
  final List<NotificationEntity> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.pagePadding,
            AppDimensions.spaceMD,
            AppDimensions.pagePadding,
            AppDimensions.spaceXS,
          ),
          child: Text(
            day,
            style: context.textStyles.label.copyWith(
              color: context.palette.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
        ),
        ...items.map((NotificationEntity n) => _NotificationTile(item: n)),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final NotificationEntity item;

  @override
  Widget build(BuildContext context) {
    final bool isUnread = !item.isRead;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.pagePadding,
        vertical: AppDimensions.spaceXXS,
      ),
      decoration: BoxDecoration(
        color: isUnread
            ? context.palette.primarySoft
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        border: isUnread
            ? Border.all(color: AppColors.primary.withAlpha(60))
            : null,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: context.palette.shadow,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isUnread ? AppColors.primary : context.palette.surfaceAlt,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_outlined,
                size: 20,
                color: isUnread ? Colors.white : context.palette.textSecondary,
              ),
            ),
            const SizedBox(width: AppDimensions.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.title,
                          style: context.textStyles.title.copyWith(
                            fontWeight: isUnread
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isUnread)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(
                              left: AppDimensions.spaceXS),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spaceXXS),
                  Text(
                    item.body,
                    style: context.textStyles.body.copyWith(
                      color: context.palette.textSecondary,
                      fontSize: 14,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppDimensions.spaceXS),
                  Text(
                    item.sentAt.toLocal().displayTime,
                    style: context.textStyles.label.copyWith(
                      color: context.palette.textMuted,
                      fontSize: 12,
                    ),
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
