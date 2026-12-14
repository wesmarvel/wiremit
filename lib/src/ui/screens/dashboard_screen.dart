import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';
import '../constants/ui_labels.dart';
import '../widgets/activity_row.dart';
import '../widgets/identity_banner.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenCard,
    required this.onOpenActivity,
    required this.onOpenProfile,
    required this.onOpenIdentity,
  });

  final VoidCallback onOpenCard;
  final VoidCallback onOpenActivity;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenIdentity;

  Future<void> _refresh(DashboardBloc bloc) async {
    if (bloc.state.phase == DashboardPhase.loading ||
        bloc.state.phase == DashboardPhase.refreshing) {
      return;
    }
    final finished = bloc.stream.firstWhere(
      (state) =>
          state.phase == DashboardPhase.ready ||
          state.phase == DashboardPhase.failure,
    );
    bloc.add(const DashboardRequested());
    await finished;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final bloc = context.read<DashboardBloc>();
        final dashboard = state.dashboard;
        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WmTokens.maxContentWidth,
              ),
              child: RefreshIndicator(
                onRefresh: () => _refresh(bloc),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    WmTokens.gutter,
                    WmTokens.md,
                    WmTokens.gutter,
                    WmTokens.xl,
                  ),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _DashboardHeader(
                      customer: dashboard?.customer,
                      onSettings: onOpenProfile,
                    ),
                    const SizedBox(height: WmTokens.lg),
                    if (state.phase == DashboardPhase.failure) ...[
                      WmFeedback(
                        icon: Icons.cloud_off_outlined,
                        title: 'Dashboard unavailable',
                        message:
                            'Try again to refresh your balance, card and activity.',
                        emphasis: true,
                        action: WmButton(
                          label: 'Try again',
                          onPressed: () => bloc.add(const DashboardRequested()),
                        ),
                      ),
                      const SizedBox(height: WmTokens.lg),
                    ],
                    if (dashboard != null) ...[
                      _BalancePanel(
                        amount: formatMoney(dashboard.balance),
                        hidden: state.local.preferences.balanceHidden,
                        onToggle: () => bloc.add(
                          DashboardBalanceVisibilityChanged(
                            hidden: !state.local.preferences.balanceHidden,
                          ),
                        ),
                      ),
                      const SizedBox(height: WmTokens.lg),
                      IdentityBanner(
                        status: state.local.identityStatus,
                        onPressed: onOpenIdentity,
                      ),
                      const SizedBox(height: WmTokens.md),
                      WmSectionHeading(
                        title: 'Your card',
                        action: WmButton(
                          label: 'Manage',
                          kind: WmButtonKind.text,
                          onPressed: onOpenCard,
                        ),
                      ),
                      WmCardTile(
                        name: dashboard.card.name,
                        lastFour: dashboard.card.lastFour,
                        onTap: onOpenCard,
                        status: WmStatusChip(
                          label: state.local.walletMembership == null
                              ? 'Ready to add'
                              : 'In ${state.local.walletMembership!.provider.displayName}',
                          tone: state.local.walletMembership == null
                              ? WmStatusTone.neutral
                              : WmStatusTone.success,
                        ),
                      ),
                      const SizedBox(height: WmTokens.md),
                      WmSectionHeading(
                        title: 'Recent activity',
                        action: WmButton(
                          label: 'See all',
                          kind: WmButtonKind.text,
                          onPressed: onOpenActivity,
                        ),
                      ),
                      if (dashboard.activity.isEmpty)
                        const WmFeedback(
                          icon: Icons.receipt_long_outlined,
                          title: 'No activity yet',
                          message:
                              'Your card and transfer activity will appear here.',
                        )
                      else
                        for (final item in dashboard.activity.take(
                          dashboardActivityPreviewCount,
                        )) ...[
                          ActivityRow(key: ValueKey(item.id), item: item),
                          const Divider(),
                        ],
                    ] else if (state.phase != DashboardPhase.failure)
                      const _DashboardSkeleton(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.customer, required this.onSettings});

  final Customer? customer;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final words =
        customer?.name.split(' ').where((word) => word.isNotEmpty).toList() ??
        [];
    final firstName = words.isEmpty ? 'Wiremit' : words.first;
    final initials = words
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final palette = context.wmColors;
    return Row(
      children: [
        ExcludeSemantics(
          child: CircleAvatar(
            radius: 23,
            backgroundColor: palette.successSurface,
            foregroundColor: palette.success,
            child: initials.isEmpty
                ? const Icon(Icons.swap_horiz_rounded)
                : Text(
                    initials,
                    style: context.wmText.labelMedium?.copyWith(
                      color: palette.success,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: WmTokens.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: context.wmText.bodySmall?.copyWith(
                  color: palette.secondaryInk,
                ),
              ),
              Semantics(
                header: true,
                child: Text(firstName, style: context.wmText.headlineSmall),
              ),
            ],
          ),
        ),
        IconButton.outlined(
          tooltip: 'Settings',
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined),
          constraints: const BoxConstraints(
            minWidth: WmTokens.touchTarget,
            minHeight: WmTokens.touchTarget,
          ),
        ),
      ],
    );
  }
}

class _BalancePanel extends StatelessWidget {
  const _BalancePanel({
    required this.amount,
    required this.hidden,
    required this.onToggle,
  });

  final String amount;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(WmTokens.cardRadius),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [WmPalette.cardStart, WmPalette.cardEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: CustomPaint(
          painter: const WmCardLines(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              WmTokens.gutter,
              WmTokens.md,
              WmTokens.md,
              WmTokens.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Available balance',
                        style: context.wmText.bodyMedium?.copyWith(
                          color: WmPalette.cardSecondaryInk,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: hidden ? 'Show balance' : 'Hide balance',
                      onPressed: onToggle,
                      color: WmPalette.cardInk,
                      icon: Icon(
                        hidden
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: WmTokens.touchTarget,
                        minHeight: WmTokens.touchTarget,
                      ),
                    ),
                  ],
                ),
                WmAmountDisplay(
                  amount: amount,
                  hidden: hidden,
                  color: WmPalette.cardInk,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading dashboard',
    liveRegion: true,
    child: Column(
      children: [
        WmSkeleton(height: 132),
        SizedBox(height: WmTokens.lg),
        WmSkeleton(height: 74),
        SizedBox(height: WmTokens.xl),
        WmSkeleton(height: 82),
        SizedBox(height: WmTokens.xl),
        WmSkeleton(height: 64),
      ],
    ),
  );
}
