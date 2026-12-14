import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'bloc/auth/auth_bloc.dart';
import 'bloc/card_details/card_details_bloc.dart';
import 'bloc/dashboard/dashboard_bloc.dart';
import 'bloc/identity/identity_bloc.dart';
import 'bloc/wallet/wallet_bloc.dart';
import 'data/api/mock_wiremit_api.dart';
import 'data/local/document_cipher.dart';
import 'data/local/wiremit_database.dart';
import 'data/wiremit_repository.dart';
import 'models/wallet.dart';

/// Holds the local services and BLoCs for one app session.
final class WiremitLogic {
  WiremitLogic._({
    required this.auth,
    required this.dashboard,
    required this.wallet,
    required this.identity,
    required this.cardDetails,
    required this.mockApiControls,
    required LocalWiremitRepository repository,
    required WiremitDatabase database,
    required AppLifecycleListener lifecycle,
  }) : _repository = repository,
       _database = database,
       _lifecycle = lifecycle;

  final AuthBloc auth;
  final DashboardBloc dashboard;
  final WalletBloc wallet;
  final IdentityBloc identity;
  final CardDetailsBloc cardDetails;
  final MockApiControls mockApiControls;
  final LocalWiremitRepository _repository;
  final WiremitDatabase _database;
  final AppLifecycleListener _lifecycle;
  Future<void>? _closing;

  WiremitRepository get repository => _repository;

  WalletProvider? get platformWallet {
    if (Platform.isIOS) return WalletProvider.apple;
    if (Platform.isAndroid) return WalletProvider.google;
    return null;
  }

  static Future<WiremitLogic> open() async {
    final binding = WidgetsFlutterBinding.ensureInitialized();
    final directory = await getApplicationSupportDirectory();
    final database = WiremitDatabase.open(
      path.join(directory.path, 'wiremit.sqlite3'),
    );
    final controls = MockApiControls();
    final repository = LocalWiremitRepository(
      api: MockWiremitApi(
        loadDashboardJson: () =>
            rootBundle.loadString('assets/mock/dashboard.json'),
        controls: controls,
      ),
      database: database,
      cipher: DocumentCipher.withDeviceKey(
        const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.unlocked_this_device,
          ),
        ),
      ),
    );

    try {
      // A draft left by a terminated process belongs to an abandoned flow.
      repository.discardIdentityDocument();
      final auth = AuthBloc(repository.authenticate);
      final dashboard = DashboardBloc(repository);
      final wallet = WalletBloc(repository);
      final identity = IdentityBloc(repository);
      final authenticator = LocalAuthentication();
      final cardDetails = CardDetailsBloc(
        authenticate: () => authenticator.authenticate(
          localizedReason: 'Confirm your identity to show card details.',
        ),
      );
      final lifecycle = AppLifecycleListener(
        binding: binding,
        onStateChange: (state) {
          if (state == AppLifecycleState.resumed) return;
          if (!cardDetails.isClosed &&
              (state != AppLifecycleState.inactive ||
                  cardDetails.state.phase == CardDetailsPhase.revealed)) {
            cardDetails.add(const CardDetailsHidden());
          }
          if (state != AppLifecycleState.inactive && !identity.isClosed) {
            identity.add(const IdentityPoseHoldChanged(holding: false));
          }
        },
      );
      return WiremitLogic._(
        auth: auth,
        dashboard: dashboard,
        wallet: wallet,
        identity: identity,
        cardDetails: cardDetails,
        mockApiControls: controls,
        repository: repository,
        database: database,
        lifecycle: lifecycle,
      );
    } catch (_) {
      await repository.close();
      database.close();
      rethrow;
    }
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _lifecycle.dispose();
    try {
      await Future.wait([
        auth.close(),
        dashboard.close(),
        wallet.close(),
        identity.close(),
        cardDetails.close(),
      ]);
    } finally {
      try {
        await _repository.close();
      } finally {
        _database.close();
      }
    }
  }
}
