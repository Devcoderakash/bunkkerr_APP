import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Holds compile-time Supabase credentials passed via `--dart-define` or
/// `--dart-define-from-file=env.local.json` and enforces HTTPS.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _initialized = false;

  /// True when a valid HTTPS `SUPABASE_URL` and `SUPABASE_ANON_KEY` were
  /// supplied at compile time.
  static bool get isConfigured {
    final trimmedUrl = url.trim();
    return trimmedUrl.startsWith('https://') &&
        trimmedUrl.length > 'https://'.length &&
        anonKey.trim().isNotEmpty;
  }

  /// True when Supabase was configured and initialized cleanly.
  static bool get isEnabled => isConfigured && _initialized;

  static SupabaseClient get client => Supabase.instance.client;

  static String? get currentUserId =>
      isEnabled ? client.auth.currentUser?.id : null;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured || _initialized) return;
    try {
      await Supabase.initialize(
        url: url.trim(),
        publishableKey: anonKey.trim(),
      );
      _initialized = true;
    } catch (_) {
      if (kDebugMode) {
        debugPrint('Supabase initialization failed.');
      }
      _initialized = false;
    }
  }
}
