import 'package:flutter/material.dart';

import '../models/safety_models.dart';
import '../services/engagement_service.dart';
import '../services/local_alert_bridge.dart';
import '../services/safety_service.dart';
import '../services/supabase_error_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';

/// User notification preferences and Aura visibility settings.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({
    super.key,
    this.safetyService = const SafetyService(),
    this.engagementService = const EngagementService(),
  });

  final SafetyService safetyService;
  final EngagementService engagementService;

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _loading = true;
  bool _saving = false;
  NotificationPreferences _prefs = const NotificationPreferences();
  bool _showAuraNumber = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.safetyService.getNotificationPreferences(),
        widget.engagementService.getMyAuraSummary(),
      ]);
      if (!mounted) return;
      setState(() {
        _prefs = results[0] as NotificationPreferences;
        _showAuraNumber = (results[1] as dynamic).showAuraNumber as bool? ?? true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    }
  }

  Future<void> _savePrefs(NotificationPreferences next) async {
    setState(() {
      _prefs = next;
      _saving = true;
    });
    try {
      final saved = await widget.safetyService.updateNotificationPreferences(next);
      if (!mounted) return;
      setState(() => _prefs = saved);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, SupabaseErrorMapper.friendlyMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Notifications & Preferences'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 640,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bunkkerrs Pop-ups & Custom Chime',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Uses high-priority heads-up banners with Bunkkerrs’ custom double-pop sound.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          InkButton(
                            label: 'Test Pop-up & Sound',
                            trailingIcon: Icons.notifications_active_rounded,
                            onPressed: () async {
                              final granted = await LocalAlertBridge
                                  .initAndRequestPermission();
                              if (!granted) {
                                if (!context.mounted) return;
                                showAppSnackBar(
                                  context,
                                  'Allow Notifications first, or tap System Settings below.',
                                  isError: true,
                                );
                                return;
                              }
                              final posted =
                                  await LocalAlertBridge.showSystemNotification(
                                    notificationId:
                                        'test_${DateTime.now().millisecondsSinceEpoch}',
                                    title: 'Ananya Verma • Campus Vibe',
                                    body:
                                        'Hey! Heads-up pop-up & Bunkkerrs pop chime active 🔔',
                                    subtitle: 'New message',
                                    senderName: 'Ananya Verma',
                                    avatarText: '✨',
                                  );
                              if (!context.mounted) return;
                              showAppSnackBar(
                                context,
                                posted
                                    ? 'Pop-up sent — swipe down or listen for the Bunkkerrs pop chime!'
                                    : 'Notification blocked by system — tap Android Channel Settings below.',
                                isError: !posted,
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  LocalAlertBridge.openNotificationSettings(),
                              icon: const Icon(Icons.tune_rounded, size: 18),
                              label: const Text(
                                'Android Pop-up & Sound Settings',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('Show Aura number on profile'),
                            subtitle: const Text('Campus title remains visible either way'),
                            value: _showAuraNumber,
                            onChanged: _saving
                                ? null
                                : (v) async {
                                    setState(() => _showAuraNumber = v);
                                    await widget.engagementService.setAuraVisibility(v);
                                  },
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text('Follow requests & accepted follows'),
                            value: _prefs.followRequests,
                            onChanged: (v) => _savePrefs(
                              _prefs.copyWith(followRequests: v, followAccepted: v),
                            ),
                          ),
                          SwitchListTile(
                            title: const Text('Buddy requests'),
                            value: _prefs.buddyRequests,
                            onChanged: (v) => _savePrefs(_prefs.copyWith(buddyRequests: v)),
                          ),
                          SwitchListTile(
                            title: const Text('Messages & story replies'),
                            value: _prefs.messages,
                            onChanged: (v) => _savePrefs(
                              _prefs.copyWith(messages: v, storyReplies: v),
                            ),
                          ),
                          SwitchListTile(
                            title: const Text('Plan requests, approvals & reminders'),
                            value: _prefs.planJoinRequests,
                            onChanged: (v) => _savePrefs(
                              _prefs.copyWith(
                                planJoinRequests: v,
                                planApprovals: v,
                                planReminders: v,
                              ),
                            ),
                          ),
                          SwitchListTile(
                            title: const Text('Event reminders'),
                            value: _prefs.eventReminders,
                            onChanged: (v) => _savePrefs(_prefs.copyWith(eventReminders: v)),
                          ),
                          SwitchListTile(
                            title: const Text('Safe Walk & trusted alerts'),
                            value: _prefs.safeWalkAlerts,
                            onChanged: (v) => _savePrefs(_prefs.copyWith(safeWalkAlerts: v)),
                          ),
                          SwitchListTile(
                            title: const Text('Daily Drop prompt (optional)'),
                            subtitle: const Text('Zero guilt messages — strictly opt-in'),
                            value: _prefs.dailyDrop,
                            onChanged: (v) => _savePrefs(_prefs.copyWith(dailyDrop: v)),
                          ),
                          SwitchListTile(
                            title: const Text('Sunday Weekly Recap'),
                            value: _prefs.weeklyRecap,
                            onChanged: (v) => _savePrefs(_prefs.copyWith(weeklyRecap: v)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
