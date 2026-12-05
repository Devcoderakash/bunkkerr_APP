import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_strings.dart';
import '../theme/app_theme.dart';
import 'design/design_system.dart';

/// Shared Candy Bento + Glass report confirmation sheet with optional reason.
/// Returns a trimmed reason string if confirmed, or `null` if cancelled.
Future<String?> showReportReasonSheet(
  BuildContext context, {
  required String targetLabel,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReportReasonSheet(targetLabel: targetLabel),
  );
}

class _ReportReasonSheet extends StatefulWidget {
  const _ReportReasonSheet({required this.targetLabel});

  final String targetLabel;

  @override
  State<_ReportReasonSheet> createState() => _ReportReasonSheetState();
}

class _ReportReasonSheetState extends State<_ReportReasonSheet> {
  static const _quickReasons = [
    'Spam or fake account',
    'Unkind or disrespectful',
    'Sharing phone or off-app links',
    'Safety concern',
  ];

  final _noteController = TextEditingController();
  String? _selectedReason;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    HapticFeedback.lightImpact();
    final custom = _noteController.text.trim();
    final reason = [
      ?_selectedReason,
      if (custom.isNotEmpty) custom,
    ].join(' — ');
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset + 12),
        child: GlassCard(
          enableBlur: true,
          tintColor: context.surfaceColor,
          tintOpacity: 0.95,
          borderRadius: BorderRadius.circular(AppTheme.radiusBento),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Blob3D(
                    emoji: '🚩',
                    tone: CandyTone.pink,
                    size: 42,
                    borderRadius: 14,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppStrings.reportMenuItem} ${widget.targetLabel}?',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tell us what happened (optional). Our team reviews every report.',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final reason in _quickReasons)
                    PillChip(
                      label: reason,
                      tone: CandyTone.pink,
                      isSelected: _selectedReason == reason,
                      onTap: () {
                        setState(() {
                          _selectedReason = _selectedReason == reason
                              ? null
                              : reason;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _noteController,
                maxLength: 200,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Add a quick note (optional)',
                  filled: true,
                  fillColor: context.mutedSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          side: BorderSide(color: context.borderColor),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(AppStrings.cancel),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: InkButton(
                      label: 'Submit report',
                      trailingIcon: Icons.flag_rounded,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
