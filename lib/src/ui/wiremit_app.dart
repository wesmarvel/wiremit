import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../wiremit.dart';
import '../data/local/demo_account_seed.dart';
import 'screens/activity_screen.dart';
import 'screens/card_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/identity/identity_screen.dart';
import 'screens/launch_intro.dart';
import 'screens/profile_screen.dart';
import 'screens/sign_in_screen.dart';

class WiremitBootstrap extends StatefulWidget {
  const WiremitBootstrap({super.key});

  @override
  State<WiremitBootstrap> createState() => _WiremitBootstrapState();
}

class _WiremitBootstrapState extends State<WiremitBootstrap> {
  late Future<WiremitLogic> _opening;
  WiremitLogic? _logic;

  /// Whether the first attempt to open has finished, either way. The launch
  /// intro closes into the logo once it has.
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    _opening = _open();
  }

  Future<WiremitLogic> _open() async {
    try {
      final logic = await WiremitLogic.open();
      if (!mounted) {
        await logic.close();
        return logic;
      }
      _logic = logic;
      logic.dashboard.add(const DashboardRequested());
      return logic;
    } finally {
      if (mounted && !_settled) setState(() => _settled = true);
    }
  }

  @override
  void dispose() {
    final logic = _logic;
    if (logic != null) unawaited(logic.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WiremitLaunchIntro(
      ready: _settled,
      child: FutureBuilder(
        future: _opening,
        builder: (context, snapshot) {
          final logic = snapshot.data;
          if (logic != null) return WiremitApp(logic: logic);
          return MaterialApp(
            title: 'Wiremit',
            debugShowCheckedModeBanner: false,
            theme: WmTheme.light,
            darkTheme: WmTheme.dark,
            home: snapshot.hasError
                ? WmPage(
                    title: 'Wiremit',
                    child: WmFeedback(
                      icon: Icons.error_outline,
                      title: 'Couldn’t open Wiremit',
                      message: 'Try again to open your local account.',
                      emphasis: true,
                      action: WmButton(
                        label: 'Try again',
                        onPressed: () => setState(() => _opening = _open()),
                      ),
                    ),
                  )
                : const Scaffold(
                    body: Center(
                      child: WmCoinLoader(message: 'Opening Wiremit'),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class WiremitApp extends StatelessWidget {
  const WiremitApp({super.key, required this.logic});

  final WiremitLogic logic;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: logic.auth),
        BlocProvider.value(value: logic.dashboard),
        BlocProvider.value(value: logic.wallet),
        BlocProvider.value(value: logic.identity),
        BlocProvider.value(value: logic.cardDetails),
      ],
      child: RepositoryProvider<WiremitRepository>.value(
        value: logic.repository,
        child: BlocSelector<DashboardBloc, DashboardState, ThemePreference>(
          selector: (state) => state.local.preferences.theme,
          builder: (context, theme) => MaterialApp(
            title: 'Wiremit',
            debugShowCheckedModeBanner: false,
            theme: WmTheme.light,
            darkTheme: WmTheme.dark,
            themeAnimationDuration: WmTokens.motionOf(context),
            themeAnimationCurve: WmTokens.motionCurve,
            themeMode: switch (theme) {
              ThemePreference.system => ThemeMode.system,
              ThemePreference.light => ThemeMode.light,
              ThemePreference.dark => ThemeMode.dark,
            },
            home: BlocBuilder<AuthBloc, AuthState>(
              buildWhen: (previous, current) =>
                  previous.account != current.account,
              builder: (context, state) {
                final account = state.account;
                if (account == null) {
                  return SignInScreen(
                    demo: (
                      email: DemoAccountSeed.account.email,
                      password: DemoAccountSeed.password,
                    ),
                  );
                }
                return WiremitHome(
                  walletProvider: logic.platformWallet,
                  controls: logic.mockApiControls,
                  account: account,
                  onSignOut: () {
                    logic.cardDetails.add(const CardDetailsHidden());
                    logic.wallet.add(const WalletCancelled());
                    logic.identity.add(const IdentityAbandoned());
                    logic.auth.add(const AuthSignOutRequested());
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class WiremitHome extends StatefulWidget {
  const WiremitHome({
    super.key,
    required this.walletProvider,
    required this.controls,
    this.account,
    this.onSignOut,
  });

  final WalletProvider? walletProvider;
  final MockApiControls controls;
  final DemoAccount? account;
  final VoidCallback? onSignOut;

  @override
  State<WiremitHome> createState() => _WiremitHomeState();
}

class _WiremitHomeState extends State<WiremitHome> {
  int _selected = 0;

  void _select(int index) {
    if (_selected == index) return;
    if (_selected == 1) {
      context.read<CardDetailsBloc>().add(const CardDetailsHidden());
    }
    setState(() => _selected = index);
  }

  void _openIdentity() {
    unawaited(
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const IdentityScreen())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final home = PopScope(
      canPop: _selected == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selected != 0) _select(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selected,
          children: [
            DashboardScreen(
              onOpenCard: () => _select(1),
              onOpenActivity: () => _select(2),
              onOpenProfile: () => _select(3),
              onOpenIdentity: _openIdentity,
            ),
            CardScreen(walletProvider: widget.walletProvider),
            const ActivityScreen(),
            ProfileScreen(
              controls: widget.controls,
              onOpenIdentity: _openIdentity,
              account: widget.account,
              onSignOut: widget.onSignOut,
            ),
          ],
        ),
        bottomNavigationBar: _HomeNavigation(
          index: _selected,
          onSelected: _select,
        ),
      ),
    );
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: home,
    );
  }
}

class _HomeNavigation extends StatelessWidget {
  const _HomeNavigation({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.credit_card_outlined, Icons.credit_card, 'Cards'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Activity'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.wmColors;
    final largeText = MediaQuery.textScalerOf(context).scale(13) >= 20;
    return Material(
      color: palette.surface,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Divider(),
            ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: WmTokens.maxContentWidth,
              ),
              child: Row(
                children: [
                  for (final (tabIndex, tab) in _tabs.indexed)
                    Expanded(
                      flex: largeText && index == tabIndex ? 2 : 1,
                      child: Semantics(
                        label: tab.$3,
                        button: true,
                        selected: index == tabIndex,
                        onTap: () => onSelected(tabIndex),
                        excludeSemantics: true,
                        child: InkWell(
                          excludeFromSemantics: true,
                          onTap: () => onSelected(tabIndex),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 64),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: WmTokens.sm,
                                horizontal: WmTokens.xs,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: WmTokens.motionOf(context),
                                    curve: WmTokens.motionCurve,
                                    width: 54,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: index == tabIndex
                                          ? palette.successSurface
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(
                                        WmTokens.pillRadius,
                                      ),
                                    ),
                                    child: Icon(
                                      index == tabIndex ? tab.$2 : tab.$1,
                                      color: index == tabIndex
                                          ? palette.success
                                          : palette.secondaryInk,
                                      size: WmTokens.iconSize,
                                    ),
                                  ),
                                  if (!largeText || index == tabIndex) ...[
                                    const SizedBox(height: WmTokens.xs),
                                    Text(
                                      tab.$3,
                                      textAlign: TextAlign.center,
                                      style: context.wmText.labelMedium
                                          ?.copyWith(
                                            color: index == tabIndex
                                                ? palette.success
                                                : palette.secondaryInk,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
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
