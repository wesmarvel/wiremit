import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';
import '../constants/ui_labels.dart';
import 'wallet/wallet_screen.dart';

class CardScreen extends StatelessWidget {
  const CardScreen({super.key, required this.walletProvider});

  final WalletProvider? walletProvider;

  void _showLimits(BuildContext context, String currency) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        builder: (context) => SafeArea(
          child: WmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Card limits', style: context.wmText.headlineSmall),
                const SizedBox(height: WmTokens.lg),
                WmListRow(
                  title: 'Daily spending limit',
                  trailing: WmAmountDisplay(
                    amount: formatMoney(
                      Money(
                        minorUnits: sampleDailySpendingLimitMinorUnits,
                        currency: currency,
                      ),
                    ),
                    compact: true,
                  ),
                ),
                const SizedBox(height: WmTokens.md),
                Text(
                  'This limit applies to the sample card.',
                  style: context.wmText.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openWallet(
    BuildContext context,
    Dashboard dashboard,
    WalletProvider provider,
  ) {
    context.read<CardDetailsBloc>().add(const CardDetailsHidden());
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => WalletScreen(
            card: dashboard.card,
            cardholder: dashboard.customer.name,
            provider: provider,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final dashboard = state.dashboard;
        final card = dashboard?.card;
        final controls = state.local.cardControls;
        final membership = state.local.walletMembership;
        final provider = walletProvider;
        final dashboardBloc = context.read<DashboardBloc>();
        final detailBloc = context.read<CardDetailsBloc>();
        return SafeArea(
          bottom: false,
          child: WmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Your card', style: context.wmText.headlineSmall),
                ),
                const SizedBox(height: WmTokens.lg),
                if (dashboard == null || card == null)
                  state.phase == DashboardPhase.failure
                      ? WmFeedback(
                          icon: Icons.cloud_off_outlined,
                          title: 'Card unavailable',
                          message: 'Try again to load your card.',
                          emphasis: true,
                          action: WmButton(
                            label: 'Try again',
                            onPressed: () =>
                                dashboardBloc.add(const DashboardRequested()),
                          ),
                        )
                      : const WmSkeleton(height: 180)
                else ...[
                  BlocBuilder<CardDetailsBloc, CardDetailsState>(
                    builder: (context, detailsState) {
                      final details = detailsState.details;
                      final revealed = details?.card.id == card.id;
                      final authenticating =
                          detailsState.phase == CardDetailsPhase.authenticating;
                      return Column(
                        children: [
                          WmCardArtwork(
                            number: card.maskedNumber,
                            cardholder: revealed ? details?.cardholder : null,
                            expiry: revealed ? card.expiryLabel : null,
                          ),
                          const SizedBox(height: WmTokens.md),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _CardAction(
                                  icon: controls.frozen
                                      ? Icons.lock_open_outlined
                                      : Icons.ac_unit_outlined,
                                  label: controls.frozen
                                      ? 'Unfreeze'
                                      : 'Freeze',
                                  onPressed: () => dashboardBloc.add(
                                    DashboardCardControlChanged(
                                      CardControl.frozen,
                                      enabled: !controls.frozen,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _CardAction(
                                  icon: revealed
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  label: revealed
                                      ? 'Hide details'
                                      : 'Show details',
                                  onPressed: authenticating
                                      ? null
                                      : () {
                                          if (revealed) {
                                            detailBloc.add(
                                              const CardDetailsHidden(),
                                            );
                                          } else {
                                            detailBloc.add(
                                              CardDetailsRevealRequested(
                                                card: card,
                                                cardholder:
                                                    dashboard.customer.name,
                                              ),
                                            );
                                          }
                                        },
                                ),
                              ),
                              Expanded(
                                child: _CardAction(
                                  icon: Icons.tune_outlined,
                                  label: 'Limits',
                                  onPressed: () => _showLimits(
                                    context,
                                    dashboard.balance.currency,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (authenticating ||
                              detailsState.phase == CardDetailsPhase.denied)
                            Padding(
                              padding: const EdgeInsets.only(top: WmTokens.sm),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  authenticating
                                      ? 'Waiting for device authentication'
                                      : 'Unlock your device to show the card details.',
                                  textAlign: TextAlign.center,
                                  style: context.wmText.bodySmall?.copyWith(
                                    color: context.wmColors.secondaryInk,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: WmTokens.md),
                  if (membership != null)
                    WmSurface(
                      color: context.wmColors.successSurface,
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: context.wmColors.success,
                          ),
                          const SizedBox(width: WmTokens.md),
                          Expanded(
                            child: Text(
                              'In ${membership.provider.displayName}',
                              style: context.wmText.labelLarge?.copyWith(
                                color: context.wmColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (provider != null)
                    Center(
                      child: WmWalletButton(
                        brand: provider.buttonBrand,
                        onPressed: controls.frozen
                            ? null
                            : () => _openWallet(context, dashboard, provider),
                      ),
                    ),
                  const SizedBox(height: WmTokens.lg),
                  const WmSectionHeading(title: 'Card settings'),
                  const SizedBox(height: WmTokens.sm),
                  WmSurface(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WmTokens.lg,
                      vertical: WmTokens.xs,
                    ),
                    child: Column(
                      children: [
                        WmListRow(
                          title: 'Status',
                          trailing: WmStatusChip(
                            label: controls.frozen ? 'Frozen' : 'Active',
                            tone: controls.frozen
                                ? WmStatusTone.warning
                                : WmStatusTone.success,
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          title: const Text('Contactless payments'),
                          contentPadding: EdgeInsets.zero,
                          value:
                              controls.contactlessEnabled && !controls.frozen,
                          onChanged: controls.frozen
                              ? null
                              : (value) => dashboardBloc.add(
                                  DashboardCardControlChanged(
                                    CardControl.contactless,
                                    enabled: value,
                                  ),
                                ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          title: const Text('Online payments'),
                          contentPadding: EdgeInsets.zero,
                          value: controls.onlineEnabled && !controls.frozen,
                          onChanged: controls.frozen
                              ? null
                              : (value) => dashboardBloc.add(
                                  DashboardCardControlChanged(
                                    CardControl.online,
                                    enabled: value,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(WmTokens.cardRadius),
      child: Padding(
        padding: const EdgeInsets.all(WmTokens.xs),
        child: Column(
          children: [
            Container(
              width: WmTokens.touchTarget,
              height: WmTokens.touchTarget,
              decoration: BoxDecoration(
                color: colors.softSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: colors.primary),
            ),
            const SizedBox(height: WmTokens.sm),
            Text(
              label,
              textAlign: TextAlign.center,
              style: context.wmText.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
