import '../models/app_user.dart';
import '../models/event.dart';
import '../models/event_category.dart';
import '../models/plan_type.dart';
import '../models/student.dart';

/// Shared Postgres <-> Dart model conversion helpers for Supabase services.
class SupabaseMappers {
  const SupabaseMappers._();

  static String todayIsoDate() => isoDateOffset(0);

  /// Local calendar date shifted by [days] formatted as `YYYY-MM-DD`.
  static String isoDateOffset(int days) {
    final now = DateTime.now().add(Duration(days: days));
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static PlanType parsePlanType(String? raw) {
    return PlanType.values.firstWhere(
      (p) => p.name == raw,
      orElse: () => PlanType.bunk,
    );
  }

  static EventCategory parseEventCategory(String? raw) {
    return EventCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => EventCategory.other,
    );
  }

  static List<String> parseStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  static bool isProfileApproved(Map<String, dynamic> row) {
    final status = row['verification_status']?.toString();
    if (status != null && status.isNotEmpty) {
      return status == 'approved' && row['is_verified'] == true;
    }
    return row['is_verified'] == true;
  }

  static AppUser appUserFromProfile(Map<String, dynamic> row) {
    final approved = isProfileApproved(row);
    final rawStatus = row['verification_status']?.toString();
    return AppUser(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString() ?? 'Student',
      email: row['email']?.toString() ?? '',
      college: row['college']?.toString() ?? 'Campus',
      year: row['year']?.toString() ?? '1st',
      gender: row['gender']?.toString(),
      isVerified: approved,
      verificationStatus: rawStatus ?? (approved ? 'approved' : 'unverified'),
      verifiedAt: DateTime.tryParse(
        row['verified_at']?.toString() ?? '',
      )?.toLocal(),
      rejectionReason: row['rejection_reason']?.toString(),
      handle: row['handle']?.toString(),
      handleChangedAt: DateTime.tryParse(
        row['handle_changed_at']?.toString() ?? '',
      )?.toLocal(),
      requireFollowApproval: row['require_follow_approval'] == true,
      collegeNormalized: row['college_normalized']?.toString(),
      branch: row['branch']?.toString(),
      bio: row['bio']?.toString() ?? '',
      emojiAvatar: row['emoji_avatar']?.toString() ?? '🪩',
      avatarUrl: row['avatar_url']?.toString(),
      interests: parseStringList(row['interests']),
    );
  }

  static Student studentFromProfile(
    Map<String, dynamic> row, {
    PlanType planType = PlanType.chill,
    String? planNote,
  }) {
    return Student(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString() ?? 'Student',
      college: row['college']?.toString() ?? 'Campus',
      year: row['year']?.toString() ?? '1st',
      gender: row['gender']?.toString() ?? 'Other',
      bio: row['bio']?.toString() ?? '',
      emojiAvatar: row['emoji_avatar']?.toString() ?? '🪩',
      avatarUrl: row['avatar_url']?.toString(),
      planType: planType,
      planNote: planNote,
      isVerified: isProfileApproved(row),
      mutualInterests: parseStringList(row['interests']),
    );
  }

  static Event eventFromRow(
    Map<String, dynamic> row, {
    required bool isRegistered,
    required bool isSaved,
  }) {
    final rawDate = row['date_time']?.toString();
    final parsedDate = rawDate != null
        ? DateTime.tryParse(rawDate)?.toLocal()
        : null;
    return Event(
      id: row['id']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      description: row['description']?.toString() ?? '',
      category: parseEventCategory(row['category']?.toString()),
      organizer: row['organizer']?.toString() ?? '',
      venue: row['venue']?.toString() ?? '',
      dateTime: parsedDate ?? DateTime.now(),
      isOnline: row['is_online'] == true,
      isFree: row['is_free'] != false,
      price: (row['price'] as num?)?.toInt() ?? 0,
      registeredCount: (row['registered_count'] as num?)?.toInt() ?? 0,
      isRegistered: isRegistered,
      isSaved: isSaved,
      isGirlsOnly: row['is_girls_only'] == true,
    );
  }
}
