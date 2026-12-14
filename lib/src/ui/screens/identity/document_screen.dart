import 'dart:async';

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../../wiremit.dart';
import '../../constants/ui_labels.dart';
import '../../platform/capture_camera.dart';
import '../../widgets/camera_widgets.dart';
import '../../widgets/document_preview.dart';

class IdentityDocumentScreen extends StatefulWidget {
  const IdentityDocumentScreen({
    super.key,
    required this.state,
    required this.onContinue,
  });

  final IdentityState state;
  final VoidCallback onContinue;

  @override
  State<IdentityDocumentScreen> createState() => _IdentityDocumentScreenState();
}

class _IdentityDocumentScreenState extends State<IdentityDocumentScreen> {
  late final CaptureCamera _camera;
  late final IdentityBloc _identity;
  bool _working = false;
  String? _inputIssue;

  @override
  void initState() {
    super.initState();
    _camera = CaptureCamera();
    _identity = context.read<IdentityBloc>();
    if (_identity.state.documentType == null) {
      _identity.add(const IdentityDocumentTypeSelected(DocumentType.passport));
    }
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    if (_working) return;
    setState(() {
      _working = true;
      _inputIssue = null;
    });
    FilePickerResult? result;
    try {
      result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (!mounted || result == null) return;
      final file = result.files.single;
      if (file.size > maxDocumentBytes) {
        setState(() => _inputIssue = 'Choose a file that’s 5 MB or smaller.');
        return;
      }
      final bytes = await file.xFile.readAsBytes();
      try {
        if (!mounted) return;
        _identity.add(
          IdentityDocumentCaptured(
            fileName: file.name,
            bytes: bytes,
            source: DocumentSource.upload,
          ),
        );
        await _camera.closePreview();
      } finally {
        bytes.fillRange(0, bytes.length, 0);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _inputIssue =
              'Couldn’t open this file. Choose another file and try again.',
        );
      }
    } finally {
      if (result != null) {
        try {
          await FilePicker.clearTemporaryFiles();
        } catch (_) {
          // Some platforms open the selected document directly.
        }
      }
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _takePhoto() async {
    if (_working) return;
    setState(() {
      _working = true;
      _inputIssue = null;
    });
    try {
      final bytes = await _camera.captureDocument();
      try {
        if (!mounted) return;
        _identity.add(
          IdentityDocumentCaptured(
            fileName: 'capture.jpg',
            bytes: bytes,
            source: DocumentSource.camera,
          ),
        );
        await _camera.closePreview();
      } finally {
        bytes.fillRange(0, bytes.length, 0);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _inputIssue =
              'Couldn’t take the photo. Try again or upload a file.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  String? get _issue =>
      _inputIssue ??
      switch (widget.state.issue) {
        IdentityIssue.invalidDocument => switch (widget.state.documentProblem) {
          DocumentProblem.tooLarge => 'Choose a file that’s 5 MB or smaller.',
          DocumentProblem.unsupportedFormat =>
            'Choose a JPG, PNG, or PDF file.',
          _ => 'This file couldn’t be read. Try another JPG, PNG, or PDF.',
        },
        IdentityIssue.storageFailed =>
          'Couldn’t save the document securely. Try again.',
        IdentityIssue.chooseDocumentType => 'Choose a document type first.',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final document = widget.state.document;
    return ListenableBuilder(
      listenable: _camera,
      builder: (context, _) {
        final access = _camera.access;
        final ready = access == CameraAccess.ready;
        final busy =
            _working ||
            access == CameraAccess.opening ||
            widget.state.phase == IdentityPhase.savingDocument;
        return WmPage(
          title: 'Verify identity',
          bottom: document != null
              ? WmFlowFooter(
                  children: [
                    WmButton(
                      label: 'Continue',
                      onPressed: busy ? null : widget.onContinue,
                    ),
                    WmButton(
                      label: 'Retake document',
                      kind: WmButtonKind.text,
                      onPressed: busy
                          ? null
                          : () => _identity.add(
                              const IdentityDocumentRetakeRequested(),
                            ),
                    ),
                  ],
                )
              : WmFlowFooter(
                  children: [
                    if (ready)
                      Center(
                        child: IconButton.filled(
                          tooltip: 'Capture photo',
                          onPressed: busy ? null : _takePhoto,
                          icon: const Icon(Icons.camera_alt_outlined),
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(56),
                            backgroundColor: context.wmColors.primary,
                            foregroundColor: context.wmColors.onPrimary,
                          ),
                        ),
                      )
                    else
                      WmButton(
                        label: busy ? 'Preparing document' : 'Use camera',
                        icon: Icons.camera_alt_outlined,
                        busy: busy,
                        onPressed: () => requestIdentityCamera(
                          context,
                          _camera,
                          CameraLensDirection.back,
                        ),
                      ),
                    WmButton(
                      label: 'Upload a file',
                      kind: WmButtonKind.text,
                      onPressed: busy ? null : _pickDocument,
                    ),
                    Text(
                      'JPG, PNG or PDF · up to 5 MB',
                      textAlign: TextAlign.center,
                      style: context.wmText.bodySmall?.copyWith(
                        color: context.wmColors.secondaryInk,
                      ),
                    ),
                  ],
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const WmStepIndicator(
                step: 1,
                total: identityStepCount,
                label: 'Identity document',
              ),
              const SizedBox(height: WmTokens.lg),
              WmSegmentedControl(
                segments: [
                  for (final type in DocumentType.values)
                    WmSegment(type, type.displayName),
                ],
                selected: widget.state.documentType ?? DocumentType.passport,
                onChanged: (type) {
                  if (busy) return;
                  setState(() => _inputIssue = null);
                  _identity.add(IdentityDocumentTypeSelected(type));
                },
              ),
              const SizedBox(height: WmTokens.lg),
              WmCameraFrame(
                shape: WmFrameShape.document,
                previewActive:
                    ready ||
                    (document != null && document.format != DocumentFormat.pdf),
                child: document != null
                    ? DocumentPreview(
                        key: ObjectKey(document),
                        document: document,
                      )
                    : IdentityCameraPreview(
                        controller: _camera.controller,
                        icon: Icons.document_scanner_outlined,
                        label: access == CameraAccess.opening
                            ? 'Opening camera'
                            : 'Document camera preview',
                      ),
              ),
              const SizedBox(height: WmTokens.lg),
              Center(
                child: Text(
                  document == null
                      ? 'Fit the whole document inside the frame'
                      : 'Document ready',
                  style: context.wmText.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: WmTokens.sm),
              if (document == null) ...[
                const Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: WmTokens.sm,
                    runSpacing: WmTokens.sm,
                    children: [
                      WmStatusChip(label: 'No glare'),
                      WmStatusChip(label: 'All corners visible'),
                      WmStatusChip(label: 'In focus'),
                    ],
                  ),
                ),
                CameraAccessMessage(
                  access: access,
                  fallback: 'You can upload your document instead.',
                ),
              ],
              if (_issue case final issue?) ...[
                const SizedBox(height: WmTokens.lg),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    issue,
                    style: context.wmText.bodyMedium?.copyWith(
                      color: context.wmColors.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
