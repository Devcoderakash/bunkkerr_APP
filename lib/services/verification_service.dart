import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../theme/app_strings.dart';
import 'supabase_config.dart';
import 'supabase_error_mapper.dart';
import 'supabase_mappers.dart';

/// Snapshot of a student's ID verification review state.
class VerificationInfo {
  const VerificationInfo({
    required this.status,
    this.rejectionReason,
    this.submittedAt,
    this.verifiedAt,
  });

  final String status;
  final String? rejectionReason;
  final DateTime? submittedAt;
  final DateTime? verifiedAt;

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get isUnverified => status == 'unverified';
}

/// Typed exception surfaced with pre-mapped user-friendly error copy.
class VerificationException implements Exception {
  const VerificationException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef ImageCompressor = Future<Uint8List> Function(Uint8List rawBytes);

/// Contract for student college-ID verification and live status streaming.
abstract interface class VerificationService {
  const factory VerificationService() = _VerificationServiceProxy;

  static const int maxUploadBytes = 1572864; // 1.5 MB
  static final RegExp enrollmentPattern = RegExp(r'^[A-Za-z0-9/\-]{5,20}$');

  static bool isValidEnrollment(String raw) {
    final trimmed = raw.trim();
    final collapsed = trimmed.replaceAll(RegExp(r'\s+'), '');
    return trimmed.length >= 5 &&
        trimmed.length <= 20 &&
        enrollmentPattern.hasMatch(collapsed);
  }

  Future<VerificationInfo> getMyVerification();

  Stream<AppUser> watchMyProfile(AppUser seed);

  Future<Uint8List> prepareIdCardImage(Uint8List rawBytes);

  Future<void> submitVerification({
    required String enrollmentNumber,
    required Uint8List compressedImageBytes,
  });
}

class _VerificationServiceProxy implements VerificationService {
  const _VerificationServiceProxy();

  VerificationService get _delegate => SupabaseConfig.isEnabled
      ? const SupabaseVerificationService()
      : const _InMemoryVerificationService();

  @override
  Future<VerificationInfo> getMyVerification() => _delegate.getMyVerification();

  @override
  Stream<AppUser> watchMyProfile(AppUser seed) =>
      _delegate.watchMyProfile(seed);

  @override
  Future<Uint8List> prepareIdCardImage(Uint8List rawBytes) =>
      _delegate.prepareIdCardImage(rawBytes);

  @override
  Future<void> submitVerification({
    required String enrollmentNumber,
    required Uint8List compressedImageBytes,
  }) => _delegate.submitVerification(
    enrollmentNumber: enrollmentNumber,
    compressedImageBytes: compressedImageBytes,
  );
}

class _InMemoryVerificationService implements VerificationService {
  const _InMemoryVerificationService();

  static VerificationInfo _state = const VerificationInfo(status: 'unverified');

  @override
  Future<VerificationInfo> getMyVerification() async => _state;

  @override
  Stream<AppUser> watchMyProfile(AppUser seed) => Stream<AppUser>.value(seed);

  @override
  Future<Uint8List> prepareIdCardImage(Uint8List rawBytes) async {
    if (rawBytes.lengthInBytes > VerificationService.maxUploadBytes) {
      throw const VerificationException(AppStrings.photoTooLargeError);
    }
    return rawBytes;
  }

  @override
  Future<void> submitVerification({
    required String enrollmentNumber,
    required Uint8List compressedImageBytes,
  }) async {
    if (!VerificationService.isValidEnrollment(enrollmentNumber)) {
      throw const VerificationException(AppStrings.enrollmentInvalidError);
    }
    if (compressedImageBytes.isEmpty) {
      throw const VerificationException(AppStrings.pickIdPhotoError);
    }
    _state = VerificationInfo(status: 'pending', submittedAt: DateTime.now());
  }
}

/// Real Supabase implementation using private `id-cards` storage, EXIF-stripped
/// JPEG compression, SECURITY DEFINER RPCs, and Postgres Realtime profile updates.
class SupabaseVerificationService implements VerificationService {
  const SupabaseVerificationService({this.compressor});

  final ImageCompressor? compressor;

  static Future<Uint8List> _defaultCompressAndStripExif(
    Uint8List rawBytes,
  ) async {
    const qualities = [85, 70, 55, 40];
    Uint8List? best;

    for (final q in qualities) {
      try {
        final compressed = await FlutterImageCompress.compressWithList(
          rawBytes,
          minWidth: 1600,
          minHeight: 1600,
          quality: q,
          keepExif: false,
          format: CompressFormat.jpeg,
        );
        if (compressed.isNotEmpty) {
          best = compressed;
          if (compressed.lengthInBytes <= VerificationService.maxUploadBytes) {
            return compressed;
          }
        }
      } catch (_) {
        if (kDebugMode) {
          debugPrint('Image compress attempt failed (q=$q).');
        }
        break;
      }
    }

    if (best != null &&
        best.lengthInBytes <= VerificationService.maxUploadBytes) {
      return best;
    }
    if (best != null) {
      throw const VerificationException(AppStrings.photoTooLargeError);
    }
    if (rawBytes.lengthInBytes <= VerificationService.maxUploadBytes) {
      return rawBytes;
    }
    throw const VerificationException(AppStrings.photoTooLargeError);
  }

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int v) => v.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-'
        '${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-'
        '${h.substring(20, 32)}';
  }

  @override
  Future<Uint8List> prepareIdCardImage(Uint8List rawBytes) async {
    if (rawBytes.isEmpty) {
      throw const VerificationException(AppStrings.pickIdPhotoError);
    }
    final compressor = this.compressor ?? _defaultCompressAndStripExif;
    final processed = await compressor(rawBytes);
    if (processed.lengthInBytes > VerificationService.maxUploadBytes) {
      throw const VerificationException(AppStrings.photoTooLargeError);
    }
    return processed;
  }

  @override
  Future<VerificationInfo> getMyVerification() async {
    try {
      final result = await SupabaseConfig.client.rpc('get_my_verification');
      final Map<String, dynamic>? row;
      if (result is List && result.isNotEmpty && result.first is Map) {
        row = Map<String, dynamic>.from(result.first as Map);
      } else if (result is Map) {
        row = Map<String, dynamic>.from(result);
      } else {
        row = null;
      }
      if (row == null) {
        return const VerificationInfo(status: 'unverified');
      }
      return VerificationInfo(
        status: row['status']?.toString() ?? 'unverified',
        rejectionReason: row['rejection_reason']?.toString(),
        submittedAt: DateTime.tryParse(
          row['submitted_at']?.toString() ?? '',
        )?.toLocal(),
        verifiedAt: DateTime.tryParse(
          row['verified_at']?.toString() ?? '',
        )?.toLocal(),
      );
    } catch (error) {
      throw VerificationException(SupabaseErrorMapper.friendlyMessage(error));
    }
  }

  @override
  Stream<AppUser> watchMyProfile(AppUser seed) {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) return Stream<AppUser>.value(seed);

    return SupabaseConfig.client
        .from('profiles')
        .stream(primaryKey: const ['id'])
        .eq('id', uid)
        .map((rows) {
          if (rows.isEmpty) return seed;
          return SupabaseMappers.appUserFromProfile(rows.first);
        });
  }

  @override
  Future<void> submitVerification({
    required String enrollmentNumber,
    required Uint8List compressedImageBytes,
  }) async {
    final uid = SupabaseConfig.currentUserId;
    if (uid == null) {
      throw const VerificationException('Please sign in first.');
    }
    if (!VerificationService.isValidEnrollment(enrollmentNumber)) {
      throw const VerificationException(AppStrings.enrollmentInvalidError);
    }
    if (compressedImageBytes.isEmpty ||
        compressedImageBytes.lengthInBytes >
            VerificationService.maxUploadBytes) {
      throw const VerificationException(AppStrings.photoTooLargeError);
    }

    final objectPath = '$uid/${_generateUuidV4()}.jpg';
    try {
      await SupabaseConfig.client.storage
          .from('id-cards')
          .uploadBinary(
            objectPath,
            compressedImageBytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      await SupabaseConfig.client.rpc(
        'submit_verification',
        params: <String, dynamic>{
          'p_enrollment': enrollmentNumber.trim(),
          'p_id_card_path': objectPath,
        },
      );
    } catch (error) {
      throw VerificationException(SupabaseErrorMapper.friendlyMessage(error));
    }
  }
}
