import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_user.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/design/design_system.dart';
import '../widgets/responsive_center.dart';

/// Invite campus peers via Bunkkerrs' official website redirect & share links.
class InviteFriendsScreen extends StatelessWidget {
  const InviteFriendsScreen({super.key, required this.currentUser});

  final AppUser currentUser;

  static const String baseWebsiteUrl = 'https://website-five-beige-12.vercel.app';

  Uri get _inviteUri {
    final handle = currentUser.handle?.trim();
    return Uri.parse('$baseWebsiteUrl/invite').replace(
      queryParameters: {
        if (handle != null && handle.isNotEmpty) 'ref': handle,
        if (currentUser.college.trim().isNotEmpty)
          'college': currentUser.college.trim(),
      },
    );
  }

  String get _inviteUrlString => _inviteUri.toString();

  String get _inviteShareText {
    final collegePart = currentUser.college.trim().isNotEmpty
        ? ' at ${currentUser.college.trim()}'
        : '';
    return 'Hey! Join me on Bunkkerrs$collegePart — match vibes with students, host meetup plans, and stay synced on campus. Join via our website: $_inviteUrlString';
  }

  Future<void> _openWebsite(BuildContext context) async {
    HapticFeedback.lightImpact();
    try {
      final opened = await launchUrl(
        _inviteUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        await Clipboard.setData(ClipboardData(text: _inviteUrlString));
        if (!context.mounted) return;
        showAppSnackBar(
          context,
          'Could not open browser automatically — invite link copied!',
        );
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _inviteUrlString));
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Invite link copied to clipboard: $_inviteUrlString',
      );
    }
  }

  Future<void> _shareOnWhatsApp(BuildContext context) async {
    HapticFeedback.selectionClick();
    final waUri = Uri.https('wa.me', '/', {'text': _inviteShareText});
    try {
      final opened = await launchUrl(
        waUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        await _copyInvite(context);
      }
    } catch (_) {
      if (context.mounted) await _copyInvite(context);
    }
  }

  Future<void> _copyInvite(BuildContext context) async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _inviteShareText));
    if (!context.mounted) return;
    showAppSnackBar(context, 'Invite link & message copied — paste it in your group chat!');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final handle = currentUser.handle?.trim();

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: const Text('Invite Friends'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: ResponsiveCenter(
            maxWidth: 640,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BentoTile(
                  tone: CandyTone.lavender,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Blob3D(
                            emoji: '🪄',
                            tone: CandyTone.lavender,
                            size: 52,
                            borderRadius: 16,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Bring your campus squad to Bunkkerrs',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Your invite link sends friends directly to the official Bunkkerrs website where they can preview the app and join ${currentUser.college.isNotEmpty ? currentUser.college : 'your campus'}.',
                        style: textTheme.bodySmall,
                      ),
                      if (handle != null && handle.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceColor.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Your Bunkkerrs ID: @$handle',
                            style: textTheme.labelMedium?.copyWith(
                              color: context.accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Website Invite Link', style: textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.mutedSurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SelectableText(
                          _inviteUrlString,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkButton(
                        label: 'Open Bunkkerrs Website',
                        trailingIcon: Icons.open_in_new_rounded,
                        onPressed: () => _openWebsite(context),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _shareOnWhatsApp(context),
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: const Text('WhatsApp'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _copyInvite(context),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('Copy link'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Why invite real friends?', style: textTheme.titleSmall),
                      const SizedBox(height: 6),
                      Text(
                        '• Unlocks real Vibe Match recommendations & mutuals\n'
                        '• Lets you build 3–6 member Crews & plan campus hangouts\n'
                        '• Adds trusted contacts for Safe Walk & SOS alerts',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
