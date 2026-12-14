import 'dart:async';
import 'dart:typed_data';

import '../models/dashboard.dart';
import '../models/demo_account.dart';
import '../models/identity.dart';
import '../models/validators.dart';
import '../models/wallet.dart';
import 'api/wiremit_api.dart';
import 'local/demo_password.dart';
import 'local/document_cipher.dart';
import 'local/wiremit_database.dart';

export 'api/wiremit_api.dart' show WalletRequestRejected, WalletRejection;

abstract interface class WiremitRepository {
  Future<DemoAccount?> authenticate(String email, String password);
  Stream<void> get dashboardChanges;
  Future<Dashboard> fetchDashboard();
  DashboardLocalState dashboardState(String? cardId);
  void setBalanceHidden(bool hidden);
  void setTheme(ThemePreference theme);
  void setCardControl(String cardId, CardControl control, bool enabled);

  WalletMembership? walletMembership(String cardId);
  Future<void> sendWalletCode(PaymentCard card, WalletProvider provider);
  Future<WalletMembership> provisionWallet(
    PaymentCard card,
    WalletProvider provider,
    String code,
  );

  IdentityStatus get identityStatus;
  Future<IdentityDocument> saveIdentityDocument({
    required DocumentType type,
    required DocumentSource source,
    required String fileName,
    required Uint8List bytes,
  });
  Future<Uint8List?> readIdentityDocument();
  void discardIdentityDocument();
  Future<bool> checkLiveness(LivenessPrompt prompt);
  Future<IdentityStatus> submitIdentity(List<LivenessPrompt> passedPrompts);
}

final class LocalWiremitRepository implements WiremitRepository {
  LocalWiremitRepository({
    required WiremitApi api,
    required WiremitDatabase database,
    required DocumentCipher cipher,
  }) : _api = api,
       _database = database,
       _cipher = cipher;

  final WiremitApi _api;
  final WiremitDatabase _database;
  final DocumentCipher _cipher;
  final _dashboardChanges = StreamController<void>.broadcast();

  @override
  Future<DemoAccount?> authenticate(String email, String password) async {
    final credential = _database.demoCredential();
    if (email.trim().toLowerCase() != credential.account.email ||
        password.isEmpty ||
        password.length > 256) {
      return null;
    }
    final matches = await matchesDemoPassword(
      password: password,
      salt: credential.salt,
      verifier: credential.verifier,
      iterations: credential.iterations,
    );
    return matches ? credential.account : null;
  }

  @override
  Stream<void> get dashboardChanges => _dashboardChanges.stream;

  @override
  Future<Dashboard> fetchDashboard() async =>
      (await _api.fetchDashboard()).toDomain();

  @override
  DashboardLocalState dashboardState(String? cardId) =>
      _database.dashboardState(cardId);

  @override
  void setBalanceHidden(bool hidden) {
    _database.setBalanceHidden(hidden);
    _dashboardChanges.add(null);
  }

  @override
  void setTheme(ThemePreference theme) {
    _database.setTheme(theme);
    _dashboardChanges.add(null);
  }

  @override
  void setCardControl(String cardId, CardControl control, bool enabled) {
    _database.setCardControl(cardId, control, enabled);
    _dashboardChanges.add(null);
  }

  @override
  WalletMembership? walletMembership(String cardId) =>
      _database.walletMembership(cardId);

  @override
  Future<void> sendWalletCode(PaymentCard card, WalletProvider provider) =>
      _api.sendWalletCode(card, provider);

  @override
  Future<WalletMembership> provisionWallet(
    PaymentCard card,
    WalletProvider provider,
    String code,
  ) async {
    final existing = _database.walletMembership(card.id);
    if (existing != null) return existing;

    await _api.provisionWallet(card, provider, code);
    final membership = _database.addWalletMembership(
      WalletMembership(
        cardId: card.id,
        provider: provider,
        addedAt: DateTime.now().toUtc(),
      ),
    );
    _dashboardChanges.add(null);
    return membership;
  }

  @override
  IdentityStatus get identityStatus => _database.identityStatus;

  @override
  Future<IdentityDocument> saveIdentityDocument({
    required DocumentType type,
    required DocumentSource source,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final format = validateDocument(fileName, bytes);
    final document = IdentityDocument(
      type: type,
      format: format,
      source: source,
    );
    final ciphertext = await _cipher.encrypt(bytes);
    _database.saveCapture(document, ciphertext);
    return document;
  }

  @override
  Future<Uint8List?> readIdentityDocument() async {
    final capture = _database.readCapture();
    return capture == null ? null : _cipher.decrypt(capture.ciphertext);
  }

  @override
  void discardIdentityDocument() => _database.deleteCapture();

  @override
  Future<bool> checkLiveness(LivenessPrompt prompt) =>
      _api.checkLiveness(prompt);

  @override
  Future<IdentityStatus> submitIdentity(
    List<LivenessPrompt> passedPrompts,
  ) async {
    final current = _database.identityStatus;
    if (current != IdentityStatus.notStarted) return current;

    final capture = _database.readCapture();
    if (capture == null) throw StateError('An identity document is required');
    final plaintext = await _cipher.decrypt(capture.ciphertext);
    try {
      final result = await _api.submitIdentity(
        capture.document,
        plaintext,
        passedPrompts,
      );
      final status = _database.completeIdentitySubmission(
        result,
        capture.ciphertext,
      );
      _dashboardChanges.add(null);
      return status;
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  Future<void> close() => _dashboardChanges.close();
}
