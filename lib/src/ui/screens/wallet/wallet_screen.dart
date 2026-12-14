import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../../wiremit.dart';
import '../../constants/ui_labels.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({
    super.key,
    required this.card,
    required this.cardholder,
    required this.provider,
  });

  final PaymentCard card;
  final String cardholder;
  final WalletProvider provider;

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _code = TextEditingController();
  late final WalletBloc _wallet;

  @override
  void initState() {
    super.initState();
    _wallet = context.read<WalletBloc>();
    _wallet.add(WalletStarted(card: widget.card, provider: widget.provider));
  }

  @override
  void dispose() {
    _code.dispose();
    if (!_wallet.isClosed) _wallet.add(const WalletCancelled());
    super.dispose();
  }

  void _showTerms() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => const SafeArea(
          child: WmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WmSectionHeading(title: 'Digital wallet terms'),
                SizedBox(height: WmTokens.lg),
                Text(
                  'Only add a card to a device you control. Protect that device with a passcode or biometrics.',
                ),
                SizedBox(height: WmTokens.md),
                Text(
                  'This demo records the sample card’s wallet status in Wiremit.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit(WalletState state) {
    if (state.phase != WalletPhase.confirmation ||
        !state.termsAccepted ||
        !isWalletCode(_code.text)) {
      return;
    }
    FocusScope.of(context).unfocus();
    _wallet.add(WalletCodeSubmitted(_code.text));
  }

  String? _codeError(WalletState state) => switch (state.issue) {
    WalletIssue.invalidCode => 'Enter all six digits.',
    WalletIssue.wrongCode => _wrongCodeMessage(state.failedAttempts),
    WalletIssue.unavailable => 'Something went wrong. Try again.',
    _ => null,
  };

  String _wrongCodeMessage(int failedAttempts) {
    final remaining = WalletBloc.maxWrongAttempts - failedAttempts;
    final attempts = remaining == 1 ? 'attempt' : 'attempts';
    return 'That code is incorrect. $remaining $attempts left.';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        final walletName = widget.provider.displayName;
        if (state.phase == WalletPhase.added ||
            state.phase == WalletPhase.alreadyAdded) {
          final addedTo = state.membership?.provider.displayName ?? walletName;
          final added = state.phase == WalletPhase.added;
          return WmPage(
            title: added ? 'Card added' : 'Card already added',
            bottom: _WalletFooter(
              primaryLabel: 'Back to card',
              onPrimary: () => Navigator.of(context).pop(),
            ),
            child: Column(
              children: [
                const SizedBox(height: WmTokens.xl),
                WmFeedback(
                  icon: Icons.check_circle_outline,
                  title: added ? 'You’re all set' : 'Already in your wallet',
                  message:
                      'Wiremit Visa ending ${widget.card.lastFour} is marked as added to $addedTo.',
                ),
                const SizedBox(height: WmTokens.lg),
                WmCardTile(
                  name: widget.card.name,
                  lastFour: widget.card.lastFour,
                  status: WmStatusChip(
                    label: addedTo,
                    tone: WmStatusTone.success,
                  ),
                ),
              ],
            ),
          );
        }
        if (state.phase == WalletPhase.failed) {
          final locked = state.issue == WalletIssue.attemptLimit;
          final ineligible = state.issue == WalletIssue.ineligible;
          return WmPage(
            title: 'Wallet setup',
            bottom: _WalletFooter(
              primaryLabel: 'Back to card',
              onPrimary: () => Navigator.of(context).pop(),
            ),
            child: WmFeedback(
              icon: locked ? Icons.lock_outline : Icons.error_outline,
              title: locked
                  ? 'Too many attempts'
                  : ineligible
                  ? 'Card unavailable for Wallet'
                  : 'Couldn’t start wallet setup',
              message: locked
                  ? 'The code was entered incorrectly three times. Return to your card to start again.'
                  : ineligible
                  ? 'This card is currently ineligible for $walletName.'
                  : 'Return to your card and try again.',
              emphasis: true,
            ),
          );
        }

        final confirmation = state.phase == WalletPhase.confirmation;
        final adding = state.phase == WalletPhase.adding;
        final waiting =
            state.phase == WalletPhase.idle ||
            state.phase == WalletPhase.sendingCode;
        final seconds = (state.resendAfter.inMilliseconds / 1000).ceil();
        final timer =
            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
        return WmPage(
          title: 'Add to $walletName',
          bottom: _WalletFooter(
            primaryLabel: adding ? 'Adding card' : 'Verify and add card',
            onPrimary:
                confirmation && state.termsAccepted && isWalletCode(_code.text)
                ? () => _submit(state)
                : null,
            onCancel: adding ? null : () => Navigator.of(context).pop(),
            busy: adding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WmCardTile(
                name: '${widget.card.name} · ${widget.card.lastFour}',
                lastFour: widget.card.lastFour,
                subtitle:
                    '${widget.cardholder} · Expires ${widget.card.expiryLabel}',
              ),
              const SizedBox(height: WmTokens.xl),
              Text('Confirm it’s you', style: context.wmText.headlineSmall),
              const SizedBox(height: WmTokens.sm),
              Text(
                'Enter a six-digit code to confirm this card. Try 123456 in the demo.',
                style: context.wmText.bodyMedium?.copyWith(
                  color: context.wmColors.secondaryInk,
                ),
              ),
              const SizedBox(height: WmTokens.lg),
              if (waiting)
                Semantics(
                  label: 'Requesting code',
                  liveRegion: true,
                  child: WmSkeleton(height: 56),
                )
              else ...[
                WmCodeInput(
                  controller: _code,
                  enabled: confirmation,
                  error: _codeError(state),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(state),
                ),
                Center(
                  child: state.canResend
                      ? WmButton(
                          label: 'Resend code',
                          kind: WmButtonKind.text,
                          onPressed: () {
                            _code.clear();
                            _wallet.add(const WalletCodeResendRequested());
                          },
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: WmTokens.md,
                          ),
                          child: Text(
                            'Resend code in $timer',
                            style: context.wmText.bodySmall?.copyWith(
                              color: context.wmColors.secondaryInk,
                            ),
                          ),
                        ),
                ),
              ],
              const SizedBox(height: WmTokens.sm),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: state.termsAccepted,
                onChanged: confirmation
                    ? (value) => _wallet.add(
                        WalletTermsChanged(accepted: value ?? false),
                      )
                    : null,
                title: const Text(
                  'I agree to the card terms for digital wallets',
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: WmButton(
                  label: 'Read card terms',
                  kind: WmButtonKind.text,
                  onPressed: _showTerms,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WalletFooter extends StatelessWidget {
  const _WalletFooter({
    required this.primaryLabel,
    this.onPrimary,
    this.onCancel,
    this.busy = false,
  });

  final String primaryLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onCancel;
  final bool busy;

  @override
  Widget build(BuildContext context) => WmFlowFooter(
    children: [
      WmButton(label: primaryLabel, onPressed: onPrimary, busy: busy),
      if (onCancel != null)
        WmButton(label: 'Cancel', kind: WmButtonKind.text, onPressed: onCancel),
    ],
  );
}
