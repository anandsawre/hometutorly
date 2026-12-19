import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Manages academic qualifications stored in `public.teacher_qualifications`.
class TeacherQualificationsScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherQualificationsScreen].
  const TeacherQualificationsScreen({super.key});

  @override
  ConsumerState<TeacherQualificationsScreen> createState() =>
      _TeacherQualificationsScreenState();
}

class _TeacherQualificationsScreenState
    extends ConsumerState<TeacherQualificationsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _degreeController = TextEditingController();
  final _institutionController = TextEditingController();
  final _yearController = TextEditingController();

  String? _selectedCertificatePath;
  bool _isBusy = false;
  String? _errorMessage;
  String? _statusMessage;

  @override
  void dispose() {
    _degreeController.dispose();
    _institutionController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final yearText = _yearController.text.trim();
    final year = yearText.isEmpty ? null : int.tryParse(yearText);

    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).addQualification(
            TeacherQualificationInput(
              degree: _degreeController.text.trim(),
              institution: _institutionController.text.trim(),
              graduationYear: year,
              certificatePath: _selectedCertificatePath,
            ),
          );
      _degreeController.clear();
      _institutionController.clear();
      _yearController.clear();
      if (mounted) {
        setState(() {
          _selectedCertificatePath = null;
          _statusMessage = 'Qualification saved.';
        });
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _delete(String id) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      await ref.read(teacherActionsControllerProvider).deleteQualification(id);
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullAsync = ref.watch(teacherFullProfileProvider);
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Education & Qualifications',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Profile',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(UserRoutePaths.teacherProfile),
              ),
              SecondaryButton(
                label: 'Upload Certificate PDF/Image',
                icon: Icons.upload_file_outlined,
                onPressed: () => context.push(UserRoutePaths.teacherDocuments),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          fullAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Qualifications',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not retrieve your saved qualifications.',
              onRetry: () => ref.invalidate(teacherFullProfileProvider),
            ),
            data: (full) {
              final uploadedCerts = full.documents
                  .where(
                    (d) =>
                        d.storageBucket ==
                        TeacherDocumentBucket.qualificationCertificates,
                  )
                  .toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    title: 'Add Academic Qualification',
                    subtitle: 'Visible on your public approved tutor profile',
                    child: Form(
                      key: _formKey,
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
                          AppTextField(
                            controller: _degreeController,
                            label: 'Degree / Credential',
                            hintText: 'e.g. M.Sc. Mathematics, B.Ed',
                            enabled: !_isBusy,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Degree is required'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _institutionController,
                            label: 'University / Institution',
                            hintText: 'e.g. University of Rajasthan',
                            enabled: !_isBusy,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Institution is required'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _yearController,
                            label: 'Graduation Year (optional)',
                            hintText: 'e.g. 2020',
                            keyboardType: TextInputType.number,
                            enabled: !_isBusy,
                            validator: (v) {
                              final trimmed = v?.trim() ?? '';
                              if (trimmed.isEmpty) return null;
                              final y = int.tryParse(trimmed);
                              if (y == null || y < 1950 || y > 2100) {
                                return 'Enter a valid year (1950–2100)';
                              }
                              return null;
                            },
                          ),
                          if (uploadedCerts.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            AppDropdown<String?>(
                              label: 'Link Uploaded Certificate (optional)',
                              value: uploadedCerts.any(
                                (c) =>
                                    c.storagePath == _selectedCertificatePath,
                              )
                                  ? _selectedCertificatePath
                                  : null,
                              items: [
                                const DropdownMenuItem<String?>(
                                  child: Text('None linked'),
                                ),
                                for (final cert in uploadedCerts)
                                  DropdownMenuItem<String?>(
                                    value: cert.storagePath,
                                    child: Text(cert.displayFileName),
                                  ),
                              ],
                              onChanged: _isBusy
                                  ? null
                                  : (value) => setState(
                                        () => _selectedCertificatePath = value,
                                      ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          PrimaryButton(
                            label: 'Add Qualification',
                            icon: Icons.add,
                            isLoading: _isBusy,
                            onPressed: _add,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    title:
                        'Saved Qualifications (${full.qualifications.length})',
                    child: full.qualifications.isEmpty
                        ? const AppEmptyState(
                            icon: Icons.school_outlined,
                            title: 'No Qualifications Added',
                            message:
                                'Add your academic degrees or certifications above.',
                          )
                        : Column(
                            children: [
                              for (final qual in full.qualifications) ...[
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    qual.degree,
                                    style: AppTypography.titleSmall,
                                  ),
                                  subtitle: Text(
                                    [
                                      qual.institution,
                                      if (qual.graduationYear != null)
                                        'Class of ${qual.graduationYear}',
                                      if (qual.certificatePath != null)
                                        'Certificate linked',
                                    ].join(' · '),
                                    style: AppTypography.bodySmall.copyWith(
                                      color: themeExt.textSecondary,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed:
                                        _isBusy ? null : () => _delete(qual.id),
                                  ),
                                ),
                                if (qual != full.qualifications.last)
                                  const Divider(),
                              ],
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
