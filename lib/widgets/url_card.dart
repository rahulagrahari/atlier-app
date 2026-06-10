import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../models/saved_url.dart';
import 'platform_badge.dart';

class UrlCard extends StatelessWidget {
  final SavedUrl savedUrl;
  final VoidCallback? onDelete;

  const UrlCard({super.key, required this.savedUrl, this.onDelete});

  Future<void> _open() async {
    final uri = Uri.tryParse(savedUrl.url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _timeAgo() {
    try {
      final dt = DateTime.parse(savedUrl.createdAt).toLocal();
      return timeago.format(dt);
    } catch (_) {
      return savedUrl.createdAt;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _open,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            if (savedUrl.thumbnail != null) _Thumbnail(url: savedUrl.thumbnail!),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Platform badge + delete
                  Row(
                    children: [
                      PlatformBadge(platform: savedUrl.sourcePlatform),
                      const Spacer(),
                      if (onDelete != null)
                        GestureDetector(
                          onTap: onDelete,
                          child: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Title
                  if (savedUrl.title != null)
                    Text(
                      savedUrl.title!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  // Description
                  if (savedUrl.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      savedUrl.description!,
                      style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 8),
                  // URL + time
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          savedUrl.url,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _timeAgo(),
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  final String url;
  const _Thumbnail({required this.url});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: CachedNetworkImage(
        imageUrl: url,
        height: 180,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          height: 180,
          color: AppColors.mutedBg,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}
