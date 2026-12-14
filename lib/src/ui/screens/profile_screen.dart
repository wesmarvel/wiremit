import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';
import '../widgets/identity_banner.dart';
import 'component_gallery_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.controls,
    required this.onOpenIdentity,
    this.account,
    this.onSignOut,
  });

  final MockApiControls controls;
  final VoidCallback onOpenIdentity;
  final DemoAccount? account;
  final VoidCallback? onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        return SafeArea(
          bottom: false,
          child: WmContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Profile', style: context.wmText.headlineSmall),
                ),
                const SizedBox(height: WmTokens.lg),
                if ((widget.account?.name ?? state.dashboard?.customer.name)
                    case final name?) ...[
                  WmSurface(
                    child: WmListRow(
                      leading: CircleAvatar(
                        backgroundColor: context.wmColors.successSurface,
                        foregroundColor: context.wmColors.success,
                        child: const Icon(Icons.person_outline),
                      ),
                      title: name,
                      subtitle: widget.account?.email ?? 'Wiremit customer',
                    ),
                  ),
                  const SizedBox(height: WmTokens.lg),
                ],
                IdentityBanner(
                  status: state.local.identityStatus,
                  onPressed: widget.onOpenIdentity,
                ),
                const SizedBox(height: WmTokens.xl),
                const WmSectionHeading(title: 'Appearance'),
                const SizedBox(height: WmTokens.sm),
                WmSegmentedControl(
                  segments: const [
                    WmSegment(ThemePreference.system, 'System'),
                    WmSegment(ThemePreference.light, 'Light'),
                    WmSegment(ThemePreference.dark, 'Dark'),
                  ],
                  selected: state.local.preferences.theme,
                  onChanged: (value) => context.read<DashboardBloc>().add(
                    DashboardThemeChanged(value),
                  ),
                ),
                const SizedBox(height: WmTokens.xl),
                WmSurface(
                  child: WmListRow(
                    title: 'Component gallery',
                    subtitle: 'Preview the shared widgets in both themes',
                    leading: Icon(
                      Icons.widgets_outlined,
                      color: context.wmColors.primary,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => unawaited(
                      Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const ComponentGalleryScreen(),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.onSignOut != null) ...[
                  const SizedBox(height: WmTokens.lg),
                  WmButton(
                    label: 'Sign out',
                    icon: Icons.logout,
                    kind: WmButtonKind.secondary,
                    onPressed: widget.onSignOut,
                  ),
                ],
                if (kDebugMode) ...[
                  const SizedBox(height: WmTokens.xl),
                  const WmSectionHeading(title: 'Demo controls'),
                  const SizedBox(height: WmTokens.sm),
                  WmSurface(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WmTokens.lg,
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Dashboard failure'),
                          subtitle: const Text(
                            'Simulates an error on the next refresh',
                          ),
                          value: widget.controls.failDashboard,
                          onChanged: (value) => setState(
                            () => widget.controls.failDashboard = value,
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Liveness failure'),
                          subtitle: const Text(
                            'Simulates a failed selfie check',
                          ),
                          value: widget.controls.failLiveness,
                          onChanged: (value) => setState(
                            () => widget.controls.failLiveness = value,
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Approve next submission'),
                          subtitle: const Text(
                            'Shows the verified status after submission',
                          ),
                          value: widget.controls.approveIdentityOnSubmit,
                          onChanged: (value) => setState(
                            () =>
                                widget.controls.approveIdentityOnSubmit = value,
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
