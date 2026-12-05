import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_strings.dart';

/// Translates Postgres, Auth, Storage, and network errors into safe user copy.
class SupabaseErrorMapper {
  const SupabaseErrorMapper._();

  static String friendlyMessage(
    Object error, {
    String fallback = AppStrings.genericRetryError,
  }) {
    if (error is SocketException || error is TimeoutException) {
      return AppStrings.networkError;
    }

    final raw = switch (error) {
      PostgrestException e => '${e.message} ${e.details ?? ''} ${e.hint ?? ''}',
      StorageException e => e.message,
      AuthException e => e.message,
      _ => error.toString(),
    };
    final lower = raw.toLowerCase();

    if (lower.contains('not_verified')) return AppStrings.notVerifiedError;
    if (lower.contains('college_not_supported')) {
      return AppStrings.collegeNotSupportedError;
    }
    if (lower.contains('enrollment_taken')) {
      return AppStrings.enrollmentTakenError;
    }
    if (lower.contains('already_verified')) {
      return AppStrings.alreadyVerifiedError;
    }
    if (lower.contains('already_pending')) {
      return AppStrings.notVerifiedError;
    }
    if (lower.contains('invalid_enrollment')) {
      return AppStrings.enrollmentInvalidError;
    }
    if (lower.contains('invalid_id_card_path')) {
      return AppStrings.pickIdPhotoError;
    }
    if (lower.contains('rate_limited')) return AppStrings.rateLimitedError;
    if (lower.contains('handle_taken')) return AppStrings.handleTakenError;
    if (lower.contains('handle_invalid')) return AppStrings.handleInvalidError;
    if (lower.contains('handle_cooldown')) {
      return AppStrings.handleCooldownError;
    }
    if (lower.contains('request_cooldown')) {
      return AppStrings.requestCooldownError;
    }
    if (lower.contains('blocked')) return AppStrings.blockedActionError;
    if (lower.contains('phone_number')) {
      return AppStrings.phoneNumberBlockedError;
    }
    if (lower.contains('disrespectful')) return AppStrings.bannedWordError;
    if (lower.contains('already_requested') ||
        lower.contains('duplicate key')) {
      return AppStrings.duplicateRequestError;
    }
    if (lower.contains('not_a_mentor')) return AppStrings.notAMentorError;
    if (lower.contains('story_daily_limit')) {
      return 'You reached today’s limit of 5 stories.';
    }
    if (lower.contains('duplicate_story')) {
      return 'You just posted that story — try sharing something fresh.';
    }
    if (lower.contains('invalid_story_text')) {
      return 'Story text must be between 1 and 200 characters.';
    }
    if (lower.contains('girls_only_ineligible') || lower.contains('girls-only')) {
      return 'This space is limited to female students.';
    }
    if (lower.contains('story_unavailable')) {
      return 'This story expired or is no longer available.';
    }
    if (lower.contains('cannot_reply_own_story')) {
      return 'You cannot reply to your own story.';
    }
    if (lower.contains('invalid_vibe')) {
      return 'Please pick one of the supported campus vibes.';
    }
    if (lower.contains('private_venue_not_allowed')) {
      return 'Use public campus or city venues only — no private residential locations.';
    }
    if (lower.contains('plan_date_past') || lower.contains('event_date_past')) {
      return 'Date and time cannot be in the past.';
    }
    if (lower.contains('duplicate_plan')) {
      return 'You already have an active plan with that title on this date.';
    }
    if (lower.contains('plan_full')) {
      return 'This plan is already full.';
    }
    if (lower.contains('plan_closed') || lower.contains('plan_chat_closed')) {
      return 'This plan has been closed, cancelled, or completed.';
    }
    if (lower.contains('removed_by_host')) {
      return 'You were removed from this plan by the host.';
    }
    if (lower.contains('crew_full')) {
      return 'Crews are limited to 6 members.';
    }
    if (lower.contains('checkin_unavailable')) {
      return 'This check-in is private or expired.';
    }
    if (lower.contains('kudos_daily_limit')) {
      return 'Daily kudos limit reached (up to 5 per day).';
    }
    if (lower.contains('kudos_duplicate_cooldown')) {
      return 'You already sent that kudos type to this student today.';
    }
    if (lower.contains('cannot_self_kudos')) {
      return 'You cannot send kudos to yourself.';
    }
    if (lower.contains('safe_walk_already_active')) {
      return 'You already have an active Safe Walk session.';
    }
    if (lower.contains('buddy_relationship_required')) {
      return 'Select a verified buddy, connection, or crew mate for Safe Walk.';
    }
    if (lower.contains('no_trusted_contacts_configured')) {
      return 'Add at least one trusted contact before sending an SOS alert.';
    }
    if (lower.contains('recovery_already_used_this_month')) {
      return 'You already used this month’s free streak recovery.';
    }
    if (lower.contains('max_trusted_contacts_reached')) {
      return 'You can add up to 5 trusted SOS contacts.';
    }
    if (lower.contains('invalid_destination')) {
      return 'Enter a valid destination between 2 and 140 characters.';
    }
    if (lower.contains('invalid_eta')) {
      return 'Arrival window must be between 5 and 180 minutes.';
    }
    if (lower.contains('not_admin')) {
      return 'Administrator permissions are required for this action.';
    }
    if (lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection') ||
        lower.contains('timed out') ||
        lower.contains('network')) {
      return AppStrings.networkError;
    }

    return fallback;
  }
}
