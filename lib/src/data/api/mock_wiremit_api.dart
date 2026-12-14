import 'dart:convert';
import 'dart:typed_data';

import '../../models/identity.dart';
import '../../models/validators.dart';
import '../../models/wallet.dart';
import 'dashboard_dto.dart';
import 'wiremit_api.dart';

final class MockApiControls {
  bool failDashboard = false;
  bool failLiveness = false;
  bool approveIdentityOnSubmit = false;
}

final class MockWiremitApi implements WiremitApi {
  MockWiremitApi({
    required Future<String> Function() loadDashboardJson,
    required MockApiControls controls,
    this.latency = const Duration(milliseconds: 350),
  }) : _loadDashboardJson = loadDashboardJson,
       _controls = controls;

  final Future<String> Function() _loadDashboardJson;
  final MockApiControls _controls;
  final Duration latency;

  @override
  Future<DashboardDto> fetchDashboard() async {
    await Future<void>.delayed(latency);
    if (_controls.failDashboard) {
      throw StateError('Simulated dashboard failure');
    }
    final json = jsonDecode(await _loadDashboardJson()) as Map<String, Object?>;
    return DashboardDto.fromJson(json);
  }

  @override
  Future<void> sendWalletCode(PaymentCard card, WalletProvider provider) async {
    await Future<void>.delayed(latency);
    _requireEligibleCard(card);
  }

  @override
  Future<void> provisionWallet(
    PaymentCard card,
    WalletProvider provider,
    String code,
  ) async {
    await Future<void>.delayed(latency);
    _requireEligibleCard(card);
    if (!isWalletCode(code) || code == '000000') {
      throw const WalletRequestRejected(WalletRejection.wrongCode);
    }
  }

  void _requireEligibleCard(PaymentCard card) {
    if (!card.walletEligible) {
      throw const WalletRequestRejected(WalletRejection.ineligible);
    }
  }

  @override
  Future<bool> checkLiveness(LivenessPrompt prompt) async {
    await Future<void>.delayed(latency);
    return !_controls.failLiveness;
  }

  @override
  Future<IdentityStatus> submitIdentity(
    IdentityDocument document,
    Uint8List bytes,
    List<LivenessPrompt> passedPrompts,
  ) async {
    await Future<void>.delayed(latency);
    validateDocument('capture.${document.format.name}', bytes);
    if (passedPrompts.length != LivenessPrompt.values.length ||
        passedPrompts.toSet().length != LivenessPrompt.values.length) {
      throw StateError('All liveness prompts must pass before submission');
    }
    return _controls.approveIdentityOnSubmit
        ? IdentityStatus.verified
        : IdentityStatus.inReview;
  }
}
