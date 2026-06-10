import 'package:flutter/material.dart';
import '../core/constants.dart';

class PlatformBadge extends StatelessWidget {
  final String? platform;

  const PlatformBadge({super.key, this.platform});

  static Color colorFor(String? platform) {
    switch (platform?.toLowerCase()) {
      case 'youtube':
        return AppColors.youtubeRed;
      case 'instagram':
        return AppColors.instagramPink;
      case 'x (twitter)':
      case 'twitter':
      case 'x':
        return AppColors.twitterBlue;
      case 'reddit':
        return AppColors.redditOrange;
      case 'linkedin':
        return AppColors.linkedinBlue;
      case 'facebook':
        return AppColors.facebookBlue;
      case 'tiktok':
        return AppColors.tiktokDark;
      case 'github':
        return AppColors.githubDark;
      default:
        return AppColors.webGreen;
    }
  }

  static IconData iconFor(String? platform) {
    switch (platform?.toLowerCase()) {
      case 'youtube':
        return Icons.play_circle_filled;
      case 'instagram':
        return Icons.camera_alt;
      case 'x (twitter)':
      case 'twitter':
      case 'x':
        return Icons.alternate_email;
      case 'reddit':
        return Icons.forum;
      case 'linkedin':
        return Icons.work;
      case 'facebook':
        return Icons.facebook;
      case 'tiktok':
        return Icons.music_note;
      case 'github':
        return Icons.code;
      case 'spotify':
        return Icons.music_note;
      case 'medium':
      case 'substack':
        return Icons.article;
      default:
        return Icons.language;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(platform);
    final label = platform ?? 'Web';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconFor(platform), size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
