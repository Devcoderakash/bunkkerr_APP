import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../theme/app_strings.dart';
import 'block_service.dart';
import 'campus_feed_service.dart';
import 'chat_service.dart';
import 'community_service.dart';
import 'engagement_service.dart';
import 'event_service.dart';
import 'match_service.dart';
import 'meetup_plan_service.dart';
import 'notification_service.dart';
import 'plan_service.dart';
import 'profile_service.dart';
import 'safety_service.dart';
import 'senior_service.dart';
import 'social_service.dart';
import 'story_service.dart';
import 'supabase_config.dart';
import 'supabase_mappers.dart';
import 'vibe_service.dart';

/// Typed auth error thrown when an account awaits email confirmation.
class EmailConfirmationRequiredException implements Exception {
  const EmailConfirmationRequiredException(
    this.email, {
    this.fromLogin = false,
  });

  final String email;
  final bool fromLogin;

  @override
  String toString() => 'EmailConfirmationRequiredException($email)';
}

/// Typed auth error thrown when Supabase hits its email sending rate limit.
class AuthRateLimitException implements Exception {
  const AuthRateLimitException([this.message = AppStrings.emailRateLimitError]);

  final String message;

  @override
  String toString() => message;
}

/// Contract for authentication and signup metadata.
// TODO: Replace with Supabase later
abstract interface class AuthService {
  const factory AuthService() = _AuthServiceProxy;

  static Future<AppUser?> restoreCurrentUser() => SupabaseConfig.isEnabled
      ? const SupabaseAuthService().restoreSession()
      : Future<AppUser?>.value(null);

  static AppUser? get offlineUser => _DummyAuthService._activeUser;

  List<String> get availableYears;
  List<String> get availableGenders;

  Future<AppUser> login(String email, String password);
  Future<AppUser> signup(
    String name,
    String email,
    String password,
    String college,
    String year,
    String gender,
  );
  Future<void> resendConfirmationEmail(String email);
  Future<AppUser> verifyEmailOtp({required String email, required String code});
  Future<void> sendPasswordReset(String email);
  Future<void> logout();
}

class _DummyAuthService implements AuthService {
  const _DummyAuthService();

  static AppUser? _activeUser;

  static const List<String> _years = ['1st', '2nd', '3rd', '4th', 'Alumni'];
  static const List<String> _genders = [
    'Female',
    'Male',
    'Other',
    'Prefer not to say',
  ];

  @override
  List<String> get availableYears => _years;

  @override
  List<String> get availableGenders => _genders;

  @override
  Future<AppUser> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));

    // TODO: Replace with Supabase later
    final user = AppUser(
      id: 'dummy-user-001',
      name: 'Aarav Sharma',
      email: email.trim(),
      college: 'Delhi University',
      year: '2nd',
      gender: 'Male',
      isVerified: true,
      handle: 'aarav.campus',
    );
    _activeUser = user;
    return user;
  }

  @override
  Future<AppUser> signup(
    String name,
    String email,
    String password,
    String college,
    String year,
    String gender,
  ) async {
    await Future.delayed(const Duration(seconds: 1));

    // TODO: Replace with Supabase later
    final user = AppUser(
      id: 'dummy-user-002',
      name: name.trim(),
      email: email.trim(),
      college: college.trim(),
      year: year,
      gender: gender == 'Prefer not to say' ? null : gender,
      isVerified: false,
    );
    _activeUser = user;
    return user;
  }

  @override
  Future<void> resendConfirmationEmail(String email) async {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<AppUser> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return AppUser(
      id: 'dummy-user-002',
      name: 'Student',
      email: email.trim(),
      college: 'Campus',
      year: '1st',
      isVerified: false,
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(seconds: 1));
    // TODO: Replace with Supabase later
    _activeUser = null;
    const ProfileService().clearProfile();
    await const PlanService().clearPlan();
    const MatchService().clearRequests();
    const BlockService().clearBlocked();
    const ChatService().reset();
    const EventService().reset();
    const CampusFeedService().reset();
    const SocialService().reset();
    const StoryService().reset();
    const VibeService().reset();
    const MeetupPlanService().reset();
    const CommunityService().reset();
    const EngagementService().reset();
    const SafetyService().reset();
    NotificationService.instance.resetSession();
  }
}

class _AuthServiceProxy implements AuthService {
  const _AuthServiceProxy();

  AuthService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseAuthService()
      : const _DummyAuthService();

  @override
  List<String> get availableYears => _delegate.availableYears;

  @override
  List<String> get availableGenders => _delegate.availableGenders;

  @override
  Future<AppUser> login(String email, String password) =>
      _delegate.login(email, password);

  @override
  Future<AppUser> signup(
    String name,
    String email,
    String password,
    String college,
    String year,
    String gender,
  ) => _delegate.signup(name, email, password, college, year, gender);

  @override
  Future<void> resendConfirmationEmail(String email) =>
      _delegate.resendConfirmationEmail(email);

  @override
  Future<AppUser> verifyEmailOtp({
    required String email,
    required String code,
  }) => _delegate.verifyEmailOtp(email: email, code: code);

  @override
  Future<void> sendPasswordReset(String email) =>
      _delegate.sendPasswordReset(email);

  @override
  Future<void> logout() => _delegate.logout();
}

/// Live Supabase Auth + `profiles` service activated via `--dart-define`.
class SupabaseAuthService implements AuthService {
  const SupabaseAuthService();

  static const String authRedirectUrl = 'bunkkerrs://login-callback';

  static bool _isRateLimitError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    final msg = error.message.toLowerCase();
    return code == 'over_email_send_rate_limit' ||
        error.statusCode == '429' ||
        msg.contains('rate limit');
  }

  static bool _isEmailNotConfirmedError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    final msg = error.message.toLowerCase();
    return code == 'email_not_confirmed' || msg.contains('email not confirmed');
  }

  static bool _isAlreadyRegisteredError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    final msg = error.message.toLowerCase();
    return code == 'user_already_exists' ||
        msg.contains('already registered') ||
        msg.contains('already exists');
  }

  static bool _isInvalidCredentialsError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    final msg = error.message.toLowerCase();
    return code == 'invalid_credentials' ||
        msg.contains('invalid login credentials');
  }

  static Future<void> _warmSessionCaches() async {
    try {
      await const BlockService().getBlockedUsers();
    } catch (_) {
      // Blocked list sync will retry cleanly when Matches/Chats load.
    }
    try {
      await const PlanService().getTodayPlan();
      await const CampusFeedService().getTodayQuest();
    } catch (_) {
      // Streak caches retry cleanly when Home loads.
    }
  }

  @override
  List<String> get availableYears => const _DummyAuthService().availableYears;

  @override
  List<String> get availableGenders =>
      const _DummyAuthService().availableGenders;

  @override
  Future<AppUser> login(String email, String password) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.trim().isEmpty) {
      throw const AuthException('Email and password are required.');
    }

    late final AuthResponse response;
    try {
      response = await SupabaseConfig.client.auth.signInWithPassword(
        email: trimmedEmail,
        password: password,
      );
    } on AuthException catch (error) {
      if (_isEmailNotConfirmedError(error)) {
        throw EmailConfirmationRequiredException(trimmedEmail, fromLogin: true);
      }
      if (_isRateLimitError(error)) {
        throw const AuthRateLimitException();
      }
      if (_isInvalidCredentialsError(error)) {
        throw const AuthException(AppStrings.invalidCredentialsError);
      }
      throw const AuthException(AppStrings.loginError);
    }
    final authUser = response.user;
    if (authUser == null) {
      throw const AuthException('Unable to sign in with these credentials.');
    }
    return _fetchOrCreateProfile(authUser);
  }

  @override
  Future<AppUser> signup(
    String name,
    String email,
    String password,
    String college,
    String year,
    String gender,
  ) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final trimmedCollege = college.trim();
    final trimmedGender = gender.trim();
    if (trimmedName.isEmpty ||
        trimmedEmail.isEmpty ||
        password.trim().length < 6 ||
        trimmedCollege.isEmpty) {
      throw const AuthException('Please fill in all required fields.');
    }

    late final AuthResponse response;
    try {
      response = await SupabaseConfig.client.auth.signUp(
        email: trimmedEmail,
        password: password,
        emailRedirectTo: authRedirectUrl,
        data: <String, dynamic>{
          'name': trimmedName,
          'college': trimmedCollege,
          'year': year,
          if (trimmedGender.isNotEmpty) 'gender': trimmedGender,
        },
      );
    } on AuthException catch (error) {
      if (_isRateLimitError(error)) {
        throw const AuthRateLimitException();
      }
      if (error.message.toLowerCase().contains('college_not_supported')) {
        throw const AuthException(AppStrings.collegeNotSupportedError);
      }
      if (_isAlreadyRegisteredError(error)) {
        throw const AuthException(AppStrings.alreadyRegisteredError);
      }
      throw const AuthException(AppStrings.signupError);
    } on PostgrestException catch (error) {
      if (error.message.toLowerCase().contains('college_not_supported')) {
        throw const AuthException(AppStrings.collegeNotSupportedError);
      }
      throw const AuthException(AppStrings.signupError);
    }

    final authUser = response.user;
    if (authUser == null) {
      throw const AuthException('Sign up failed. Please try again.');
    }
    final identities = authUser.identities;
    if (identities != null && identities.isEmpty) {
      throw const AuthException(AppStrings.alreadyRegisteredError);
    }
    if (response.session == null) {
      throw EmailConfirmationRequiredException(trimmedEmail);
    }

    // Profile row is created safely by the database handle_new_auth_user trigger.
    final user = await _fetchOrCreateProfile(authUser);
    return user;
  }

  Future<AppUser?> restoreSession() async {
    if (!SupabaseConfig.isEnabled) return null;
    final authUser = SupabaseConfig.client.auth.currentUser;
    if (authUser == null) return null;
    try {
      return await _fetchOrCreateProfile(authUser);
    } catch (_) {
      return null;
    }
  }

  Future<AppUser> _fetchOrCreateProfile(User authUser) async {
    final existing = await SupabaseConfig.client
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();

    if (existing != null) {
      await _warmSessionCaches();
      return SupabaseMappers.appUserFromProfile(existing);
    }

    // Brief retry in case the auth signup trigger is still committing.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final retried = await SupabaseConfig.client
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();

    if (retried != null) {
      await _warmSessionCaches();
      return SupabaseMappers.appUserFromProfile(retried);
    }

    final meta = authUser.userMetadata ?? const <String, dynamic>{};
    final email = authUser.email ?? '';
    final fallbackName = (meta['name']?.toString().trim().isNotEmpty == true)
        ? meta['name'].toString().trim()
        : (email.contains('@') ? email.split('@').first : 'Student');
    return AppUser(
      id: authUser.id,
      name: fallbackName,
      email: email,
      college: meta['college']?.toString() ?? 'Campus',
      year: meta['year']?.toString() ?? '1st',
      gender: meta['gender']?.toString(),
      isVerified: false,
      verificationStatus: 'unverified',
    );
  }

  @override
  Future<void> resendConfirmationEmail(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      throw const AuthException('Email address is required.');
    }
    try {
      await SupabaseConfig.client.auth.resend(
        type: OtpType.signup,
        email: trimmed,
        emailRedirectTo: authRedirectUrl,
      );
    } on AuthException catch (error) {
      if (_isRateLimitError(error)) {
        throw const AuthRateLimitException();
      }
      throw const AuthException(
        'Could not resend email right now. Please try again shortly.',
      );
    }
  }

  @override
  Future<AppUser> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    final trimmedEmail = email.trim();
    final cleanCode = code.trim();
    if (trimmedEmail.isEmpty || cleanCode.length < 6) {
      throw const AuthException(AppStrings.otpLengthError);
    }

    late final AuthResponse response;
    try {
      response = await SupabaseConfig.client.auth.verifyOTP(
        email: trimmedEmail,
        token: cleanCode,
        type: OtpType.signup,
      );
    } on AuthException catch (error) {
      if (_isRateLimitError(error)) {
        throw const AuthRateLimitException();
      }
      throw const AuthException(AppStrings.otpInvalidError);
    }

    final authUser = response.user ?? SupabaseConfig.client.auth.currentUser;
    if (authUser == null) {
      throw const AuthException(AppStrings.otpInvalidError);
    }
    return _fetchOrCreateProfile(authUser);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      throw const AuthException('Email address is required.');
    }
    try {
      await SupabaseConfig.client.auth.resetPasswordForEmail(
        trimmed,
        redirectTo: authRedirectUrl,
      );
    } on AuthException catch (error) {
      if (_isRateLimitError(error)) {
        throw const AuthRateLimitException();
      }
      throw const AuthException('Could not send reset email right now.');
    }
  }

  @override
  Future<void> logout() async {
    if (SupabaseConfig.isEnabled) {
      await const SafetyService().unregisterCurrentPushToken().catchError((_) {});
      await SupabaseConfig.client.auth.signOut();
    }
    SupabaseProfileService.resetCache();
    SupabasePlanService.resetCache();
    SupabaseMatchService.resetCache();
    SupabaseBlockService.resetCache();
    await SupabaseChatService.resetCache();
    SupabaseEventService.resetCache();
    SupabaseCampusFeedService.resetCache();
    await SeniorService.resetCache();
    const SocialService().reset();
    SupabaseStoryService.resetCache();
    SupabaseVibeService.resetCache();
    SupabaseMeetupPlanService.resetCache();
    SupabaseCommunityService.resetCache();
    const EngagementService().reset();
    const SafetyService().reset();
    NotificationService.instance.resetSession();
  }
}
