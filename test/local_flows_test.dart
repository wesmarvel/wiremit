import 'dart:ffi';
import 'dart:io';
import 'dart:math';

import 'package:bloc/bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/open.dart';
import 'package:wiremit/src/data/api/mock_wiremit_api.dart';
import 'package:wiremit/src/data/local/document_cipher.dart';
import 'package:wiremit/src/data/local/wiremit_database.dart';
import 'package:wiremit/src/data/wiremit_repository.dart';
import 'package:wiremit/wiremit.dart';

Future<S> _dispatch<E, S>(Bloc<E, S> bloc, E event, bool Function(S) matches) {
  final next = bloc.stream
      .firstWhere(matches)
      .timeout(const Duration(seconds: 4));
  bloc.add(event);
  return next;
}

final _sampleDocument = Uint8List.fromList('%PDF-simulated'.codeUnits);

Future<void> _saveDocument(IdentityBloc bloc) async {
  await _dispatch(
    bloc,
    const IdentityDocumentTypeSelected(DocumentType.passport),
    (state) => state.documentType == DocumentType.passport,
  );
  await _dispatch(
    bloc,
    IdentityDocumentCaptured(
      fileName: 'practice.pdf',
      bytes: _sampleDocument,
      source: DocumentSource.upload,
    ),
    (state) => state.phase == IdentityPhase.document && state.document != null,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    if (Platform.isWindows) {
      open.overrideFor(
        OperatingSystem.windows,
        () => DynamicLibrary.open('winsqlite3.dll'),
      );
    }
  });

  late WiremitDatabase database;
  late MockApiControls controls;
  late LocalWiremitRepository repository;

  setUp(() {
    database = WiremitDatabase.inMemory();
    controls = MockApiControls();
    repository = LocalWiremitRepository(
      api: MockWiremitApi(
        loadDashboardJson: () =>
            rootBundle.loadString('assets/mock/dashboard.json'),
        controls: controls,
        latency: Duration.zero,
      ),
      database: database,
      cipher: DocumentCipher(loadKey: () async => Uint8List(32)),
    );
  });

  tearDown(() async {
    await repository.close();
    database.close();
  });

  test(
    'dashboard loads, retries and generates the same activity on refresh',
    () async {
      final bloc = DashboardBloc(repository);
      addTearDown(bloc.close);

      controls.failDashboard = true;
      final phaseChanges = <DashboardPhase>[];
      final phases = bloc.stream.listen(
        (state) => phaseChanges.add(state.phase),
      );
      addTearDown(phases.cancel);
      await _dispatch(
        bloc,
        const DashboardRequested(),
        (state) => state.phase == DashboardPhase.failure,
      );
      expect(
        phaseChanges,
        containsAllInOrder([DashboardPhase.loading, DashboardPhase.failure]),
      );

      controls.failDashboard = false;
      final first = await _dispatch(
        bloc,
        const DashboardRequested(),
        (state) => state.phase == DashboardPhase.ready,
      );
      final data = first.dashboard!;
      expect(data.customer.name, 'Wesley Mambinge');
      expect(formatMoney(data.balance), 'USD 1,240.50');
      expect(data.card.expiryLabel, '08/29');
      expect(data.activity.map((item) => item.id).toSet(), hasLength(1000));

      final refreshed = await _dispatch(
        bloc,
        const DashboardRequested(),
        (state) => state.phase == DashboardPhase.ready,
      );
      expect(
        refreshed.dashboard!.activity.map((item) => item.amount.minorUnits),
        orderedEquals(data.activity.map((item) => item.amount.minorUnits)),
      );

      await _dispatch(
        bloc,
        const DashboardBalanceVisibilityChanged(hidden: true),
        (state) => state.local.preferences.balanceHidden,
      );
      await _dispatch(
        bloc,
        const DashboardThemeChanged(ThemePreference.dark),
        (state) => state.local.preferences.theme == ThemePreference.dark,
      );
      expect(
        database.dashboardState(data.card.id).preferences.balanceHidden,
        isTrue,
      );
      expect(
        database.dashboardState(data.card.id).preferences.theme,
        ThemePreference.dark,
      );
    },
  );

  test('wallet adds once and updates the dashboard from SQLite', () async {
    final dashboard = DashboardBloc(repository);
    final wallet = WalletBloc(repository);
    addTearDown(dashboard.close);
    addTearDown(wallet.close);

    final loaded = await _dispatch(
      dashboard,
      const DashboardRequested(),
      (state) => state.phase == DashboardPhase.ready,
    );
    final card = loaded.dashboard!.card;
    await _dispatch(
      wallet,
      WalletStarted(card: card, provider: WalletProvider.google),
      (state) => state.phase == WalletPhase.confirmation,
    );
    await _dispatch(
      wallet,
      const WalletCodeSubmitted('123456'),
      (state) => state.issue == WalletIssue.termsRequired,
    );
    await _dispatch(
      wallet,
      const WalletTermsChanged(accepted: true),
      (state) => state.termsAccepted,
    );

    final dashboardUpdated = dashboard.stream.firstWhere(
      (state) => state.local.walletMembership != null,
    );
    await _dispatch(
      wallet,
      const WalletCodeSubmitted('000001'),
      (state) => state.phase == WalletPhase.added,
    );
    expect(
      (await dashboardUpdated).local.walletMembership!.provider,
      WalletProvider.google,
    );
    expect(database.walletMembership(card.id)?.provider, WalletProvider.google);

    final duplicate = await _dispatch(
      wallet,
      WalletStarted(card: card, provider: WalletProvider.apple),
      (state) => state.phase == WalletPhase.alreadyAdded,
    );
    expect(duplicate.membership?.provider, WalletProvider.google);
  });

  test(
    'wallet preserves wrong attempts across resend and locks after three',
    () async {
      final card = (await repository.fetchDashboard()).card;
      final wallet = WalletBloc(
        repository,
        resendDelay: const Duration(milliseconds: 180),
      );
      addTearDown(wallet.close);
      final confirmation = await _dispatch(
        wallet,
        WalletStarted(card: card, provider: WalletProvider.apple),
        (state) => state.phase == WalletPhase.confirmation,
      );
      expect(confirmation.canResend, isFalse);

      await _dispatch(
        wallet,
        const WalletTermsChanged(accepted: true),
        (state) => state.termsAccepted,
      );
      final invalid = await _dispatch(
        wallet,
        const WalletCodeSubmitted('12345'),
        (state) => state.issue == WalletIssue.invalidCode,
      );
      expect(invalid.failedAttempts, 0);

      await _dispatch(
        wallet,
        const WalletCodeSubmitted('000000'),
        (state) => state.failedAttempts == 1,
      );
      if (!wallet.state.canResend) {
        await wallet.stream.firstWhere((state) => state.canResend);
      }
      final resent = await _dispatch(
        wallet,
        const WalletCodeResendRequested(),
        (state) => state.phase == WalletPhase.confirmation && !state.canResend,
      );
      expect(resent.failedAttempts, 1);

      await _dispatch(
        wallet,
        const WalletCodeSubmitted('000000'),
        (state) => state.failedAttempts == 2,
      );
      final locked = await _dispatch(
        wallet,
        const WalletCodeSubmitted('000000'),
        (state) => state.phase == WalletPhase.failed,
      );
      expect(locked.failedAttempts, 3);
      expect(locked.issue, WalletIssue.attemptLimit);
      expect(database.walletMembership(card.id), isNull);
    },
  );

  test(
    'wallet rejects an ineligible card before showing confirmation',
    () async {
      final wallet = WalletBloc(repository);
      addTearDown(wallet.close);
      const card = PaymentCard(
        id: 'ineligible-test',
        name: 'Wiremit Visa',
        lastFour: '4417',
        expiryMonth: 8,
        expiryYear: 2029,
        walletEligible: false,
      );
      final rejected = await _dispatch(
        wallet,
        const WalletStarted(card: card, provider: WalletProvider.google),
        (state) => state.phase == WalletPhase.failed,
      );
      expect(rejected.issue, WalletIssue.ineligible);
    },
  );

  test('identity times out if the customer does not hold the pose', () async {
    final bloc = IdentityBloc(
      repository,
      checkTimeout: const Duration(milliseconds: 50),
      tickInterval: const Duration(milliseconds: 5),
    );
    addTearDown(bloc.close);
    await _saveDocument(bloc);

    final failed = await _dispatch(
      bloc,
      const IdentityLivenessStarted(),
      (state) => state.phase == IdentityPhase.livenessFailed,
    );
    expect(failed.issue, IdentityIssue.livenessTimedOut);
    expect(database.readCapture(), isNotNull);

    await _dispatch(
      bloc,
      const IdentityAbandoned(),
      (state) => state.phase == IdentityPhase.document,
    );
    expect(database.readCapture(), isNull);
  });

  test(
    'identity retries liveness, completes every prompt and deletes the encrypted capture',
    () async {
      final bloc = IdentityBloc(
        repository,
        holdDuration: const Duration(milliseconds: 12),
        checkTimeout: const Duration(milliseconds: 600),
        tickInterval: const Duration(milliseconds: 5),
        random: Random(4417),
      );
      final dashboard = DashboardBloc(repository);
      addTearDown(bloc.close);
      addTearDown(dashboard.close);
      await _dispatch(
        dashboard,
        const DashboardRequested(),
        (state) => state.phase == DashboardPhase.ready,
      );
      await _saveDocument(bloc);

      final capture = database.readCapture()!;
      expect(capture.ciphertext.length, _sampleDocument.length + 28);
      expect(capture.ciphertext, isNot(orderedEquals(_sampleDocument)));
      expect(
        await repository.readIdentityDocument(),
        orderedEquals(_sampleDocument),
      );

      controls.failLiveness = true;
      await _dispatch(
        bloc,
        const IdentityLivenessStarted(),
        (state) => state.phase == IdentityPhase.liveness,
      );
      final failed = await _dispatch(
        bloc,
        const IdentityPoseHoldChanged(holding: true),
        (state) => state.phase == IdentityPhase.livenessFailed,
      );
      expect(failed.issue, IdentityIssue.livenessCheckFailed);

      controls.failLiveness = false;
      final retry = await _dispatch(
        bloc,
        const IdentityLivenessStarted(),
        (state) => state.phase == IdentityPhase.liveness,
      );
      expect(
        retry.liveness!.prompts.toSet(),
        unorderedEquals(LivenessPrompt.values),
      );
      for (
        var completed = 1;
        completed <= LivenessPrompt.values.length;
        completed++
      ) {
        await _dispatch(
          bloc,
          const IdentityPoseHoldChanged(holding: true),
          (state) => state.liveness?.completed == completed,
        );
      }
      expect(bloc.state.phase, IdentityPhase.review);

      await _dispatch(
        bloc,
        const IdentitySubmissionRequested(),
        (state) => state.issue == IdentityIssue.consentRequired,
      );
      await _dispatch(
        bloc,
        const IdentityConsentChanged(given: true),
        (state) => state.consentGiven,
      );
      final dashboardUpdated = dashboard.stream.firstWhere(
        (state) => state.local.identityStatus == IdentityStatus.inReview,
      );
      final submitted = await _dispatch(
        bloc,
        const IdentitySubmissionRequested(),
        (state) => state.phase == IdentityPhase.submitted,
      );
      expect(submitted.status, IdentityStatus.inReview);
      expect(
        (await dashboardUpdated).local.identityStatus,
        IdentityStatus.inReview,
      );
      expect(database.readCapture(), isNull);
    },
  );

  test(
    'SQLite preserves preferences, wallet and verification status on reopen',
    () {
      final directory = Directory.systemTemp.createTempSync('wiremit-test-');
      final dbPath = path.join(directory.path, 'wiremit.sqlite3');
      addTearDown(() {
        File(dbPath).deleteSync();
        directory.deleteSync();
      });
      final first = WiremitDatabase.open(dbPath);
      try {
        first.setBalanceHidden(true);
        first.setTheme(ThemePreference.light);
        first.addWalletMembership(
          WalletMembership(
            cardId: 'test-card',
            provider: WalletProvider.apple,
            addedAt: DateTime.utc(2026, 12, 11),
          ),
        );
        final ciphertext = Uint8List.fromList([7, 12, 11]);
        first.saveCapture(
          const IdentityDocument(
            type: DocumentType.nationalId,
            format: DocumentFormat.pdf,
            source: DocumentSource.upload,
          ),
          ciphertext,
        );
        first.completeIdentitySubmission(IdentityStatus.verified, ciphertext);
      } finally {
        first.close();
      }

      final reopened = WiremitDatabase.open(dbPath);
      try {
        final state = reopened.dashboardState('test-card');
        expect(state.preferences.balanceHidden, isTrue);
        expect(state.preferences.theme, ThemePreference.light);
        expect(state.walletMembership?.provider, WalletProvider.apple);
        expect(state.identityStatus, IdentityStatus.verified);
        expect(reopened.readCapture(), isNull);
      } finally {
        reopened.close();
      }
    },
  );
}
