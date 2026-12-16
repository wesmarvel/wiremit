import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../../models/dashboard.dart';
import '../../models/demo_account.dart';
import '../../models/identity.dart';
import '../../models/wallet.dart';
import 'demo_account_seed.dart';

final class WiremitDatabase {
  WiremitDatabase.open(String path) : this._(sqlite3.open(path));

  WiremitDatabase.inMemory() : this._(sqlite3.openInMemory());

  WiremitDatabase._(this._db) {
    try {
      _db.execute('PRAGMA busy_timeout = 5000');
      _db.execute('PRAGMA secure_delete = ON');
      _transaction(() {
        final version = _db.userVersion;
        if (version < 0 || version > 4) {
          throw StateError('Unsupported database version $version');
        }
        if (version == 0) _createSchema();
        if (version < 2) {
          _db.execute("""
            CREATE TABLE card_controls (
              card_id TEXT PRIMARY KEY,
              frozen INTEGER NOT NULL,
              contactless INTEGER NOT NULL,
              online INTEGER NOT NULL
            )
          """);
        }
        if (version < 3) {
          _db.execute("""
            CREATE TABLE demo_account (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE,
              salt TEXT NOT NULL,
              verifier TEXT NOT NULL,
              iterations INTEGER NOT NULL
            )
          """);
          _db.execute('INSERT INTO demo_account VALUES (1, ?, ?, ?, ?, ?)', [
            DemoAccountSeed.account.name,
            DemoAccountSeed.account.email,
            DemoAccountSeed.salt,
            DemoAccountSeed.verifier,
            DemoAccountSeed.iterations,
          ]);
        }
        if (version == 3) {
          // Version 3 seeded an earlier test user; the password is unchanged.
          _db.execute(
            'UPDATE demo_account SET name = ?, email = ? WHERE id = 1',
            [DemoAccountSeed.account.name, DemoAccountSeed.account.email],
          );
        }
        _db.userVersion = 4;
      });
    } catch (_) {
      _db.dispose();
      rethrow;
    }
  }

  final Database _db;

  void _createSchema() {
    _db.execute("""
      CREATE TABLE app_state (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        balance_hidden INTEGER NOT NULL DEFAULT 0,
        theme TEXT NOT NULL DEFAULT 'system',
        identity_status TEXT NOT NULL DEFAULT 'notStarted'
      )
    """);
    _db.execute('INSERT INTO app_state (id) VALUES (1)');
    _db.execute("""
      CREATE TABLE wallet_membership (
        card_id TEXT PRIMARY KEY,
        provider TEXT NOT NULL,
        added_at TEXT NOT NULL
      )
    """);
    _db.execute("""
      CREATE TABLE identity_capture (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        document_type TEXT NOT NULL,
        format TEXT NOT NULL,
        source TEXT NOT NULL,
        ciphertext BLOB NOT NULL
      )
    """);
  }

  ({DemoAccount account, String salt, String verifier, int iterations})
  demoCredential() {
    final row = _db.select('SELECT * FROM demo_account WHERE id = 1').single;
    return (
      account: DemoAccount(
        name: row['name'] as String,
        email: row['email'] as String,
      ),
      salt: row['salt'] as String,
      verifier: row['verifier'] as String,
      iterations: row['iterations'] as int,
    );
  }

  DashboardLocalState dashboardState(String? cardId) {
    final row = _db.select('SELECT * FROM app_state WHERE id = 1').single;
    return DashboardLocalState(
      preferences: AppPreferences(
        balanceHidden: row['balance_hidden'] == 1,
        theme: ThemePreference.values.byName(row['theme'] as String),
      ),
      identityStatus: IdentityStatus.values.byName(
        row['identity_status'] as String,
      ),
      walletMembership: cardId == null ? null : walletMembership(cardId),
      cardControls: cardId == null
          ? const CardControls()
          : cardControls(cardId),
    );
  }

  CardControls cardControls(String cardId) {
    final rows = _db.select('SELECT * FROM card_controls WHERE card_id = ?', [
      cardId,
    ]);
    if (rows.isEmpty) return const CardControls();
    final row = rows.single;
    return CardControls(
      frozen: row['frozen'] == 1,
      contactlessEnabled: row['contactless'] == 1,
      onlineEnabled: row['online'] == 1,
    );
  }

  void setCardControl(String cardId, CardControl control, bool enabled) {
    _transaction(() {
      final updated = cardControls(cardId).withChange(control, enabled);
      _db.execute(
        """
        INSERT INTO card_controls (card_id, frozen, contactless, online)
        VALUES (?, ?, ?, ?) ON CONFLICT(card_id) DO UPDATE SET
          frozen = excluded.frozen,
          contactless = excluded.contactless,
          online = excluded.online
      """,
        [
          cardId,
          updated.frozen ? 1 : 0,
          updated.contactlessEnabled ? 1 : 0,
          updated.onlineEnabled ? 1 : 0,
        ],
      );
    });
  }

  void setBalanceHidden(bool hidden) {
    _db.execute('UPDATE app_state SET balance_hidden = ? WHERE id = 1', [
      hidden ? 1 : 0,
    ]);
  }

  void setTheme(ThemePreference theme) {
    _db.execute('UPDATE app_state SET theme = ? WHERE id = 1', [theme.name]);
  }

  WalletMembership? walletMembership(String cardId) {
    final rows = _db.select(
      'SELECT * FROM wallet_membership WHERE card_id = ?',
      [cardId],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return WalletMembership(
      cardId: cardId,
      provider: WalletProvider.values.byName(row['provider'] as String),
      addedAt: DateTime.parse(row['added_at'] as String),
    );
  }

  WalletMembership addWalletMembership(WalletMembership membership) {
    _db.execute(
      'INSERT OR IGNORE INTO wallet_membership (card_id, provider, added_at) VALUES (?, ?, ?)',
      [
        membership.cardId,
        membership.provider.name,
        membership.addedAt.toIso8601String(),
      ],
    );
    return walletMembership(membership.cardId)!;
  }

  IdentityStatus get identityStatus {
    final row = _db
        .select('SELECT identity_status FROM app_state WHERE id = 1')
        .single;
    return IdentityStatus.values.byName(row['identity_status'] as String);
  }

  void saveCapture(IdentityDocument document, Uint8List ciphertext) {
    _transaction(() {
      if (identityStatus != IdentityStatus.notStarted) {
        throw StateError('Identity has already been submitted');
      }
      _db.execute(
        """
        INSERT OR REPLACE INTO identity_capture
        (id, document_type, format, source, ciphertext) VALUES (1, ?, ?, ?, ?)
      """,
        [
          document.type.name,
          document.format.name,
          document.source.name,
          ciphertext,
        ],
      );
    });
  }

  ({IdentityDocument document, Uint8List ciphertext})? readCapture() {
    final rows = _db.select('SELECT * FROM identity_capture WHERE id = 1');
    if (rows.isEmpty) return null;
    final row = rows.single;
    return (
      document: IdentityDocument(
        type: DocumentType.values.byName(row['document_type'] as String),
        format: DocumentFormat.values.byName(row['format'] as String),
        source: DocumentSource.values.byName(row['source'] as String),
      ),
      ciphertext: row['ciphertext'] as Uint8List,
    );
  }

  void deleteCapture() {
    _db.execute('DELETE FROM identity_capture WHERE id = 1');
  }

  IdentityStatus completeIdentitySubmission(
    IdentityStatus status,
    Uint8List expectedCiphertext,
  ) {
    if (status == IdentityStatus.notStarted) {
      throw ArgumentError.value(
        status,
        'status',
        'Submission must update identity status',
      );
    }
    return _transaction(() {
      final current = identityStatus;
      if (current != IdentityStatus.notStarted) return current;
      _db.execute(
        'DELETE FROM identity_capture WHERE id = 1 AND ciphertext = ?',
        [expectedCiphertext],
      );
      if (_db.updatedRows != 1) {
        throw StateError('The identity capture changed during submission');
      }
      _db.execute('UPDATE app_state SET identity_status = ? WHERE id = 1', [
        status.name,
      ]);
      return status;
    });
  }

  T _transaction<T>(T Function() run) {
    _db.execute('BEGIN IMMEDIATE');
    try {
      final result = run();
      _db.execute('COMMIT');
      return result;
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  void close() => _db.dispose();
}
