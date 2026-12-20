import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';

/// Phase 3I 3-step Add Child wizard matching Reference Image 32.
///
/// Honest schema boundary: no standalone `children` table exists in the frozen
/// V1.6.3 database schema. Entered data is preserved cleanly across steps with
/// validation, while `Save Child` remains **disabled / fail-closed** so no
/// unapproved table write or fake success occurs.
class ParentAddChildScreen extends StatefulWidget {
  /// Creates a [ParentAddChildScreen].
  const ParentAddChildScreen({super.key});

  @override
  State<ParentAddChildScreen> createState() => _ParentAddChildScreenState();
}

class _ParentAddChildScreenState extends State<ParentAddChildScreen> {
  static const List<String> _steps = [
    'Child Details',
    'Academic Info',
    'Learning Needs',
  ];

  final _nameController = TextEditingController();
  final _schoolController = TextEditingController();
  final _notesController = TextEditingController();

  int _step = 0;
  String _classLevel = 'Class 7';
  String _board = 'CBSE';
  String _medium = 'English';
  String _tuitionType = 'Home Tuition';
  String? _error;
  final Set<String> _subjects = {'Mathematics'};

  @override
  void dispose() {
    _nameController.dispose();
    _schoolController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == 0 && _nameController.text.trim().isEmpty) {
      setState(() => _error = 'Enter the student full name to continue.');
      return;
    }
    if (_step < _steps.length - 1) {
      setState(() {
        _error = null;
        _step += 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return UserShellScaffold(
      title: 'Add Child',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentProfile,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Add Child',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            'Prepare student profile details across 3 guided steps.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Standalone Child Storage Pending Schema Approval',
            message:
                'No `children` table exists in V1.6.3. Saving standalone child profiles is disabled; use Post Tuition Requirement to persist student grade and subject details safely.',
          ),
          const SizedBox(height: AppSpacing.md),
          // 3-step indicator matching Ref 32.
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                Expanded(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: i <= _step
                            ? AppColors.primary
                            : const Color(0xFFE2E8F0),
                        child: Text(
                          '${i + 1}',
                          style: AppTypography.labelSmall.copyWith(
                            color: i <= _step ? Colors.white : AppColors.navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _steps[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: i == _step
                              ? AppColors.primary
                              : const Color(0xFF64748B),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_error != null) ...[
            AppStatusBanner(
              variant: AppBadgeVariant.error,
              message: _error!,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppCard(
            title: _steps[_step],
            child: switch (_step) {
              0 => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        hintText: 'Enter student full name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Date of birth, gender, and child photos are intentionally omitted until required and authorized under an approved child-privacy policy.',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              1 => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _classLevel,
                      decoration: const InputDecoration(
                        labelText: 'Current Class *',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        'Class 1–5',
                        'Class 6',
                        'Class 7',
                        'Class 8',
                        'Class 9',
                        'Class 10',
                        'Class 11',
                        'Class 12',
                      ]
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _classLevel = v);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: _board,
                      decoration: const InputDecoration(
                        labelText: 'Board (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      items: const ['CBSE', 'ICSE', 'State Board', 'IB']
                          .map(
                            (b) => DropdownMenuItem(value: b, child: Text(b)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _board = v);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _schoolController,
                      decoration: const InputDecoration(
                        labelText: 'School Name (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: _medium,
                      decoration: const InputDecoration(
                        labelText: 'Medium *',
                        border: OutlineInputBorder(),
                      ),
                      items: const ['English', 'Hindi', 'Bilingual']
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _medium = v);
                      },
                    ),
                  ],
                ),
              _ => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Subjects Required',
                      style: AppTypography.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final sub in const [
                          'Mathematics',
                          'Science',
                          'English',
                          'Social Science',
                          'Hindi',
                          'Computer',
                        ])
                          FilterChip(
                            label: Text(sub),
                            selected: _subjects.contains(sub),
                            selectedColor: AppColors.surface,
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _subjects.add(sub);
                              } else {
                                _subjects.remove(sub);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        for (final mode in const [
                          'Home Tuition',
                          'Online Tuition',
                        ])
                          ChoiceChip(
                            label: Text(mode),
                            selected: _tuitionType == mode,
                            selectedColor: AppColors.surface,
                            onSelected: (_) =>
                                setState(() => _tuitionType = mode),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _notesController,
                      maxLength: 200,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Additional Notes (Optional)',
                        hintText: 'Focus areas or learning goals',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _error = null;
                      _step -= 1;
                    }),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                flex: 2,
                child: _step < _steps.length - 1
                    ? FilledButton(
                        onPressed: _next,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Next'),
                      )
                    : FilledButton.icon(
                        // Strictly fail-closed pending `children` schema approval.
                        onPressed: null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.lock_outline_rounded, size: 18),
                        label: const Text('Save Child (Schema Pending)'),
                      ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => context.push(UserRoutePaths.parentRequirementNew),
            child: const Text('Post Tuition Requirement Instead'),
          ),
        ],
      ),
    );
  }
}
