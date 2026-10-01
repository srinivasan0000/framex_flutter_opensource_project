import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/app_repository.dart';
import '../../domain/byte_format.dart';
import '../../domain/framework_type.dart';
import '../../domain/installed_app.dart';
import '../../domain/url_constants.dart';
import '../../domain/haptics_utils.dart';
import '../providers/app_providers.dart';
import '../viewmodels/app_list_viewmodel.dart';
import '../widgets/app_icon.dart';
import '../widgets/framework_badge.dart';
import '../widgets/framex_logo.dart';
import '../widgets/stardust_logo.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/feedback_bottom_sheet.dart';
import 'app_detail_page.dart';

class AppListPage extends ConsumerStatefulWidget {
  const AppListPage({super.key});

  @override
  ConsumerState<AppListPage> createState() => _AppListPageState();
}

class _AppListPageState extends ConsumerState<AppListPage> with WidgetsBindingObserver {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptUsageAccess();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(usageAccessProvider);
    }
  }

  Future<void> _checkAndPromptUsageAccess() async {
    final vm = ref.read(appListViewModelProvider.notifier);
    await vm.checkAndPromptUsageAccess(_showUsageAccessDialog);
  }

  void _showUsageAccessDialog() {
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.security, color: context.colors.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Usage Access Required'),
              ),
            ],
          ),
        content: const Text(
          'This app is completely offline, so it is safe to grant this permission. '
          'Usage stats permission is required to calculate the full install size breakdown '
          '(app code, user data, and cache) for each application.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(appListViewModelProvider.notifier).skipUsageAccessPrompt();
              Navigator.of(context).pop();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colors.primary,
              foregroundColor: context.colors.onPrimary,
            ),
            onPressed: () async {
              Navigator.of(context).pop();
              await ref.read(appListViewModelProvider.notifier).grantUsageAccess();
            },
            child: const Text('Grant Permission'),
          ),
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appListViewModelProvider);
    final vm = ref.read(appListViewModelProvider.notifier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;

        if (state.isSearching) {
          vm.setSearching(false);
          _searchController.clear();
          return;
        }

        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (ctx) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.exit_to_app_rounded,
                      color: Colors.redAccent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Exit FrameX?',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: Text(
                'Are you sure you want to exit?',
                style: TextStyle(
                  color: ctx.isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              actions: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Stay'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Exit'),
                ),
              ],
            );
          },
        );

        if (shouldExit == true) {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        drawer: const _NavigationDrawer(),
        appBar: AppBar(
          leadingWidth: state.isSearching ? null : 48.0,
          titleSpacing: 8.0,
          leading: state.isSearching
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    HapticsUtils.light();
                    vm.setSearching(false);
                    _searchController.clear();
                  },
                )
              : Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu),
                    onPressed: () {
                      HapticsUtils.light();
                      Scaffold.of(context).openDrawer();
                    },
                  ),
                ),
          title: state.isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: TextStyle(
                    color: context.theme.appBarTheme.foregroundColor,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search apps or packages...',
                    border: InputBorder.none,
                    hintStyle: TextStyle(
                      color: context.theme.appBarTheme.foregroundColor?.withValues(alpha: 0.6),
                    ),
                  ),
                  onChanged: vm.setSearchQuery,
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FrameXLogo(
                      size: 24,
                      isDark: context.isDarkMode,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'FrameX',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
          actions: state.isSearching
              ? [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        HapticsUtils.light();
                        _searchController.clear();
                        vm.clearSearch();
                      },
                    ),
                ]
              : [
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () {
                      HapticsUtils.light();
                      vm.setSearching(true);
                    },
                  ),
                  IconButton(
                    icon: _SystemAppsIcon(enabled: state.includeSystem),
                    tooltip: state.includeSystem ? 'Hide system apps' : 'Show system apps',
                    onPressed: () {
                      HapticsUtils.light();
                      vm.toggleIncludeSystem();
                    },
                  ),
                  PopupMenuButton<Object>(
                    icon: Icon(
                      state.frameworkFilter != null ? Icons.filter_alt : Icons.filter_alt_outlined,
                      color: state.frameworkFilter != null ? context.colors.primary : null,
                    ),
                    tooltip: 'Filter by Framework',
                    initialValue: state.frameworkFilter ?? #all,
                    onSelected: (v) {
                      if (v == #all) {
                        vm.setFrameworkFilter(null);
                      } else if (v is FrameworkType) {
                        vm.setFrameworkFilter(v);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem<Object>(
                        value: #all,
                        child: Row(
                          children: [
                            Icon(
                              Icons.apps_rounded,
                              size: 20,
                              color: context.theme.iconTheme.color?.withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 12),
                            const Text('All Frameworks'),
                          ],
                        ),
                      ),
                      ...FrameworkType.values
                          .where((f) => f != FrameworkType.unknown)
                          .map((fw) => PopupMenuItem<Object>(
                                value: fw,
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: Container(
                                        color: (context.isDarkMode && (fw == FrameworkType.unity || fw == FrameworkType.unreal))
                                            ? const Color(0xFFF1F5F9)
                                            : null,
                                        padding: (context.isDarkMode && (fw == FrameworkType.unity || fw == FrameworkType.unreal))
                                            ? const EdgeInsets.all(2)
                                            : EdgeInsets.zero,
                                        child: Image.asset(
                                          'assets/logos/${fw.name}.png',
                                          width: 20,
                                          height: 20,
                                          errorBuilder: (context, error, stackTrace) {
                                            return Container(
                                              width: 20,
                                              height: 20,
                                              decoration: BoxDecoration(
                                                color: fw.color.withValues(alpha: 0.1),
                                                shape: BoxShape.circle,
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                fw.displayName.isNotEmpty ? fw.displayName[0] : '?',
                                                style: TextStyle(
                                                  color: fw.color,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(fw.displayName),
                                  ],
                                ),
                              )),
                    ],
                  ),
                  PopupMenuButton<AppSort>(
                    icon: const Icon(Icons.sort),
                    tooltip: 'Sort',
                    initialValue: state.sort,
                    onSelected: vm.setSort,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: AppSort.name, child: Text('Name (A–Z)')),
                      PopupMenuItem(
                        value: AppSort.sizeDesc,
                        child: Text('Size (largest)'),
                      ),
                      PopupMenuItem(
                        value: AppSort.sizeAsc,
                        child: Text('Size (smallest)'),
                      ),
                      PopupMenuItem(
                        value: AppSort.recentUpdate,
                        child: Text('Recently updated'),
                      ),
                    ],
                  ),
                ],
        ),
        body: ResponsiveLayout(
          child: Column(
            children: [
              const _PreloadProgressBar(),
              const _AppCountHeader(),
              Expanded(
                child: state.filteredApps.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Failed to load apps:\n$e',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  data: (apps) => apps.isEmpty
                      ? const Center(child: Text('No apps found'))
                      : _AppList(apps: apps),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppCountHeader extends ConsumerWidget {
  const _AppCountHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appListViewModelProvider);
    final isFiltered = state.frameworkFilter != null || state.searchQuery.trim().isNotEmpty;

    final rawAppsAsync = ref.watch(installedAppsProvider(state.includeSystem));
    final totalCount = rawAppsAsync.value?.length ?? 0;

    return state.filteredApps.when(
      data: (apps) {
        final filteredCount = apps.length;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: context.theme.scaffoldBackgroundColor,
            border: Border(
              bottom: BorderSide(
                color: context.theme.dividerTheme.color ?? context.colors.outline,
                width: 1,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isFiltered
                    ? 'Found $filteredCount of $totalCount installed apps'
                    : '$totalCount installed apps',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                ),
              ),
              if (state.frameworkFilter != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: state.frameworkFilter!.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: state.frameworkFilter!.color.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: state.frameworkFilter!.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        state.frameworkFilter!.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: state.frameworkFilter!.color,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _AppList extends StatelessWidget {
  const _AppList({required this.apps});

  final List<InstalledApp> apps;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: apps.length,
      padding: EdgeInsets.only(
        bottom: 16 + MediaQuery.paddingOf(context).bottom,
      ),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final app = apps[index];
        return ListTile(
          leading: Hero(
            tag: 'icon_${app.packageName}',
            child: AppIcon(packageName: app.packageName),
          ),
          title: Text(
            app.appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.packageName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: context.isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${app.versionName.isNotEmpty ? 'v${app.versionName}' : 'v?'}  ·  ${bytesToHuman(app.apkSizeBytes)}',
                style: TextStyle(
                  fontSize: 12,
                  color: context.isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                ),
              ),
            ],
          ),
          trailing: FrameworkBadge(app: app),
          isThreeLine: false,
          onTap: () {
            unawaited(HapticsUtils.selection());
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => AppDetailPage(app: app)),
            );
          },
        );
      },
    );
  }
}

class _PreloadProgressBar extends ConsumerWidget {
  const _PreloadProgressBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preloadState = ref.watch(frameworkPreloaderProvider);
    if (!preloadState.isRunning || preloadState.totalCount == 0) {
      return const SizedBox.shrink();
    }

    final progress = preloadState.scannedCount / preloadState.totalCount;
    return Column(
      children: [
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.indigo.shade50,
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.indigo),
          minHeight: 3,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Analyzing apps in background...',
                style: context.theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${preloadState.scannedCount} / ${preloadState.totalCount}',
                style: context.theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavigationDrawer extends ConsumerWidget {
  const _NavigationDrawer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(appRepositoryProvider);

    return Drawer(
      width: 270.0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(0),
          bottomRight: Radius.circular(0),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: context.theme.dividerTheme.color ?? context.theme.dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FrameXLogo(
                              size: 32,
                              isDark: context.isDarkMode,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'FrameX',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: context.isDarkMode ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Framework Detector & APK Extractor',
                          style: context.theme.textTheme.bodySmall?.copyWith(
                            color: context.isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      context.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                      color: context.isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF09090B),
                    ),
                    onPressed: () {
                      HapticsUtils.light();
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(context.isDarkMode ? ThemeMode.light : ThemeMode.dark);
                    },
                    tooltip: 'Toggle Theme',
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: const Text('Supported Frameworks'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      _showSupportedFrameworks(context);
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.code),
                    title: const Text('Opensource'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      repo.launchUrl(UrlConstants.framexGitHub);
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.star_outline),
                    title: const Text('Rate This App'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      repo.launchUrl(UrlConstants.framexPlayStore);
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.share_outlined),
                    title: const Text('Share with Friends'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      repo.shareText(
                        'Identify the build framework of any Android app with FrameX! '
                        'Built by Stardust: ${UrlConstants.framexPlayStore}',
                        title: 'Share FrameX',
                      );
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.feedback_outlined),
                    title: const Text('Send Feedback'),
                    onTap: () {
                      unawaited(HapticsUtils.light());
                      Navigator.of(context).pop();
                      unawaited(
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => FeedbackBottomSheet(repo: repo),
                        ),
                      );
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.people_outline, color: Color(0xFFB58A3D)),
                    title: const Text('Contributors'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      _showContributors(context, repo);
                    },
                  ),
                  const Divider(),
                  _DrawerListTile(
                    leading: const Icon(Icons.help_outline),
                    title: const Text('About Us'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      repo.launchUrl(UrlConstants.aboutUs);
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.gavel_outlined),
                    title: const Text('Terms & Conditions'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      repo.launchUrl(UrlConstants.termsOfService);
                    },
                  ),
                  _DrawerListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Privacy Policy'),
                    onTap: () {
                      HapticsUtils.light();
                      Navigator.of(context).pop();
                      repo.launchUrl(UrlConstants.privacyPolicy);
                    },
                  ),
                  const Divider(),
                  _TryOtherAppsTile(repo: repo),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 12,
                left: 16,
                right: 16,
                top: 8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: (context.isDarkMode ? const Color(0xFF27272A) : const Color(0xFFE4E4E7)),
                      ),
                    ),
                    child: Text(
                      'FrameX v1.0.0',
                      style: TextStyle(
                        color: context.isDarkMode ? const Color(0xFF71717A) : const Color(0xFF52525B),
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Text(
                    'opensource',
                    style: TextStyle(
                      color: context.isDarkMode ? const Color(0xFF52525B) : const Color(0xFF71717A),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'built by ',
                        style: TextStyle(
                          color: context.isDarkMode ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                          fontSize: 10,
                          letterSpacing: 0.3,
                        ),
                      ),
                      StardustBranding(
                        logoSize: 12,
                        textSize: 10,
                        spacing: 4,
                        isDark: context.isDarkMode,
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

  void _showSupportedFrameworks(BuildContext context) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) {
        final frameworks = FrameworkType.values
            .where((f) => f != FrameworkType.unknown)
            .toList();

        return AlertDialog(
          title: const Text('Supported Frameworks'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: frameworks.length,
              separatorBuilder: (_, _) => const Divider(height: 8),
              itemBuilder: (context, index) {
                final fw = frameworks[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: (context.isDarkMode && (fw == FrameworkType.unity || fw == FrameworkType.unreal))
                              ? const Color(0xFFF1F5F9)
                              : fw.color.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: Image.asset(
                          'assets/logos/${fw.name}.png',
                          width: 24,
                          height: 24,
                          errorBuilder: (context, error, stackTrace) {
                            return Text(
                              fw.displayName[0],
                              style: TextStyle(
                                color: fw.color,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          fw.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: fw.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    ));
  }

  void _showContributors(BuildContext context, AppRepository repo) {
    const contributors = <_Contributor>[
      _Contributor(
        name: 'Srinivasan Ragupathy',
        role: 'Creator',
        linkedinUrl: UrlConstants.developerLinkedIn,
        supportUrl: UrlConstants.developerBuyMeCoffee,
      ),
    ];

    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            title: Row(
              children: [
                FrameXLogo(size: 24, isDark: context.isDarkMode),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Contributors'),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(context).size.width * 0.9,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.6,
                ),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'FrameX is a community-driven open source project. Thanks to everyone who has contributed code, design, or ideas!',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: context.isDarkMode ? const Color(0xFFD4D4D8) : const Color(0xFF3F3F46),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...contributors.map((c) => _ContributorItem(contributor: c, repo: repo)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  unawaited(HapticsUtils.light());
                  Navigator.of(context).pop();
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TryOtherAppsTile extends StatelessWidget {
  const _TryOtherAppsTile({required this.repo});
  final AppRepository repo;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Icon(Icons.apps, color: Color(0xFFB58A3D), size: 20),
              SizedBox(width: 12),
              Text(
                'Try Our Other Apps',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.0,
            children: [

              _appIconCard(
                context: context,
                logoAsset: 'assets/my_app_logo/InstaSkyLogo.webp',
                storeUrl: UrlConstants.instaSkyPlayStore,
              ),

              _appIconCard(
                context: context,
                logoAsset: 'assets/my_app_logo/stellaris_logo.png',
                storeUrl: UrlConstants.stellarisPlayStore,
                bgColor: Colors.black,
              ),

              _appIconCard(
                context: context,
                logoAsset: 'assets/my_app_logo/periodic_table_logo.png',
                storeUrl: UrlConstants.periodicTablePlayStore,
                bgColor: const Color.fromARGB(255, 29, 31, 39),
              ),

              _appIconCard(
                context: context,
                iconData: Icons.more_horiz,
                storeUrl: UrlConstants.developerPlayStore,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _appIconCard({
    required BuildContext context,
    String? logoAsset,
    IconData? iconData,
    required String storeUrl,
    Color? bgColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        color: bgColor ?? (context.isDarkMode ? const Color(0xFF18181B) : const Color(0xFFF1F5F9)),
        child: InkWell(
          onTap: () {
            unawaited(HapticsUtils.light());
            Navigator.of(context).pop();
            repo.launchUrl(storeUrl);
          },
          child: logoAsset != null
              ? Image.asset(
                  logoAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.android,
                    size: 24,
                    color: Colors.green,
                  ),
                )
              : Icon(
                  iconData,
                  size: 24,
                  color: context.isDarkMode ? Colors.white70 : Colors.black87,
                ),
        ),
      ),
    );
  }
}

class _Contributor {
  final String name;
  final String role;
  final String? websiteUrl;
  final String? linkedinUrl;
  final String? supportUrl;
  final String? email;
  final String? githubUrl;

  const _Contributor({
    required this.name,
    required this.role,
    this.websiteUrl, // ignore: unused_element_parameter
    this.linkedinUrl,
    this.supportUrl,
    this.email, // ignore: unused_element_parameter
    this.githubUrl, // ignore: unused_element_parameter
  });
}

class _ContributorItem extends StatelessWidget {
  final _Contributor contributor;
  final AppRepository repo;

  const _ContributorItem({
    required this.contributor,
    required this.repo,
  });

  @override
  Widget build(BuildContext context) {
    Color roleColor;
    switch (contributor.role.toLowerCase()) {
      case 'creator':
        roleColor = const Color(0xFFB58A3D);
        break;
      case 'maintainer':
        roleColor = const Color(0xFF0EA5E9);
        break;
      default:
        roleColor = Colors.grey;
    }

    final initial = contributor.name.isNotEmpty ? contributor.name[0].toUpperCase() : 'C';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.isDarkMode ? const Color(0xFF18181B) : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.isDarkMode ? const Color(0xFF27272A) : const Color(0xFFE5E7EB),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: roleColor.withValues(alpha: 0.12),
            child: Text(
              initial,
              style: TextStyle(
                color: roleColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  contributor.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  contributor.role,
                  style: TextStyle(
                    color: roleColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (contributor.websiteUrl != null)
                _LinkIconButton(
                  icon: Icons.language,
                  tooltip: 'Website',
                  onTap: () {
                    HapticsUtils.light();
                    repo.launchUrl(contributor.websiteUrl!);
                  },
                ),
              if (contributor.githubUrl != null)
                _LinkIconButton(
                  icon: Icons.code,
                  tooltip: 'GitHub',
                  onTap: () {
                    HapticsUtils.light();
                    repo.launchUrl(contributor.githubUrl!);
                  },
                ),
              if (contributor.linkedinUrl != null)
                _LinkIconButton(
                  icon: Icons.link,
                  tooltip: 'LinkedIn',
                  onTap: () {
                    HapticsUtils.light();
                    repo.launchUrl(contributor.linkedinUrl!);
                  },
                ),
              if (contributor.supportUrl != null)
                _LinkIconButton(
                  icon: Icons.coffee,
                  tooltip: 'Support',
                  onTap: () {
                    HapticsUtils.light();
                    repo.launchUrl(contributor.supportUrl!);
                  },
                ),
              if (contributor.email != null)
                _LinkIconButton(
                  icon: Icons.email,
                  tooltip: 'Email',
                  onTap: () {
                    HapticsUtils.light();
                    repo.launchUrl('mailto:${contributor.email!}');
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinkIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _LinkIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              border: Border.all(
                color: context.isDarkMode ? const Color(0xFF27272A) : const Color(0xFFE5E7EB),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 16,
              color: context.isDarkMode ? Colors.white70 : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

class _SystemAppsIcon extends StatelessWidget {
  final bool enabled;

  const _SystemAppsIcon({required this.enabled});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(
          Icons.android,
          size: 24,
          color: enabled
              ? context.colors.primary
              : context.theme.iconTheme.color?.withValues(alpha: 0.5) ?? Colors.grey,
        ),
        if (!enabled)
          Positioned.fill(
            child: CustomPaint(
              painter: _SlashPainter(
                color: context.colors.error.withValues(alpha: 0.7),
              ),
            ),
          ),
      ],
    );
  }
}

class _SlashPainter extends CustomPainter {
  final Color color;

  _SlashPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.2, size.height * 0.2),
      Offset(size.width * 0.8, size.height * 0.8),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SlashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _DrawerListTile extends StatelessWidget {
  final Widget leading;
  final Widget title;
  final VoidCallback onTap;

  const _DrawerListTile({
    required this.leading,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.75,
      child: ListTile(
        leading: leading,
        title: title,
        onTap: onTap,
      ),
    );
  }
}
