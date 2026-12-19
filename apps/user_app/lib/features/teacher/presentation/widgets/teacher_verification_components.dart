import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../../application/teacher_providers.dart';
import '../../data/teacher_file_picker.dart';
import '../../domain/teacher_models.dart';

/// Returns semantic badge color variant matching [VerificationStatus].
AppBadgeVariant verificationBadgeVariant(VerificationStatus status) {
  return switch (status) {
    VerificationStatus.approved => AppBadgeVariant.success,
    VerificationStatus.pending => AppBadgeVariant.info,
    VerificationStatus.resubmissionRequired => AppBadgeVariant.warning,
    VerificationStatus.rejected => AppBadgeVariant.error,
    VerificationStatus.unsubmitted => AppBadgeVariant.warning,
  };
}

/// Shared status banner accurately reflecting `teacher_profiles.verification_status`
/// and `trg_teacher_profiles_guard` boundaries without client-side spoofing.
class TeacherVerificationBanner extends StatelessWidget {
  /// Creates a [TeacherVerificationBanner].
  const TeacherVerificationBanner({
    required this.status,
    required this.hasDocuments,
    super.key,
    this.rejectionReason,
    this.verifiedAt,
    this.actionLabel,
    this.onAction,
  });

  /// Admin-controlled profile verification state.
  final VerificationStatus status;

  /// Whether at least one row exists in `public.teacher_documents`.
  final bool hasDocuments;

  /// Optional admin rejection or resubmission note.
  final String? rejectionReason;

  /// Optional admin verification timestamp.
  final DateTime? verifiedAt;

  /// Optional CTA label.
  final String? actionLabel;

  /// Optional CTA callback.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final reasonNote = rejectionReason?.trim().isNotEmpty == true
        ? ' Admin note: ${rejectionReason!.trim()}'
        : '';

    return switch (status) {
      VerificationStatus.approved => AppStatusBanner(
          variant: AppBadgeVariant.success,
          title: 'Verification Approved',
          message:
              'Your teaching credentials are verified.${verifiedAt != null ? ' Verified on ${verifiedAt!.toIso8601String().split('T').first}.' : ''} Approved documents stay locked against edits.',
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      VerificationStatus.pending => AppStatusBanner(
          title: 'Pending Admin Verification',
          message:
              'Your profile and uploaded verification documents are queued for authorized admin review.',
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      VerificationStatus.rejected => AppStatusBanner(
          variant: AppBadgeVariant.error,
          title: 'Verification Rejected',
          message:
              'Your application was not approved.$reasonNote Review feedback and upload corrected documents if eligible.',
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      VerificationStatus.resubmissionRequired => AppStatusBanner(
          variant: AppBadgeVariant.warning,
          title: 'Document Resubmission Required',
          message:
              'Authorized verification reviewers requested updated documents.$reasonNote',
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      VerificationStatus.unsubmitted => hasDocuments
          ? AppStatusBanner(
              title: 'Documents Uploaded (Pending Admin Review Intake)',
              message:
                  'Your documents are securely saved as pending. Profile verification status updates automatically only when reviewed by an authorized admin.',
              actionLabel: actionLabel,
              onAction: onAction,
            )
          : AppStatusBanner(
              variant: AppBadgeVariant.warning,
              title: 'Verification Unsubmitted',
              message:
                  'Complete your profile, subjects, schedule, and upload ID & qualification documents to prepare for verification.',
              actionLabel: actionLabel,
              onAction: onAction,
            ),
    };
  }
}

/// Reusable secure file-picker & private Supabase Storage upload card
/// supporting `teacher-documents` and `qualification-certificates`.
class TeacherDocumentUploadSection extends ConsumerStatefulWidget {
  /// Creates a [TeacherDocumentUploadSection].
  const TeacherDocumentUploadSection({
    required this.documents,
    super.key,
    this.title = 'Upload Verification or Qualification Document',
  });

  /// Current uploaded documents from `public.teacher_documents`.
  final List<TeacherDocumentRecord> documents;

  /// Card header title.
  final String title;

  @override
  ConsumerState<TeacherDocumentUploadSection> createState() =>
      _TeacherDocumentUploadSectionState();
}

class _TeacherDocumentUploadSectionState
    extends ConsumerState<TeacherDocumentUploadSection> {
  TeacherDocumentTypeOption _documentType =
      TeacherDocumentTypeOption.degreeCertificate;
  TeacherDocumentBucket _bucket =
      TeacherDocumentBucket.qualificationCertificates;
  bool _isBusy = false;
  String? _statusMessage;
  String? _errorMessage;

  Future<void> _pickAndUpload() async {
    setState(() {
      _isBusy = true;
      _statusMessage = null;
      _errorMessage = null;
    });
    try {
      final picked = await ref.read(teacherFilePickerProvider).pickDocument();
      if (picked == null) {
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      final uploaded =
          await ref.read(teacherActionsControllerProvider).uploadDocument(
                documentType: _documentType.wireValue,
                bucket: _bucket,
                file: picked,
              );
      if (mounted) {
        setState(
          () => _statusMessage =
              'Uploaded "${uploaded.displayFileName}" privately to ${_bucket.bucketId}.',
        );
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Object {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Document upload failed. Confirm file size is under 5 MB (PDF, JPEG, or PNG).',
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _previewSignedUrl(TeacherDocumentRecord doc) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      final url = await ref
          .read(teacherActionsControllerProvider)
          .createSignedDocumentUrl(
            bucket: doc.storageBucket,
            storagePath: doc.storagePath,
          );
      if (!mounted) return;
      setState(() => _isBusy = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Private Document Link Ready'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${TeacherDocumentTypeOption.labelFor(doc.documentType)} · ${doc.displayFileName}',
                style: AppTypography.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'A temporary 60-second signed access URL was generated inside your isolated Storage folder:',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              SelectableText(url, style: AppTypography.labelSmall),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _deleteDocument(TeacherDocumentRecord doc) async {
    if (!doc.canOwnerDelete) {
      setState(
        () => _errorMessage =
            'Approved documents are locked by security policy and cannot be removed.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Document?'),
        content: Text(
          'Remove "${doc.displayFileName}" from ${doc.storageBucket.bucketId}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).deleteDocument(doc);
      if (mounted) {
        setState(() => _statusMessage = 'Document removed.');
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          title: widget.title,
          subtitle:
              'Private storage buckets only · Max 5 MB · Allowed formats: PDF, JPEG, PNG',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_statusMessage != null) ...[
                AppStatusBanner(
                  variant: AppBadgeVariant.success,
                  message: _statusMessage!,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_errorMessage != null) ...[
                AppStatusBanner(
                  variant: AppBadgeVariant.error,
                  message: _errorMessage!,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const Text('Document Type', style: AppTypography.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final option in TeacherDocumentTypeOption.values)
                    ChoiceChip(
                      label: Text(option.displayLabel),
                      selected: _documentType == option,
                      onSelected: _isBusy
                          ? null
                          : (_) => setState(() {
                                _documentType = option;
                                _bucket = option.recommendedBucket;
                              }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Target Private Bucket',
                style: AppTypography.labelLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final bucket in TeacherDocumentBucket.values)
                    ChoiceChip(
                      label: Text(bucket.displayLabel),
                      selected: _bucket == bucket,
                      onSelected: _isBusy
                          ? null
                          : (_) => setState(() => _bucket = bucket),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Select PDF / Image & Upload',
                icon: Icons.upload_file_outlined,
                isExpanded: true,
                isLoading: _isBusy,
                onPressed: _pickAndUpload,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Uploaded Documents (${widget.documents.length})',
          subtitle:
              'Approved verification documents are locked against modification or deletion',
          child: widget.documents.isEmpty
              ? const AppEmptyState(
                  icon: Icons.folder_outlined,
                  title: 'No Documents Uploaded Yet',
                  message:
                      'Upload at least one photo ID and qualification certificate above for reviewer inspection.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final doc in widget.documents) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  TeacherDocumentTypeOption.labelFor(
                                    doc.documentType,
                                  ),
                                  style: AppTypography.titleSmall,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  '${doc.displayFileName} · ${doc.storageBucket.bucketId}',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: themeExt.textSecondary,
                                  ),
                                ),
                                if (doc.reviewNotes != null &&
                                    doc.reviewNotes!.trim().isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    'Reviewer note: ${doc.reviewNotes!.trim()}',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: themeExt.warning,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppBadge(
                            label: verificationStatusLabel(doc.status),
                            variant: verificationBadgeVariant(doc.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          AppOutlinedButton(
                            label: 'Preview (Signed URL)',
                            icon: Icons.link_outlined,
                            onPressed:
                                _isBusy ? null : () => _previewSignedUrl(doc),
                          ),
                          if (doc.canOwnerDelete)
                            TextButton.icon(
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Remove'),
                              onPressed:
                                  _isBusy ? null : () => _deleteDocument(doc),
                            )
                          else
                            const AppBadge(
                              label: 'Locked (Approved)',
                              variant: AppBadgeVariant.success,
                            ),
                        ],
                      ),
                      if (doc != widget.documents.last) const Divider(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
