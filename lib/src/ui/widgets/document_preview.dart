import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';
import '../constants/ui_labels.dart';

class DocumentPreview extends StatefulWidget {
  const DocumentPreview({
    super.key,
    required this.document,
    this.thumbnail = false,
  });

  final IdentityDocument document;
  final bool thumbnail;

  @override
  State<DocumentPreview> createState() => _DocumentPreviewState();
}

class _DocumentPreviewState extends State<DocumentPreview> {
  late final Future<MemoryImage?> _preview;

  @override
  void initState() {
    super.initState();
    _preview = widget.document.format == DocumentFormat.pdf
        ? Future.value(null)
        : context.read<WiremitRepository>().readIdentityDocument().then(
            (bytes) => bytes == null ? null : MemoryImage(bytes),
          );
  }

  @override
  void dispose() {
    unawaited(
      _preview.then<void>((image) async {
        await image?.evict();
      }, onError: (Object _, StackTrace _) {}),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final file = widget.document;
    final icon = file.format == DocumentFormat.pdf
        ? Icons.picture_as_pdf_outlined
        : Icons.badge_outlined;
    final fallback = widget.thumbnail
        ? Icon(icon, color: context.wmColors.primary)
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: context.wmColors.primary, size: 36),
              const SizedBox(height: WmTokens.sm),
              Text(
                file.format == DocumentFormat.pdf
                    ? 'PDF document'
                    : file.type.captureName,
              ),
            ],
          );
    return Semantics(
      label: file.type.captureName,
      image: true,
      child: FutureBuilder(
        future: _preview,
        builder: (context, snapshot) {
          final preview = snapshot.data;
          if (preview == null) return Center(child: fallback);
          return Image(
            image: preview,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => Center(child: fallback),
          );
        },
      ),
    );
  }
}
