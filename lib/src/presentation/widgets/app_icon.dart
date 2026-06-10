import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../providers/app_providers.dart';

class AppIcon extends ConsumerWidget {
  const AppIcon({super.key, required this.packageName, this.size = 40});

  final String packageName;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(appIconProvider(packageName));
    return SizedBox(
      width: size,
      height: size,
      child: async.maybeWhen(
        data: (bytes) => bytes == null
            ? _fallback(context)
            : Image.memory(bytes, width: size, height: size),
        orElse: () => _fallback(context),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    return Icon(
      Icons.android,
      size: size * 0.8,
      color: context.colors.outline,
    );
  }
}
