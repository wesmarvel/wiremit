import 'dart:typed_data';

import '../../models/identity.dart';
import '../../models/wallet.dart';
import 'dashboard_dto.dart';

enum WalletRejection { ineligible, wrongCode }

final class WalletRequestRejected implements Exception {
  const WalletRequestRejected(this.reason);

  final WalletRejection reason;
}

abstract interface class WiremitApi {
  Future<DashboardDto> fetchDashboard();

  Future<void> sendWalletCode(PaymentCard card, WalletProvider provider);

  Future<void> provisionWallet(
    PaymentCard card,
    WalletProvider provider,
    String code,
  );

  Future<bool> checkLiveness(LivenessPrompt prompt);

  Future<IdentityStatus> submitIdentity(
    IdentityDocument document,
    Uint8List bytes,
    List<LivenessPrompt> passedPrompts,
  );
}
