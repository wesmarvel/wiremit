import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  final _code = TextEditingController();
  final _filledCode = TextEditingController(text: '481592');
  final _failedCode = TextEditingController(text: '000000');
  bool? _dark;
  int _selection = 0;

  @override
  void dispose() {
    _code.dispose();
    _filledCode.dispose();
    _failedCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    return Theme(
      data: dark ? WmTheme.dark : WmTheme.light,
      child: WmPage(
        title: 'Component gallery',
        child: Builder(
          builder: (context) {
            void preview() {
              final messages = ScaffoldMessenger.of(context);
              messages.hideCurrentSnackBar();
              messages.showSnackBar(
                const SnackBar(content: Text('Component preview')),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WmSegmentedControl(
                  segments: const [
                    WmSegment(false, 'Light'),
                    WmSegment(true, 'Dark'),
                  ],
                  selected: dark,
                  onChanged: (value) => setState(() => _dark = value),
                ),
                const SizedBox(height: WmTokens.xl),
                _GalleryGroup(
                  title: 'Buttons',
                  children: [
                    WmButton(label: 'Primary', onPressed: preview),
                    WmButton(
                      label: 'Secondary',
                      kind: WmButtonKind.secondary,
                      onPressed: preview,
                    ),
                    WmButton(
                      label: 'Text button',
                      kind: WmButtonKind.text,
                      onPressed: preview,
                    ),
                    const WmButton(label: 'Disabled', onPressed: null),
                    const WmButton(
                      label: 'In progress',
                      onPressed: null,
                      busy: true,
                    ),
                  ],
                ),
                _GalleryGroup(
                  title: 'Wallet buttons',
                  children: [
                    WmWalletButton(
                      brand: WmWalletBrand.apple,
                      onPressed: preview,
                    ),
                    WmWalletButton(
                      brand: WmWalletBrand.google,
                      onPressed: preview,
                    ),
                    const WmWalletButton(
                      brand: WmWalletBrand.google,
                      onPressed: null,
                    ),
                  ],
                ),
                const _GalleryGroup(
                  title: 'Amount display',
                  children: [
                    WmAmountDisplay(amount: 'USD 1,240.50'),
                    WmAmountDisplay(amount: 'USD 1,240.50', hidden: true),
                    WmAmountDisplay(amount: 'USD 42.70', compact: true),
                  ],
                ),
                const _GalleryGroup(
                  title: 'Status chips',
                  children: [
                    Wrap(
                      spacing: WmTokens.sm,
                      runSpacing: WmTokens.sm,
                      children: [
                        WmStatusChip(label: 'Paid', tone: WmStatusTone.success),
                        WmStatusChip(
                          label: 'Pending',
                          tone: WmStatusTone.warning,
                        ),
                        WmStatusChip(label: 'Failed', tone: WmStatusTone.error),
                        WmStatusChip(label: 'Cancelled'),
                      ],
                    ),
                  ],
                ),
                _GalleryGroup(
                  title: 'Cards and list rows',
                  children: [
                    WmCardTile(
                      name: 'Wiremit Visa',
                      lastFour: '4417',
                      onTap: preview,
                      status: const WmStatusChip(label: 'Ready to add'),
                    ),
                    const WmCardTile(
                      name: 'Wiremit Visa',
                      lastFour: '4417',
                      status: WmStatusChip(
                        label: 'In Google Wallet',
                        tone: WmStatusTone.success,
                      ),
                    ),
                    WmListRow(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: 'Family transfer',
                      subtitle: '10 Dec · 08:52',
                      trailing: const WmStatusChip(
                        label: 'Paid',
                        tone: WmStatusTone.success,
                      ),
                      onTap: preview,
                    ),
                  ],
                ),
                _GalleryGroup(
                  title: 'Segmented control',
                  children: [
                    WmSegmentedControl(
                      segments: const [
                        WmSegment(0, 'Passport'),
                        WmSegment(1, 'National ID'),
                        WmSegment(2, 'Licence'),
                      ],
                      selected: _selection,
                      onChanged: (value) => setState(() => _selection = value),
                    ),
                  ],
                ),
                _GalleryGroup(
                  title: 'Code input',
                  children: [
                    WmCodeInput(controller: _code),
                    WmCodeInput(controller: _filledCode, enabled: false),
                    WmCodeInput(
                      controller: _failedCode,
                      error: 'That code is incorrect.',
                    ),
                  ],
                ),
                const _GalleryGroup(
                  title: 'Camera frames',
                  children: [
                    WmCameraFrame(
                      shape: WmFrameShape.document,
                      child: Icon(Icons.photo_camera_outlined, size: 36),
                    ),
                    WmCameraFrame(
                      shape: WmFrameShape.face,
                      progress: .66,
                      child: Icon(Icons.face_outlined, size: 36),
                    ),
                  ],
                ),
                const _GalleryGroup(
                  title: 'Step indicators',
                  children: [
                    WmStepIndicator(
                      step: 1,
                      total: 3,
                      label: 'Identity document',
                    ),
                    WmStepIndicator(step: 2, total: 3, label: 'Liveness'),
                    WmStepIndicator(step: 3, total: 3, label: 'Review'),
                  ],
                ),
                const _GalleryGroup(
                  title: 'Loader',
                  children: [
                    Center(child: WmCoinLoader(message: 'Opening Wiremit')),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GalleryGroup extends StatelessWidget {
  const _GalleryGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      WmSectionHeading(title: title),
      const SizedBox(height: WmTokens.md),
      for (final child in children) ...[
        child,
        const SizedBox(height: WmTokens.md),
      ],
      const SizedBox(height: WmTokens.lg),
    ],
  );
}
