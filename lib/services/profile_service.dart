import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';

/// Result of saving profile edits, including optional email confirmation notice.
class ProfileSaveResult {
  const ProfileSaveResult({
    required this.user,
    this.emailConfirmationPending = false,
  });

  final AppUser user;
  final bool emailConfirmationPending;
}

/// Contract for reading and updating the student's profile.
// TODO: Replace with Supabase later
abstract interface class ProfileService {
  const factory ProfileService() = _ProfileServiceProxy;

  List<String> get availableEmojis;
  List<String> get availableYears;
  List<String> get availableInterests;
  int get maxInterests;

  Future<AppUser> getProfile(AppUser current);
  Future<AppUser> updateProfile(AppUser updated);
  Future<String> uploadAvatar(Uint8List bytes);
  void clearProfile();
}

class _DummyProfileService implements ProfileService {
  const _DummyProfileService();

  static AppUser? _savedProfile;

  static const List<String> _emojis = [
    '🪩',
    '🦋',
    '🧋',
    '🎧',
    '🌸',
    '⚡',
    '🌙',
    '🧸',
    '🍓',
    '🫧',
    '🪐',
    '👾',
    '✨',
    '🛼',
    '🔥',
    '🚀',
  ];

  static const List<String> _years = ['1st', '2nd', '3rd', '4th', 'Alumni'];

  static const List<String> _interests = [
    'Coding',
    'Hackathons',
    'Music',
    'Gaming',
    'Cricket',
    'Photography',
    'Design',
    'Movies',
    'Fitness',
    'Travel',
    'Reading',
    'Startups',
  ];

  @override
  List<String> get availableEmojis => _emojis;

  @override
  List<String> get availableYears => _years;

  @override
  List<String> get availableInterests => _interests;

  @override
  int get maxInterests => 5;

  @override
  Future<AppUser> getProfile(AppUser current) async {
    if (_savedProfile != null && _savedProfile!.id == current.id) {
      return _savedProfile!;
    }
    return current;
  }

  @override
  Future<AppUser> updateProfile(AppUser updated) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _savedProfile = updated;
    return updated;
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes) async {
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  @override
  void clearProfile() {
    _savedProfile = null;
  }
}

class _ProfileServiceProxy implements ProfileService {
  const _ProfileServiceProxy();

  ProfileService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseProfileService()
      : const _DummyProfileService();

  @override
  List<String> get availableEmojis => _delegate.availableEmojis;

  @override
  List<String> get availableYears => _delegate.availableYears;

  @override
  List<String> get availableInterests => _delegate.availableInterests;

  @override
  int get maxInterests => _delegate.maxInterests;

  @override
  Future<AppUser> getProfile(AppUser currentUser) =>
      _delegate.getProfile(currentUser);

  @override
  Future<AppUser> updateProfile(AppUser updated) =>
      _delegate.updateProfile(updated);

  @override
  Future<String> uploadAvatar(Uint8List bytes) => _delegate.uploadAvatar(bytes);

  @override
  void clearProfile() => _delegate.clearProfile();
}

/// Live Supabase Postgres `profiles` implementation.
class SupabaseProfileService implements ProfileService {
  const SupabaseProfileService();

  static AppUser? _cachedUser;
  static bool lastEmailConfirmationPending = false;
  static bool lastAvatarSavedLocallyOnly = false;

  static void resetCache() {
    _cachedUser = null;
    lastEmailConfirmationPending = false;
    lastAvatarSavedLocallyOnly = false;
  }

  @override
  List<String> get availableEmojis =>
      const _DummyProfileService().availableEmojis;

  @override
  List<String> get availableYears =>
      const _DummyProfileService().availableYears;

  @override
  List<String> get availableInterests =>
      const _DummyProfileService().availableInterests;

  @override
  int get maxInterests => const _DummyProfileService().maxInterests;

  @override
  Future<AppUser> getProfile(AppUser currentUser) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return currentUser;
    if (_cachedUser != null && _cachedUser!.id == uid) {
      return _cachedUser!;
    }

    final row = await SupabaseConfig.client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();

    if (row == null) return currentUser;
    _cachedUser = SupabaseMappers.appUserFromProfile(row);
    return _cachedUser!;
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid != null) {
      final path = '$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      try {
        await SupabaseConfig.client.storage
            .from('avatars')
            .uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );
        return SupabaseConfig.client.storage.from('avatars').getPublicUrl(path);
      } catch (_) {
        // Fallback to compact JPEG data URI if Storage bucket isn't provisioned yet.
      }
    }
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  @override
  Future<AppUser> updateProfile(AppUser updated) async {
    final uid = SupabaseConfig.currentUserId ?? updated.id;
    final cleanInterests = updated.interests.take(maxInterests).toList();
    final trimmedEmail = updated.email.trim();
    final authEmail =
        SupabaseConfig.client.auth.currentUser?.email?.trim() ?? '';

    lastEmailConfirmationPending = false;
    lastAvatarSavedLocallyOnly = false;

    if (trimmedEmail.isNotEmpty &&
        trimmedEmail.toLowerCase() != authEmail.toLowerCase()) {
      final authResp = await SupabaseConfig.client.auth.updateUser(
        UserAttributes(email: trimmedEmail),
      );
      final confirmedEmail = authResp.user?.email?.trim();
      if (confirmedEmail == null ||
          confirmedEmail.toLowerCase() != trimmedEmail.toLowerCase()) {
        lastEmailConfirmationPending = true;
      }
    }

    // Verification status, email & college are protected by column-level grants.
    final payload = <String, dynamic>{
      'name': updated.name.trim(),
      'year': updated.year,
      'gender': updated.gender,
      'bio': updated.bio.trim(),
      'emoji_avatar': updated.emojiAvatar,
      'avatar_url': updated.avatarUrl,
      'interests': cleanInterests,
      if (updated.branch != null) 'branch': updated.branch!.trim(),
    };

    Map<String, dynamic> row;
    try {
      row = await SupabaseConfig.client
          .from('profiles')
          .update(payload)
          .eq('id', uid)
          .select()
          .single();
    } on PostgrestException catch (error) {
      if (!error.message.contains('avatar_url')) rethrow;
      lastAvatarSavedLocallyOnly = true;
      final fallbackPayload = Map<String, dynamic>.from(payload)
        ..remove('avatar_url');
      row = await SupabaseConfig.client
          .from('profiles')
          .update(fallbackPayload)
          .eq('id', uid)
          .select()
          .single();
    }

    final mapped = SupabaseMappers.appUserFromProfile(row);
    _cachedUser = lastAvatarSavedLocallyOnly
        ? mapped.copyWith(
            avatarUrl: updated.avatarUrl,
            clearAvatarUrl: updated.avatarUrl == null,
          )
        : mapped;
    return _cachedUser!;
  }

  @override
  void clearProfile() {
    resetCache();
  }
}
