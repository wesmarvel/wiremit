import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';

class ActivityRow extends StatelessWidget {
  const ActivityRow({super.key, required this.item});

  final ActivityItem item;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final date = item.date.toLocal();
    final time = TimeOfDay.fromDateTime(date).format(context);
    final (label, tone) = switch (item.status) {
      ActivityStatus.pending => ('Pending', WmStatusTone.warning),
      ActivityStatus.paid => ('Paid', WmStatusTone.success),
      ActivityStatus.failed => ('Failed', WmStatusTone.error),
      ActivityStatus.cancelled => ('Cancelled', WmStatusTone.neutral),
    };
    return WmListRow(
      leading: ExcludeSemantics(
        child: CircleAvatar(
          radius: 19,
          backgroundColor: context.wmColors.softSurface,
          foregroundColor: context.wmColors.primary,
          child: Icon(
            item.status == ActivityStatus.paid
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            size: 18,
          ),
        ),
      ),
      title: item.title,
      subtitle: '${date.day} ${_months[date.month - 1]} · $time',
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          WmAmountDisplay(amount: formatMoney(item.amount), compact: true),
          const SizedBox(height: WmTokens.xs),
          WmStatusChip(label: label, tone: tone),
        ],
      ),
    );
  }
}
