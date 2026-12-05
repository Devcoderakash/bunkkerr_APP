import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/community_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';
import '../widgets/verified_action_guard.dart';

/// Organizer event submission form routed to Admin moderation approval before listing.
class SubmitEventScreen extends StatefulWidget {
  const SubmitEventScreen({
    super.key,
    required this.currentUser,
    this.communityService,
  });

  final AppUser currentUser;
  final CommunityService? communityService;

  @override
  State<SubmitEventScreen> createState() => _SubmitEventScreenState();
}

class _SubmitEventScreenState extends State<SubmitEventScreen> {
  late final CommunityService _communityService;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _venueController = TextEditingController();
  final _organizerController = TextEditingController();
  final _regUrlController = TextEditingController();
  final _posterUrlController = TextEditingController();
  final _priceController = TextEditingController(text: '99');

  static const _categories = [
    ('college', 'College event'),
    ('city', 'City event'),
    ('hackathon', 'Hackathon'),
    ('workshop', 'Workshop'),
    ('competition', 'Competition'),
    ('festival', 'Festival'),
  ];

  String _category = 'college';
  DateTime _date = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _time = const TimeOfDay(hour: 16, minute: 0);
  bool _isFree = true;
  bool _isGirlsOnly = false;
  bool _submitting = false;

  bool get _canGirlsOnly =>
      widget.currentUser.isApproved &&
      widget.currentUser.gender?.toLowerCase() == 'female';

  @override
  void initState() {
    super.initState();
    _communityService = widget.communityService ?? const CommunityService();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _venueController.dispose();
    _organizerController.dispose();
    _regUrlController.dispose();
    _posterUrlController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!ensureVerifiedAction(context, widget.currentUser)) return;
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;

    final dateTime = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    setState(() => _submitting = true);
    try {
      await _communityService.submitEvent(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        category: _category,
        venue: _venueController.text.trim(),
        dateTime: dateTime,
        organizer: _organizerController.text.trim(),
        registrationUrl: _regUrlController.text.trim().isEmpty
            ? null
            : _regUrlController.text.trim(),
        posterUrl: _posterUrlController.text.trim().isEmpty
            ? null
            : _posterUrlController.text.trim(),
        isFree: _isFree,
        price: _isFree ? 0 : (int.tryParse(_priceController.text.trim()) ?? 0),
        isGirlsOnly: _isGirlsOnly && _canGirlsOnly,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Event submitted for Admin review! It will go live once approved.',
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        SupabaseErrorMapper.friendlyMessage(
          e,
          fallback: 'Could not submit event.',
        ),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Submit an event'),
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
                        Text(
                          'Submitted events go through Admin moderation before appearing on the campus & city feed.',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Event title',
                          ),
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'Minimum 3 characters'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: [
                            for (final c in _categories)
                              DropdownMenuItem(value: c.$1, child: Text(c.$2)),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _category = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                          ),
                          validator: (v) => (v == null || v.trim().length < 10)
                              ? 'Minimum 10 characters'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _venueController,
                          decoration: const InputDecoration(labelText: 'Venue'),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Venue is required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _organizerController,
                          decoration: const InputDecoration(
                            labelText: 'Organizer / Club details',
                          ),
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'Organizer is required'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final now = DateTime.now();
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _date,
                                    firstDate: DateTime(
                                      now.year,
                                      now.month,
                                      now.day,
                                    ),
                                    lastDate: now.add(
                                      const Duration(days: 180),
                                    ),
                                  );
                                  if (picked != null && mounted) {
                                    setState(() => _date = picked);
                                  }
                                },
                                icon: const Icon(Icons.calendar_today_rounded),
                                label: Text(
                                  '${_date.day}/${_date.month}/${_date.year}',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: _time,
                                  );
                                  if (picked != null && mounted) {
                                    setState(() => _time = picked);
                                  }
                                },
                                icon: const Icon(Icons.access_time_rounded),
                                label: Text(_time.format(context)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _regUrlController,
                          decoration: const InputDecoration(
                            labelText: 'Registration URL (optional)',
                            hintText: 'https://...',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _posterUrlController,
                          decoration: const InputDecoration(
                            labelText: 'Poster / Image URL (optional)',
                            hintText: 'https://...',
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Free entry'),
                          value: _isFree,
                          onChanged: (v) => setState(() => _isFree = v),
                        ),
                        if (!_isFree)
                          TextFormField(
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Entry fee (₹)',
                            ),
                          ),
                        if (_canGirlsOnly)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Girls-only event'),
                            value: _isGirlsOnly,
                            onChanged: (v) => setState(() => _isGirlsOnly = v),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  InkButton(
                    label: 'Submit for admin approval',
                    leadingIcon: Icons.verified_outlined,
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
