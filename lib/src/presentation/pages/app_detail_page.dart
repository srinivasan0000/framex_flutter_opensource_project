import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/byte_format.dart';
import '../../domain/framework_type.dart';
import '../../domain/installed_app.dart';
import '../../domain/haptics_utils.dart';
import '../providers/app_providers.dart';
import '../viewmodels/app_detail_viewmodel.dart';
import '../widgets/app_icon.dart';
import '../widgets/responsive_layout.dart';
import 'manifest_viewer_page.dart';
import 'pub_packages_page.dart';

class AppDetailPage extends ConsumerWidget {
  const AppDetailPage({super.key, required this.app});

  final InstalledApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frameworkAsync = ref.watch(frameworkProvider(app));
    final vm = ref.read(appDetailViewModelProvider(app).notifier);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      vm.triggerDeepScan();
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const SizedBox(width: 8),
            Hero(
              tag: 'icon_${app.packageName}',
              child: AppIcon(packageName: app.packageName, size: 36),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    app.appName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    app.packageName,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          HapticsUtils.light();
          _showExportBottomSheet(context, ref);
        },
        child: const Icon(Icons.download),
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          child: ListView(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: 80 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _quickActionButton(
                    context,
                    icon: Icons.play_arrow_outlined,
                    label: 'Open',
                    onPressed: () async {
                      unawaited(HapticsUtils.light());
                      final success = await vm.launchApp();
                      if (!success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cannot launch this application (no launch activity)')),
                        );
                      }
                    },
                  ),
                  _quickActionButton(
                    context,
                    icon: Icons.storefront_outlined,
                    label: 'Store',
                    onPressed: () {
                      unawaited(HapticsUtils.light());
                      unawaited(vm.openPlayStore());
                    },
                  ),
                  _quickActionButton(
                    context,
                    icon: Icons.info_outline,
                    label: 'Info',
                    onPressed: () {
                      unawaited(HapticsUtils.light());
                      unawaited(vm.openAppSettings());
                    },
                  ),
                  _quickActionButton(
                    context,
                    icon: Icons.description_outlined,
                    label: 'Manifest',
                    onPressed: () {
                      unawaited(HapticsUtils.light());
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ManifestViewerPage(
                            packageName: app.packageName,
                            appName: app.appName,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              frameworkAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Detection failed: $e'),
                data: (report) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FrameworkCard(
                      result: report.primary,
                      isPrimary: true,
                      app: app,
                    ),
                    if (report.isHybrid) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Also detected (hybrid app)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      for (final r in report.secondary) ...[
                        _FrameworkCard(
                          result: r,
                          isPrimary: false,
                          app: app,
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SizeSection(app: app),
              _section('Version', [
                Builder(
                  builder: (context) {
                    final verNameColor = context.isDarkMode ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
                    final verCodeColor = context.isDarkMode ? const Color(0xFFC7D2FE) : const Color(0xFF4338CA);
                    return _infoSectionCard(
                      context,
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _infoItem(context, 'Version name', app.versionName.isEmpty ? '—' : app.versionName, valueColor: verNameColor)),
                            _divider(context),
                            Expanded(child: _infoItem(context, 'Version code (build)', '${app.versionCode}', valueColor: verCodeColor)),
                          ],
                        ),
                      ),
                    );
                  }
                ),
              ]),
              _section('Package', [
                Builder(
                  builder: (context) {
                    final typeColor = app.isSystemApp
                        ? (context.isDarkMode ? const Color(0xFFFCA5A5) : const Color(0xFFC53030))
                        : (context.isDarkMode ? const Color(0xFF86EFAC) : const Color(0xFF15803D));
                    final minSdkColor = context.isDarkMode ? const Color(0xFFFDE68A) : const Color(0xFFB45309);
                    final targetSdkColor = context.isDarkMode ? const Color(0xFF99F6E4) : const Color(0xFF0F766E);
                    return _infoSectionCard(
                      context,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              children: [
                                Expanded(child: _infoItem(context, 'Type', app.isSystemApp ? 'System app' : 'User app', valueColor: typeColor)),
                                _divider(context),
                                Expanded(child: _infoItem(context, 'Min SDK', app.minSdk?.toString() ?? '—', valueColor: minSdkColor,
                                  tooltip: app.minSdk != null ? 'Minimum Android version required\nAndroid ${_sdkToAndroidName(app.minSdk!)} (API ${app.minSdk})\nDevices below this version cannot install this app.' : null,
                                )),
                                _divider(context),
                                Expanded(child: _infoItem(context, 'Target SDK', app.targetSdk?.toString() ?? '—', valueColor: targetSdkColor,
                                  tooltip: app.targetSdk != null ? 'Target Android version this app is optimized for\nAndroid ${_sdkToAndroidName(app.targetSdk!)} (API ${app.targetSdk})\nHigher values mean better compatibility with modern Android features.' : null,
                                )),
                              ],
                            ),
                          ),
                          const Divider(height: 24, thickness: 1),
                          _infoItem(
                            context, 
                            'APK path', 
                            app.apkPath,
                            onCopy: () {
                              HapticsUtils.medium();
                              Clipboard.setData(ClipboardData(text: app.apkPath));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('APK path copied to clipboard')),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  }
                ),
              ]),
              _section('Timeline', [
                Builder(
                  builder: (context) {
                    final installedColor = context.isDarkMode ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
                    final updatedColor = context.isDarkMode ? const Color(0xFFD1D5DB) : const Color(0xFF374151);
                    final freshnessColor = context.isDarkMode ? const Color(0xFFE9D5FF) : const Color(0xFF7E22CE);
                    return _infoSectionCard(
                      context,
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _infoItem(context, 'Installed', _fmt(app.firstInstallTime), valueColor: installedColor)),
                            _divider(context),
                            Expanded(child: _infoItem(context, 'Updated', _fmt(app.lastUpdateTime), valueColor: updatedColor)),
                            _divider(context),
                            Expanded(child: _infoItem(context, 'Freshness', _freshness(app), valueColor: freshnessColor)),
                          ],
                        ),
                      ),
                    );
                  }
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  String _freshness(InstalledApp app) {
    final days = app.daysSinceUpdate;
    if (days == null) return '—';
    if (days == 0) return 'Updated today';
    if (days == 1) return 'Updated yesterday';
    if (days < 30) return 'Updated $days days ago';
    if (days < 365) return 'Updated ${(days / 30).floor()} months ago';
    return 'Updated ${(days / 365).floor()} year(s) ago';
  }

  static String _sdkToAndroidName(int sdk) {
    return switch (sdk) {
      <= 4  => '1.x',
      5     => '2.0',
      6     => '2.0.1',
      7     => '2.1',
      8     => '2.2',
      9     => '2.3',
      10    => '2.3.3',
      11    => '3.0',
      12    => '3.1',
      13    => '3.2',
      14    => '4.0',
      15    => '4.0.3',
      16    => '4.1',
      17    => '4.2',
      18    => '4.3',
      19    => '4.4',
      20    => '4.4W',
      21    => '5.0',
      22    => '5.1',
      23    => '6.0 Marshmallow',
      24    => '7.0 Nougat',
      25    => '7.1 Nougat',
      26    => '8.0 Oreo',
      27    => '8.1 Oreo',
      28    => '9 Pie',
      29    => '10',
      30    => '11',
      31    => '12',
      32    => '12L',
      33    => '13',
      34    => '14',
      35    => '15',
      36    => '16',
      _     => 'SDK $sdk',
    };
  }

  Widget _section(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        ...rows,
        const SizedBox(height: 16),
      ],
    );
  }

  String _fmt(DateTime? d) {
    if (d == null) return '—';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Widget _quickActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  void _showExportBottomSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final customUri = ref.watch(customFolderUriProvider);
            final customPathLabel = customUri != null 
                ? Uri.decodeComponent(customUri.split('/').last)
                : 'Downloads/FrameX (Default)';

            return SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Export Options',
                        style: context.theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        leading: const Icon(Icons.download_for_offline_outlined),
                        title: const Text('Extract Base APK'),
                        subtitle: Text(
                          '${app.appName}_v${app.versionName}.apk',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        onTap: () {
                          unawaited(HapticsUtils.light());
                          Navigator.of(context).pop();
                          _performExtraction(context, ref, extractSplits: false, customFolderUri: customUri);
                        },
                      ),
                      ListTile(
                        leading: Icon(
                          Icons.unarchive_outlined,
                          color: app.hasSplits ? null : Colors.grey.shade400,
                        ),
                        title: Text(
                          'Extract App Bundle (Splits)',
                          style: TextStyle(
                            color: app.hasSplits ? null : Colors.grey.shade400,
                          ),
                        ),
                        subtitle: Text(
                          app.hasSplits 
                              ? '${app.appName}_v${app.versionName}.apks (bundles all split APKs)'
                              : 'This app is not a split-APK bundle',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        enabled: app.hasSplits,
                        onTap: () {
                          unawaited(HapticsUtils.light());
                          Navigator.of(context).pop();
                          _performExtraction(context, ref, extractSplits: true, customFolderUri: customUri);
                        },
                      ),
                      const Divider(height: 24),
                      ListTile(
                        leading: const Icon(Icons.share_outlined),
                        title: const Text('Direct Share'),
                        subtitle: const Text('Share base APK directly via share sheet', style: TextStyle(fontSize: 11)),
                        onTap: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);
                          await HapticsUtils.light();
                          navigator.pop();
                          final detailVm = ref.read(appDetailViewModelProvider(app).notifier);
                          await detailVm.shareApk((err) {
                            messenger.showSnackBar(
                              SnackBar(content: Text('Cannot share APK: $err')),
                            );
                          });
                        },
                      ),
                      const Divider(height: 24),
                      ListTile(
                        leading: const Icon(Icons.folder_open_outlined, color: Colors.indigo),
                        title: const Text('Select Export Directory', style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          'Active: $customPathLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: customUri != null
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18, color: Colors.red),
                                tooltip: 'Reset to default',
                                onPressed: () {
                                  unawaited(HapticsUtils.light());
                                  ref.read(customFolderUriProvider.notifier).clearFolder();
                                  Navigator.of(context).pop();
                                },
                              )
                            : null,
                        onTap: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);
                          await HapticsUtils.light();
                          navigator.pop();
                          try {
                            await ref.read(customFolderUriProvider.notifier).selectAndSetFolder();
                          } catch (e) {
                            messenger.showSnackBar(
                              SnackBar(content: Text('Failed to select custom folder: $e')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _performExtraction(
    BuildContext context,
    WidgetRef ref, {
    required bool extractSplits,
    String? customFolderUri,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    

    BuildContext? dialogContext;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          dialogContext = ctx;
          return const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(width: 16),
                    Text('Extracting APK...'),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    final detailVm = ref.read(appDetailViewModelProvider(app).notifier);

    await detailVm.performExtraction(
      extractSplits: extractSplits,
      customFolderUri: customFolderUri,
      onSuccess: (filename, path) {
        if (dialogContext != null && dialogContext!.mounted) {
          Navigator.of(dialogContext!).pop();
        }
        messenger.showSnackBar(
          SnackBar(content: Text('Successfully extracted $filename')),
        );
        if (context.mounted) {
          _showSuccessDialog(context, filename, path);
        }
      },
      onFailure: (error) {
        if (dialogContext != null && dialogContext!.mounted) {
          Navigator.of(dialogContext!).pop();
        }
        messenger.showSnackBar(
          SnackBar(content: Text('Extraction failed: $error')),
        );
      },
    );
  }

  void _showSuccessDialog(BuildContext context, String filename, String path) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.green),
              SizedBox(width: 8),
              Expanded(
                child: Text('Extraction Successful'),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('The APK has been successfully extracted and exported to your storage.'),
              const SizedBox(height: 12),
              const Text('Filename:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(filename, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              const Text('Saved Path:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(path, style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FrameworkCard extends StatelessWidget {
  const _FrameworkCard({
    required this.result,
    required this.isPrimary,
    required this.app,
  });
  final FrameworkResult result;
  final bool isPrimary;
  final InstalledApp app;

  @override
  Widget build(BuildContext context) {
    final needsBgShade = context.isDarkMode && (result.type == FrameworkType.unity || result.type == FrameworkType.unreal);

    final logoWidget = ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        color: needsBgShade ? const Color(0xFFF1F5F9) : null,
        padding: needsBgShade ? const EdgeInsets.all(2) : EdgeInsets.zero,
        child: Image.asset(
          'assets/logos/${result.type.name}.png',
          width: 32,
          height: 32,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: result.type.color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                result.type.displayName.isNotEmpty
                    ? result.type.displayName[0]
                    : '?',
                style: TextStyle(
                  color: result.type.color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        ),
      ),
    );

    final leadingWidget = isPrimary
        ? Hero(
            tag: 'framework_logo_${app.packageName}',
            child: logoWidget,
          )
        : logoWidget;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                leadingWidget,
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    result.type.displayName,
                    style: TextStyle(
                      fontSize: isPrimary ? 18 : 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _showConfidenceTooltip(context, result),
                  child: _SparklineConfidenceChart(
                    confidence: result.confidence,
                    color: result.type.color,
                  ),
                ),
              ],
            ),
            if (result.subInfo != null) ...[
              const SizedBox(height: 8),
              Text(
                result.subInfo!,
                style: context.theme.textTheme.bodyMedium,
              ),
            ],
            if (result.type == FrameworkType.flutter) ...[
              const Divider(height: 24),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PubPackagesPage(
                      packageName: app.packageName,
                      appName: app.appName,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'dart_logo_${app.packageName}',
                        child: Image.asset(
                          'assets/logos/dart.png',
                          width: 18,
                          height: 18,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.code,
                            color: Color(0xFF00B4AB),
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'View Packages',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showConfidenceTooltip(BuildContext context, FrameworkResult result) {
    final pct = (result.confidence * 100).round();
    final String quality;
    final Color qualityColor;
    if (pct >= 90) {
      quality = 'Very High';
      qualityColor = const Color(0xFF059669);
    } else if (pct >= 70) {
      quality = 'High';
      qualityColor = const Color(0xFF0891B2);
    } else if (pct >= 50) {
      quality = 'Medium';
      qualityColor = const Color(0xFFD97706);
    } else {
      quality = 'Low';
      qualityColor = const Color(0xFFDC2626);
    }

    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.analytics_outlined, color: result.type.color, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Detection Confidence', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '$pct%',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: result.type.color),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: qualityColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: qualityColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(quality, style: TextStyle(color: qualityColor, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: result.confidence,
                backgroundColor: context.isDarkMode ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                valueColor: AlwaysStoppedAnimation<Color>(result.type.color),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'How confidence works:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.isDarkMode ? const Color(0xFFA1A1AA) : const Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            _confidenceLegendRow('90–100%', 'Very High — strong fingerprints found', const Color(0xFF059669)),
            _confidenceLegendRow('70–89%', 'High — multiple signals match', const Color(0xFF0891B2)),
            _confidenceLegendRow('50–69%', 'Medium — partial signals detected', const Color(0xFFD97706)),
            _confidenceLegendRow('< 50%',  'Low — weak or ambiguous signals', const Color(0xFFDC2626)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Got it')),
        ],
      ),
    ));
  }

  Widget _confidenceLegendRow(String range, String desc, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8, height: 8,
            margin: const EdgeInsets.only(top: 4, right: 8),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(text: '$range  ', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
                  TextSpan(text: desc, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklineConfidenceChart extends StatelessWidget {
  final double confidence;
  final Color color;

  const _SparklineConfidenceChart({
    required this.confidence,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(80, 6),
      painter: _SparklinePainter(
        confidence: confidence,
        color: color,
        isDark: context.isDarkMode,
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final double confidence;
  final Color color;
  final bool isDark;

  _SparklinePainter({
    required this.confidence,
    required this.color,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint trackPaint = Paint()
      ..color = isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7)
      ..style = PaintingStyle.fill;

    final RRect trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      Radius.circular(h / 2),
    );
    canvas.drawRRect(trackRect, trackPaint);

    if (confidence > 0) {
      final Paint activePaint = Paint()
        ..style = PaintingStyle.fill;

      final Gradient gradient = LinearGradient(
        colors: [
          color,
          color.withValues(alpha: 0.85),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

      final double activeWidth = w * confidence;
      final Rect activeRect = Rect.fromLTWH(0, 0, activeWidth, h);

      activePaint.shader = gradient.createShader(activeRect);

      final RRect activeRRect = RRect.fromRectAndRadius(
        activeRect,
        Radius.circular(h / 2),
      );

      canvas.drawRRect(activeRRect, activePaint);

      final Paint shadowPaint = Paint()
        ..color = color.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0);

      canvas.drawRRect(activeRRect, shadowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.confidence != confidence ||
        oldDelegate.color != color ||
        oldDelegate.isDark != isDark;
  }
}

class _SizeSection extends ConsumerWidget {
  const _SizeSection({required this.app});

  final InstalledApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(usageAccessProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Storage', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        access.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (_, _) => const SizedBox.shrink(),
          data: (granted) => granted
              ? _StorageGrid(app: app)
              : Column(
                  children: [
                    _infoSectionCard(
                      context,
                      _infoItem(context, 'APK download size', bytesToHuman(app.apkSizeBytes)),
                    ),
                    _grantPrompt(context, ref),
                  ],
                ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _grantPrompt(BuildContext context, WidgetRef ref) {
    final cardBg = context.isDarkMode
        ? const Color(0xFF1E1B4B)
        : const Color(0xFFEEF2FF);
    final borderCol = context.isDarkMode
        ? const Color(0xFF3730A3)
        : const Color(0xFFC7D2FE);
    final accentCol = context.isDarkMode
        ? const Color(0xFF818CF8)
        : const Color(0xFF4F46E5);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderCol, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: accentCol, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detailed Storage Info',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: context.isDarkMode ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Grant Usage Access to see the total install size (app + data + cache).',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentCol,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            onPressed: () async {
              unawaited(HapticsUtils.light());
              await ref.read(appRepositoryProvider).openUsageAccessSettings();
              ref.invalidate(usageAccessProvider);
            },
            child: const Text(
              'Grant',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageGrid extends ConsumerWidget {
  const _StorageGrid({required this.app});
  final InstalledApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoAsync = ref.watch(storageInfoProvider(app.packageName));

    final apkColor = context.isDarkMode ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
    final codeColor = context.isDarkMode ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5);
    final dataColor = context.isDarkMode ? const Color(0xFFFDE047) : const Color(0xFFD97706);
    final cacheColor = context.isDarkMode ? const Color(0xFFFDA4AF) : const Color(0xFFE11D48);
    final totalColor = context.isDarkMode ? const Color(0xFF6EE7B7) : const Color(0xFF059669);

    return infoAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (info) {
        if (info == null) {
          return _infoSectionCard(
            context,
            _infoItem(
              context,
              'APK download size',
              bytesToHuman(app.apkSizeBytes),
              valueColor: apkColor,
            ),
          );
        }
        return _infoSectionCard(
          context,
          Column(
            children: [
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _infoItem(
                        context,
                        'APK download size',
                        bytesToHuman(app.apkSizeBytes),
                        valueColor: apkColor,
                        tooltip: 'The compressed size of the APK file on the Play Store or as downloaded. This is what users pay for in mobile data.',
                      ),
                    ),
                    _divider(context),
                    Expanded(
                      child: _infoItem(
                        context,
                        'App code',
                        bytesToHuman(info.appBytes),
                        valueColor: codeColor,
                        tooltip: 'Space used by the app\'s installed code, assets, and libraries on device. Usually larger than the download size after decompression.',
                      ),
                    ),
                    _divider(context),
                    Expanded(
                      child: _infoItem(
                        context,
                        'User data',
                        bytesToHuman(info.dataBytes),
                        valueColor: dataColor,
                        tooltip: 'Data created by the app and stored on your device — accounts, settings, saved files, offline content, etc. Cleared when you clear app data.',
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 24, thickness: 1),
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _infoItem(
                        context,
                        'Cache',
                        bytesToHuman(info.cacheBytes),
                        valueColor: cacheColor,
                        tooltip: 'Temporary files stored to speed up the app. Safe to clear — the app will recreate them as needed.',
                      ),
                    ),
                    _divider(context),
                    Expanded(
                      child: _infoItem(
                        context,
                        'Total install',
                        bytesToHuman(info.totalBytes),
                        valueColor: totalColor,
                        tooltip: 'Total space used on device: App code + User data + Cache. This is the full footprint of the app on your storage.',
                      ),
                    ),
                    _divider(context),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget _infoSectionCard(BuildContext context, Widget child) {
  final cardBg = context.isDarkMode ? const Color(0xFF18181B) : const Color(0xFFF1F5F9);
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}

Widget _infoItem(
  BuildContext context,
  String label,
  String value, {
  Color? valueColor,
  VoidCallback? onCopy,
  String? tooltip,
}) {
  final labelColor = context.isDarkMode ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);
  final defaultValColor = context.isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF0F172A);

  return Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: tooltip != null ? () => _showInfoTooltip(context, label, tooltip) : null,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: labelColor,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                  decoration: tooltip != null ? TextDecoration.underline : null,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: labelColor.withValues(alpha: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? defaultValColor,
              ),
            ),
          ],
        ),
      ),
      if (onCopy != null)
        IconButton(
          icon: const Icon(Icons.copy, size: 16),
          onPressed: onCopy,
          visualDensity: VisualDensity.compact,
          tooltip: 'Copy',
        ),
    ],
  );
}

void _showInfoTooltip(BuildContext context, String title, String message) {
  unawaited(
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        title: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: context.isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF4F46E5)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: context.isDarkMode ? const Color(0xFFA1A1AA) : const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
        ],
      ),
    ));
}

Widget _divider(BuildContext context) {
  return VerticalDivider(
    width: 24,
    thickness: 1,
    color: context.isDarkMode ? const Color(0xFF27272A) : const Color(0xFFE2E8F0),
  );
}
