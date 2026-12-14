import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';
import '../widgets/activity_row.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final items = state.dashboard?.activity;
        final issue = state.phase == DashboardPhase.failure && items == null;
        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WmTokens.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      WmTokens.gutter,
                      WmTokens.lg,
                      WmTokens.gutter,
                      WmTokens.sm,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Activity',
                        style: context.wmText.headlineSmall,
                      ),
                    ),
                  ),
                  if (items != null && items.isNotEmpty)
                    Expanded(
                      child: ListView.separated(
                        key: const PageStorageKey('activity-list'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: WmTokens.gutter,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) => ActivityRow(
                          key: ValueKey(items[index].id),
                          item: items[index],
                        ),
                        separatorBuilder: (context, index) => const Divider(),
                      ),
                    )
                  else
                    Expanded(
                      child: WmContent(
                        child: issue
                            ? WmFeedback(
                                icon: Icons.cloud_off_outlined,
                                title: 'Activity unavailable',
                                message: 'Try again to load your activity.',
                                emphasis: true,
                                action: WmButton(
                                  label: 'Try again',
                                  onPressed: () => context
                                      .read<DashboardBloc>()
                                      .add(const DashboardRequested()),
                                ),
                              )
                            : items == null
                            ? const WmSkeleton(height: 76)
                            : const WmFeedback(
                                icon: Icons.receipt_long_outlined,
                                title: 'No activity yet',
                                message:
                                    'Your card and transfer activity will appear here.',
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
