import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:evalsmart_app/services/auth_service.dart';

/// Loads the actual account's photo with authentication, including Flutter web.
/// Each refresh reads the saved image again so replaced photos do not stay cached.
class UserProfileAvatar extends StatefulWidget {
  const UserProfileAvatar({
    super.key,
    required this.token,
    required this.userId,
    required this.fallback,
    this.size = 36,
    this.borderRadius,
    this.refreshKey,
  });

  final String token;
  final Object? userId;
  final Widget fallback;
  final double size;
  final BorderRadius? borderRadius;
  final Object? refreshKey;

  @override
  State<UserProfileAvatar> createState() => _UserProfileAvatarState();
}

class _UserProfileAvatarState extends State<UserProfileAvatar> {
  late Future<Uint8List?> _photo;

  int? get _userId {
    final raw = widget.userId;
    final value = raw is Map ? raw['id'] : raw;
    final id = int.tryParse(value?.toString() ?? '');
    return id != null && id > 0 ? id : null;
  }

  Future<Uint8List?> _readPhoto() async {
    final id = _userId;
    if (id == null || widget.token.isEmpty) return null;
    try {
      return await AuthService.getUserProfilePhoto(widget.token, id);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _photo = _readPhoto();
    AuthService.profilePhotoChanges.addListener(_refreshPhoto);
  }

  @override
  void didUpdateWidget(covariant UserProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token || oldWidget.userId != widget.userId ||
        !identical(oldWidget.refreshKey, widget.refreshKey)) {
      _photo = _readPhoto();
    }
  }

  void _refreshPhoto() {
    if (mounted) setState(() => _photo = _readPhoto());
  }

  @override
  void dispose() {
    AuthService.profilePhotoChanges.removeListener(_refreshPhoto);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.size,
    height: widget.size,
    child: ClipRRect(
      borderRadius: widget.borderRadius ?? BorderRadius.circular(widget.size / 2),
      child: FutureBuilder<Uint8List?>(
        future: _photo,
        builder: (context, snapshot) {
          // Do not show a previous person's image while a row changes identity.
          final bytes = snapshot.connectionState == ConnectionState.done ? snapshot.data : null;
          if (bytes == null) return widget.fallback;
          return Image.memory(bytes, width: widget.size, height: widget.size,
            fit: BoxFit.cover, cacheWidth: (widget.size * 3).round(),
            errorBuilder: (_, __, ___) => widget.fallback);
        },
      ),
    ),
  );
}
