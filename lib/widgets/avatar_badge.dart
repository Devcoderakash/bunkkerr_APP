import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Displays a student's uploaded photo (network URL or base64 data URI) with
/// graceful fallback to their chosen emoji avatar.
class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.emoji,
    this.avatarUrl,
    this.size = 44,
    this.emojiSize,
    this.backgroundColor,
    this.borderRadius,
    this.showGradientRing = false,
    this.ringPadding = 3,
  });

  final String emoji;
  final String? avatarUrl;
  final double size;
  final double? emojiSize;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final bool showGradientRing;
  final double ringPadding;

  static final Map<String, Uint8List> _dataUriCache = <String, Uint8List>{};

  static Uint8List? _decodeDataUri(String uri) {
    final cached = _dataUriCache[uri];
    if (cached != null) return cached;
    final comma = uri.indexOf(',');
    if (comma == -1) return null;
    try {
      final bytes = base64Decode(uri.substring(comma + 1));
      if (_dataUriCache.length >= 60) {
        _dataUriCache.clear();
      }
      _dataUriCache[uri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  Widget _buildInnerContent() {
    final fallback = Center(
      child: Text(
        emoji.isNotEmpty ? emoji : '🪩',
        style: TextStyle(fontSize: emojiSize ?? size * 0.48),
      ),
    );

    final raw = avatarUrl?.trim() ?? '';
    if (raw.isEmpty) return fallback;

    if (raw.startsWith('data:image/')) {
      final bytes = _decodeDataUri(raw);
      if (bytes == null) return fallback;
      return Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Image.network(
        raw,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius;
    final shape = effectiveRadius == null
        ? BoxShape.circle
        : BoxShape.rectangle;

    final avatarSurface = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? context.chipTintBg,
        shape: shape,
        borderRadius: effectiveRadius,
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildInnerContent(),
    );

    if (!showGradientRing) {
      return avatarSurface;
    }

    return Container(
      padding: EdgeInsets.all(ringPadding),
      decoration: BoxDecoration(
        gradient: AppColors.accentGradient,
        shape: shape,
        borderRadius: effectiveRadius?.add(BorderRadius.circular(ringPadding)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor,
          shape: shape,
          borderRadius: effectiveRadius,
        ),
        padding: const EdgeInsets.all(1.5),
        child: avatarSurface,
      ),
    );
  }
}
