import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';

const identityStepCount = 3;
const dashboardActivityPreviewCount = 3;
const sampleDailySpendingLimitMinorUnits = 50000;

extension WalletProviderLabel on WalletProvider {
  String get displayName => switch (this) {
    WalletProvider.apple => 'Apple Wallet',
    WalletProvider.google => 'Google Wallet',
  };

  WmWalletBrand get buttonBrand => switch (this) {
    WalletProvider.apple => WmWalletBrand.apple,
    WalletProvider.google => WmWalletBrand.google,
  };
}

extension DocumentTypeLabel on DocumentType {
  String get displayName => switch (this) {
    DocumentType.passport => 'Passport',
    DocumentType.nationalId => 'National ID',
    DocumentType.driversLicence => 'Licence',
  };

  String get captureName => switch (this) {
    DocumentType.passport => 'Passport photo page',
    DocumentType.nationalId => 'National ID photo',
    DocumentType.driversLicence => 'Driver’s licence photo',
  };
}

extension LivenessPromptLabel on LivenessPrompt {
  String get label => switch (this) {
    LivenessPrompt.lookStraight => 'Look straight',
    LivenessPrompt.blink => 'Blink',
    LivenessPrompt.turnLeft => 'Turn left',
    LivenessPrompt.turnRight => 'Turn right',
    LivenessPrompt.smile => 'Smile',
  };

  String get instruction => switch (this) {
    LivenessPrompt.lookStraight => 'Look straight at the camera',
    LivenessPrompt.blink => 'Blink slowly',
    LivenessPrompt.turnLeft => 'Turn your head slowly to the left',
    LivenessPrompt.turnRight => 'Turn your head slowly to the right',
    LivenessPrompt.smile => 'Give a natural smile',
  };
}

extension IdentityStatusLabel on IdentityStatus {
  String get displayName => switch (this) {
    IdentityStatus.notStarted => 'Not started',
    IdentityStatus.inReview => 'In review',
    IdentityStatus.verified => 'Verified',
  };
}
