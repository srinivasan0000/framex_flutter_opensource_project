import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/pub_packages.dart';
import '../../domain/haptics_utils.dart';
import '../providers/app_providers.dart';
import '../viewmodels/pub_packages_viewmodel.dart';
import '../widgets/app_icon.dart';
import '../widgets/responsive_layout.dart';

class PubPackagesPage extends ConsumerStatefulWidget {
  const PubPackagesPage({
    super.key,
    required this.packageName,
    required this.appName,
  });

  final String packageName;
  final String appName;

  @override
  ConsumerState<PubPackagesPage> createState() => _PubPackagesPageState();
}

class _PubPackagesPageState extends ConsumerState<PubPackagesPage> {
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resultAsync = ref.watch(pubPackagesProvider(widget.packageName));
    final state = ref.watch(pubPackagesViewModelProvider(widget.packageName));
    final vm = ref.read(
      pubPackagesViewModelProvider(widget.packageName).notifier,
    );

    int totalCount = 0;
    int filteredCount = 0;
    resultAsync.whenData((result) {
      if (result != null) {
        totalCount = result.packages.length;
        final filtered = state.searchQuery.isEmpty
            ? result.packages
            : result.packages
                  .where(
                    (p) => p.toLowerCase().contains(
                      state.searchQuery.toLowerCase(),
                    ),
                  )
                  .toList();
        filteredCount = filtered.length;
      }
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: state.isSearching ? null : 0,
        title: state.isSearching
            ? TextField(
                focusNode: _searchFocusNode,
                decoration: const InputDecoration(
                  hintText: 'Filter packages…',
                  border: InputBorder.none,
                ),
                style: const TextStyle(fontSize: 16),
                onChanged: vm.setSearchQuery,
              )
            : Row(
                children: [
                  const SizedBox(width: 8),
                  Hero(
                    tag: 'icon_${widget.packageName}',
                    child: AppIcon(packageName: widget.packageName, size: 32),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.appName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          state.searchQuery.isNotEmpty
                              ? '$filteredCount of $totalCount packages'
                              : '$totalCount packages detected',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          if (state.isSearching)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                HapticsUtils.light();
                vm.setSearching(false);
              },
            )
          else ...[
            if (totalCount > 0)
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  HapticsUtils.light();
                  vm.setSearching(true);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _searchFocusNode.requestFocus();
                  });
                },
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Hero(
                tag: 'dart_logo_${widget.packageName}',
                child: const DartLogoAnimation(),
              ),
            ),
          ],
        ],
      ),
      body: ResponsiveLayout(
        child: resultAsync.when(
          loading: () => const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Scanning binary for packages…',
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(height: 4),
                Text(
                  'This may take a few seconds for large apps',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Colors.red.shade300,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to extract packages',
                    style: context.theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('$e', style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ),
          data: (result) {
            if (result == null || result.packages.isEmpty) {
              return _buildEmptyState(context);
            }
            return _buildPackageList(context, result, state, vm);
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: context.isDarkMode
                  ? const Color(0xFF52525B)
                  : const Color(0xFFA1A1AA),
            ),
            const SizedBox(height: 16),
            Text(
              'No packages found',
              style: context.theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This app may use code obfuscation or the binary '
              'format is not supported for package extraction.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.isDarkMode
                    ? const Color(0xFF71717A)
                    : const Color(0xFF94A3B8),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageList(
    BuildContext context,
    PubPackagesResult result,
    PubPackagesState state,
    PubPackagesViewModel vm,
  ) {
    final filtered = state.searchQuery.isEmpty
        ? result.packages
        : result.packages
              .where(
                (p) =>
                    p.toLowerCase().contains(state.searchQuery.toLowerCase()),
              )
              .toList();

    final importsMap = <String, List<String>>{};
    for (final raw in result.rawImports) {
      final afterColon = raw.replaceFirst('package:', '');
      final slashIdx = afterColon.indexOf('/');
      if (slashIdx > 0) {
        final name = afterColon.substring(0, slashIdx);
        importsMap.putIfAbsent(name, () => []).add(raw);
      }
    }

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          'No matching packages',
          style: TextStyle(
            color: context.isDarkMode
                ? const Color(0xFF71717A)
                : const Color(0xFF94A3B8),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: ListView.separated(
        itemCount: filtered.length,
        padding: EdgeInsets.only(
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
        ),
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final pkg = filtered[index];
          final imports = importsMap[pkg] ?? [];
          final isExpanded = state.expandedPackages.contains(pkg);
          return _PackageCard(
            packageName: pkg,
            imports: imports,
            isExpanded: isExpanded,
            onToggleExpand: () => vm.toggleExpandPackage(pkg),
            onViewPubDev: () {
              HapticsUtils.light();
              ref
                  .read(appRepositoryProvider)
                  .launchUrl('https://pub.dev/packages/$pkg');
            },
          );
        },
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({
    required this.packageName,
    required this.imports,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onViewPubDev,
  });

  final String packageName;
  final List<String> imports;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onViewPubDev;

  bool get _isFlutterSdk =>
      packageName == 'flutter' ||
      packageName.startsWith('flutter_') ||
      _dartSdkPackages.contains(packageName);

  static const _dartSdkPackages = {
    'dart',
    'async',
    'collection',
    'convert',
    'core',
    'io',
    'isolate',
    'math',
    'typed_data',
    'meta',
    'sky_engine',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: Image.asset(
            'assets/logos/dart.png',
            width: 36,
            height: 36,
            errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.code, color: Color(0xFF00B4AB), size: 36),
          ),
          title: Text(
            packageName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          subtitle: imports.isNotEmpty
              ? Text(
                  '${imports.length} import${imports.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.isDarkMode
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF475569),
                  ),
                )
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isFlutterSdk)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF02569B).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'SDK',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF02569B),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              if (!_isFlutterSdk)
                IconButton(
                  icon: Icon(
                    Icons.open_in_new,
                    size: 18,
                    color: context.isDarkMode
                        ? const Color(0xFF71717A)
                        : const Color(0xFF94A3B8),
                  ),
                  tooltip: 'View on pub.dev',
                  visualDensity: VisualDensity.compact,
                  onPressed: onViewPubDev,
                ),
              if (imports.isNotEmpty)
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: context.isDarkMode
                      ? const Color(0xFF52525B)
                      : const Color(0xFFA1A1AA),
                ),
            ],
          ),
          onTap: imports.isNotEmpty ? onToggleExpand : null,
        ),
        if (isExpanded && imports.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.isDarkMode
                    ? const Color(0xFF09090B)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: context.isDarkMode
                      ? const Color(0xFF27272A)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final imp in imports)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Text(
                        imp,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: context.isDarkMode
                              ? const Color(0xFFA1A1AA)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class DartLogoAnimation extends StatefulWidget {
  const DartLogoAnimation({super.key});

  @override
  State<DartLogoAnimation> createState() => _DartLogoAnimationState();
}

class _DartLogoAnimationState extends State<DartLogoAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.9,
      end: 1.1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _animation,
      child: Image.asset(
        'assets/logos/dart.png',
        width: 24,
        height: 24,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.code, color: Color(0xFF00B4AB), size: 24),
      ),
    );
  }
}
