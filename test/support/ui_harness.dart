import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sqlite3/open.dart';
import 'package:wiremit/src/data/api/mock_wiremit_api.dart';
import 'package:wiremit/src/data/local/document_cipher.dart';
import 'package:wiremit/src/data/local/wiremit_database.dart';
import 'package:wiremit/src/data/wiremit_repository.dart';
import 'package:wiremit/src/ui/wiremit_app.dart';
import 'package:wiremit/wiremit.dart';
import 'package:wm_ui/wm_ui.dart';

void useHostSqlite() {
  if (Platform.isWindows) {
    open.overrideFor(
      OperatingSystem.windows,
      () => DynamicLibrary.open('winsqlite3.dll'),
    );
  }
}

final class UiHarness {
  UiHarness({bool fastLiveness = false}) {
    final fixture = File('assets/mock/dashboard.json').readAsStringSync();
    repository = LocalWiremitRepository(
      api: MockWiremitApi(
        loadDashboardJson: () async => fixture,
        controls: controls,
        latency: Duration.zero,
      ),
      database: database,
      cipher: DocumentCipher(loadKey: () async => Uint8List(32)),
    );
    dashboard = DashboardBloc(repository);
    wallet = WalletBloc(repository);
    identity = fastLiveness
        ? IdentityBloc(
            repository,
            holdDuration: const Duration(milliseconds: 12),
            tickInterval: const Duration(milliseconds: 10),
          )
        : IdentityBloc(repository);
    cardDetails = CardDetailsBloc(authenticate: () async => true);
  }

  final database = WiremitDatabase.inMemory();
  final controls = MockApiControls();
  late final LocalWiremitRepository repository;
  late final DashboardBloc dashboard;
  late final WalletBloc wallet;
  late final IdentityBloc identity;
  late final CardDetailsBloc cardDetails;

  Widget app({double textScale = 1, ThemeMode? themeMode}) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: dashboard),
      BlocProvider.value(value: wallet),
      BlocProvider.value(value: identity),
      BlocProvider.value(value: cardDetails),
    ],
    child: RepositoryProvider<WiremitRepository>.value(
      value: repository,
      child: BlocSelector<DashboardBloc, DashboardState, ThemePreference>(
        selector: (state) => state.local.preferences.theme,
        builder: (context, preference) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: WmTheme.light,
          darkTheme: WmTheme.dark,
          themeMode:
              themeMode ??
              switch (preference) {
                ThemePreference.system => ThemeMode.system,
                ThemePreference.light => ThemeMode.light,
                ThemePreference.dark => ThemeMode.dark,
              },
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: WiremitHome(
            walletProvider: WalletProvider.google,
            controls: controls,
          ),
        ),
      ),
    ),
  );

  Future<void> close() async {
    await Future.wait([
      dashboard.close(),
      wallet.close(),
      identity.close(),
      cardDetails.close(),
    ]);
    await repository.close();
    database.close();
  }
}
