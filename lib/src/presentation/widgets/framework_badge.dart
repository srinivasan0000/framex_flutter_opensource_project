import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../domain/framework_type.dart';
import '../../domain/installed_app.dart';
import '../providers/app_providers.dart';

class FrameworkBadge extends ConsumerWidget {
  const FrameworkBadge({super.key, required this.app});

  final InstalledApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(frameworkProvider(app));
    final isDark = context.isDarkMode;
    return async.when(
      loading: () => const SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (_, _) =>
          _chip(context, FrameworkType.unknown, isDark),
      data: (report) {
        final primary = report.primary.type;
        final badge = _chip(context, primary, isDark);
        if (!report.isHybrid) return badge;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            badge,
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.3), width: 0.5),
              ),
              child: Text(
                '+${report.secondary.length}',
                style: const TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _chip(BuildContext context, FrameworkType fw, bool isDark) {
    Color displayColor = fw.color;

    if (isDark && displayColor.computeLuminance() < 0.25) {
      displayColor = const Color(0xFFF1F5F9);
    }

    final String displayName = _conciseName(fw);

    return SizedBox(
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Hero(
            tag: 'framework_logo_${app.packageName}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                color: (isDark && (fw == FrameworkType.unity || fw == FrameworkType.unreal))
                    ? const Color(0xFFF1F5F9)
                    : null,
                padding: (isDark && (fw == FrameworkType.unity || fw == FrameworkType.unreal))
                    ? const EdgeInsets.all(2)
                    : EdgeInsets.zero,
                child: Image.asset(
                  'assets/logos/${fw.name}.png',
                  width: 32,
                  height: 32,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: displayColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        displayName.isNotEmpty ? displayName[0] : '?',
                        style: TextStyle(
                          color: displayColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            displayName,
            style: TextStyle(
              color: displayColor,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _conciseName(FrameworkType fw) {
    switch (fw) {
      case FrameworkType.nativeAndroid:
        return 'Native';
      case FrameworkType.reactNative:
        return 'React';
      case FrameworkType.xamarin:
        return 'Xamarin';
      case FrameworkType.cordova:
        return 'Cordova';
      default:
        return fw.displayName;
    }
  }
}
