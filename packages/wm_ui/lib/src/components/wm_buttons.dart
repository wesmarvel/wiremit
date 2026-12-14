import 'package:flutter/material.dart';

import '../constants/wm_tokens.dart';
import '../theme/wm_palette.dart';

enum WmButtonKind { primary, secondary, text }

class WmButton extends StatelessWidget {
  const WmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = WmButtonKind.primary,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final WmButtonKind kind;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final leading = busy
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.wmColors.secondaryInk,
            ),
          )
        : icon == null
        ? null
        : Icon(icon, size: WmTokens.iconSize);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: WmTokens.sm)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final action = busy ? null : onPressed;
    return switch (kind) {
      WmButtonKind.primary => FilledButton(onPressed: action, child: content),
      WmButtonKind.secondary => OutlinedButton(
        onPressed: action,
        child: content,
      ),
      WmButtonKind.text => TextButton(onPressed: action, child: content),
    };
  }
}

enum WmWalletBrand { apple, google }

class WmWalletButton extends StatelessWidget {
  const WmWalletButton({
    super.key,
    required this.brand,
    required this.onPressed,
  });

  final WmWalletBrand brand;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final name = brand == WmWalletBrand.apple
        ? 'Apple Wallet'
        : 'Google Wallet';
    final label = 'Add to $name';
    final textButton = FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        minimumSize: const Size(200, WmTokens.buttonHeight),
        side: BorderSide(color: context.wmColors.outline),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.account_balance_wallet_outlined, size: 22),
          const SizedBox(width: WmTokens.sm),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
    if (brand == WmWalletBrand.apple || onPressed == null) return textButton;

    return Padding(
      padding: const EdgeInsets.all(WmTokens.sm),
      child: Semantics(
        label: label,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: Image.asset(
              'assets/wallet/google-wallet.png',
              package: 'wm_ui',
              width: WmTokens.buttonHeight * (283 / 50),
              height: WmTokens.buttonHeight,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => textButton,
            ),
          ),
        ),
      ),
    );
  }
}
