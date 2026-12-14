import 'dart:typed_data';

import 'identity.dart';

final _walletCode = RegExp(r'^[0-9]{6}$');

bool isWalletCode(String value) =>
    value.length == 6 && _walletCode.hasMatch(value);

const maxDocumentBytes = 5 * 1000 * 1000;

enum DocumentProblem { unsupportedFormat, invalidContents, tooLarge }

final class InvalidDocument implements Exception {
  const InvalidDocument(this.problem);

  final DocumentProblem problem;
}

DocumentFormat validateDocument(String fileName, Uint8List bytes) {
  if (bytes.length > maxDocumentBytes) {
    throw const InvalidDocument(DocumentProblem.tooLarge);
  }

  final dot = fileName.lastIndexOf('.');
  final extension = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  final (format, signature) = switch (extension) {
    'jpeg' || 'jpg' => (DocumentFormat.jpg, const [0xff, 0xd8, 0xff]),
    'png' => (
      DocumentFormat.png,
      const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a],
    ),
    'pdf' => (DocumentFormat.pdf, const [0x25, 0x50, 0x44, 0x46, 0x2d]),
    _ => throw const InvalidDocument(DocumentProblem.unsupportedFormat),
  };
  if (bytes.length < signature.length ||
      signature.indexed.any((entry) => bytes[entry.$1] != entry.$2)) {
    throw const InvalidDocument(DocumentProblem.invalidContents);
  }
  return format;
}
