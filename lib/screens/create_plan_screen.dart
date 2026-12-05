import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/meetup_plan.dart';
import '../services/meetup_plan_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Create real-world meetup plan screen with server-enforced public-venue,
/// future-date, 2-8 participant limit, and audience eligibility validations.
class CreatePlanScreen extends StatefulWidget {
  const CreatePlanScreen({
    super.key,
    required this.currentUser,
    this.planService,
  });

  final AppUser currentUser;
  final MeetupPlanService? planService;

  @override
  State<CreatePlanScreen> createState() => _CreatePlanScreenState();
}

class _CreatePlanScreenState extends State<CreatePlanScreen> {
  late final MeetupPlanService _planService;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _venueController = TextEditingController();
  final _areaController = TextEditingController();
  final _costController = TextEditingController(text: '₹200 approx');
  final _branchController = TextEditingController();

  MeetupCategory _category = MeetupCategory.cafeFood;
  PlanAudience _audience = PlanAudience.college;
  DateTime _selectedDate = DateTime.now().add(const Duration(hours: 2));
  TimeOfDay _selectedTime = TimeOfDay.now().replacing(
    hour: (TimeOfDay.now().hour + 2) % 24,
    minute: 0,
  );
  int _maxParticipants = 4;
  bool _isFree = true;
  bool _requireApproval = true;
  String? _yearFilter;
  bool _submitting = false;

  bool get _isEligibleFemale =>
      widget.currentUser.isApproved &&
      widget.currentUser.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _planService = widget.planService ?? const MeetupPlanService();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _venueController.dispose();
    _areaController.dispose();
    _costController.dispose();
    _branchController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  Future<void> _submit() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;

    final startsAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    if (startsAt.isBefore(DateTime.now().subtract(const Duration(minutes: 5)))) {
      showAppSnackBar(
        context,
        'Plan date and time cannot be in the past.',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final id = await _planService.createPlan(
        title: _titleController.text.trim(),
        category: _category,
        description: _descController.text.trim(),
        venueName: _venueController.text.trim(),
        area: _areaController.text.trim(),
        planDate: _selectedDate,
        planTime: _formatTime(_selectedTime),
        startsAt: startsAt,
        maxParticipants: _maxParticipants,
        costEstimate: _isFree ? 'Free' : _costController.text.trim(),
        isFree: _isFree,
        audience: _audience,
        branchFilter: _branchController.text.trim().isEmpty
            ? null
            : _branchController.text.trim(),
        yearFilter: _yearFilter,
        requireApproval: _audience == PlanAudience.college ? _requireApproval : true,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Plan published!');
      Navigator.of(context).pop(id);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          error,
          fallback: 'Could not create plan right now.',
        ),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final audiences = [
      PlanAudience.college,
      PlanAudience.followers,
      PlanAudience.buddies,
      if (_isEligibleFemale) PlanAudience.girlsOnly,
    ];

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Create meetup plan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: ResponsiveCenter(
            maxWidth: 640,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _titleController,
                          maxLength: 80,
                          decoration: const InputDecoration(
                            labelText: 'Plan title',
                            hintText: 'Evening coffee & DSA catchup',
                          ),
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'Enter at least 3 characters'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text('Category', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in MeetupCategory.values)
                              PillChip(
                                label: c.label,
                                emoji: c.emoji,
                                tone: c.tone,
                                isSelected: _category == c,
                                onTap: () => setState(() => _category = c),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descController,
                          maxLength: 200,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description (max 200 chars)',
                            hintText:
                                'What’s the vibe, agenda, and group expectations?',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Description is required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _venueController,
                          maxLength: 100,
                          decoration: const InputDecoration(
                            labelText: 'Public venue name',
                            hintText:
                                'Third Wave Coffee / Main Campus Library',
                            helperText:
                                'Public venues only — no private residential locations',
                          ),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Enter a public venue'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _areaController,
                          maxLength: 80,
                          decoration: const InputDecoration(
                            labelText: 'Area / Campus zone',
                            hintText: 'North Campus / Koramangala',
                          ),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Area is required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickDate,
                                icon: const Icon(Icons.calendar_today_rounded),
                                label: Text(
                                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickTime,
                                icon: const Icon(Icons.access_time_rounded),
                                label: Text(_formatTime(_selectedTime)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Max participants: $_maxParticipants (2–8)',
                          style: textTheme.labelLarge,
                        ),
                        Slider(
                          value: _maxParticipants.toDouble(),
                          min: 2,
                          max: 8,
                          divisions: 6,
                          label: '$_maxParticipants',
                          activeColor: context.accentColor,
                          onChanged: (v) =>
                              setState(() => _maxParticipants = v.round()),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Free meetup'),
                          value: _isFree,
                          onChanged: (v) => setState(() => _isFree = v),
                        ),
                        if (!_isFree)
                          TextFormField(
                            controller: _costController,
                            maxLength: 40,
                            decoration: const InputDecoration(
                              labelText: 'Cost estimate',
                            ),
                          ),
                        const SizedBox(height: 10),
                        Text('Audience', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final a in audiences)
                              PillChip(
                                label: a.label,
                                icon: a.icon,
                                isSelected: _audience == a,
                                onTap: () => setState(() => _audience = a),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_audience == PlanAudience.college)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Require host approval to join'),
                            subtitle: const Text(
                              'Recommended ON. Disable only for instant join.',
                            ),
                            value: _requireApproval,
                            onChanged: (v) =>
                                setState(() => _requireApproval = v),
                          ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _branchController,
                          maxLength: 80,
                          decoration: const InputDecoration(
                            labelText: 'Optional branch restriction',
                            hintText: 'Leave empty for all branches',
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String?>(
                          initialValue: _yearFilter,
                          decoration: const InputDecoration(
                            labelText: 'Optional year restriction',
                          ),
                          items: const [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Any year'),
                            ),
                            DropdownMenuItem<String?>(
                              value: '1st',
                              child: Text('1st Year'),
                            ),
                            DropdownMenuItem<String?>(
                              value: '2nd',
                              child: Text('2nd Year'),
                            ),
                            DropdownMenuItem<String?>(
                              value: '3rd',
                              child: Text('3rd Year'),
                            ),
                            DropdownMenuItem<String?>(
                              value: '4th',
                              child: Text('4th Year'),
                            ),
                            DropdownMenuItem<String?>(
                              value: 'Alumni',
                              child: Text('Alumni'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _yearFilter = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  InkButton(
                    label: 'Publish plan',
                    leadingIcon: Icons.rocket_launch_rounded,
                    isLoading: _submitting,
                    onPressed: _submitting ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
