import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/wiremit.dart';

void main() {
  test(
    'formats the sample balance and preserves cents and negative amounts',
    () {
      expect(
        formatMoney(const Money(minorUnits: 124050, currency: 'USD')),
        'USD 1,240.50',
      );
      expect(
        formatMoney(const Money(minorUnits: -5, currency: 'USD')),
        '-USD 0.05',
      );
      expect(
        formatMoney(const Money(minorUnits: 0, currency: 'USD')),
        'USD 0.00',
      );
    },
  );

  test('accepts exactly six ASCII digits as a wallet code', () {
    expect(isWalletCode('000001'), isTrue);
    expect(isWalletCode('000000'), isTrue);
    expect(isWalletCode('12345'), isFalse);
    expect(isWalletCode('123456\n'), isFalse);
    expect(isWalletCode('１２３４５６'), isFalse);
  });

  test('validates document format, content signature, and size', () {
    final jpg = Uint8List.fromList([0xff, 0xd8, 0xff]);
    final png = Uint8List.fromList([
      0x89,
      0x50,
      0x4e,
      0x47,
      0x0d,
      0x0a,
      0x1a,
      0x0a,
    ]);
    final pdf = Uint8List.fromList('%PDF-'.codeUnits);
    expect(validateDocument('document.JPEG', jpg), DocumentFormat.jpg);
    expect(validateDocument('document.png', png), DocumentFormat.png);
    expect(validateDocument('document.pdf', pdf), DocumentFormat.pdf);

    expect(
      () => validateDocument('document.png', jpg),
      throwsA(
        isA<InvalidDocument>().having(
          (e) => e.problem,
          'problem',
          DocumentProblem.invalidContents,
        ),
      ),
    );
    expect(
      () => validateDocument('document.gif', jpg),
      throwsA(
        isA<InvalidDocument>().having(
          (e) => e.problem,
          'problem',
          DocumentProblem.unsupportedFormat,
        ),
      ),
    );
    final atLimit = Uint8List(maxDocumentBytes)..setAll(0, jpg);
    expect(validateDocument('document.jpg', atLimit), DocumentFormat.jpg);
    expect(
      () => validateDocument('document.jpg', Uint8List(maxDocumentBytes + 1)),
      throwsA(
        isA<InvalidDocument>().having(
          (e) => e.problem,
          'problem',
          DocumentProblem.tooLarge,
        ),
      ),
    );
  });
}
