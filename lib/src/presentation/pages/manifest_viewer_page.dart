import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/manifest_summary.dart';
import '../../domain/haptics_utils.dart';
import '../providers/app_providers.dart';
import '../viewmodels/manifest_viewmodel.dart';
import '../widgets/responsive_layout.dart';

class ManifestViewerPage extends ConsumerWidget {
  const ManifestViewerPage({
    super.key,
    required this.packageName,
    required this.appName,
  });

  final String packageName;
  final String appName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(manifestSummaryProvider(packageName));
    final xmlAsync = ref.watch(manifestXmlProvider(packageName));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Manifest · $appName'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Summary'),
              Tab(text: 'Raw XML'),
            ],
          ),
        ),
        body: ResponsiveLayout(
          child: TabBarView(
            children: [
              summaryAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Failed: $e')),
                data: (summary) => summary == null
                    ? const Center(child: Text('Manifest unavailable'))
                    : _SummaryView(summary: summary, packageName: packageName),
              ),
              xmlAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Failed: $e')),
                data: (xml) => (xml == null || xml.isEmpty)
                    ? const Center(child: Text('Manifest unavailable'))
                    : _RawXmlView(xml: xml, packageName: packageName),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryView extends ConsumerWidget {
  const _SummaryView({required this.summary, required this.packageName});

  final ManifestSummary summary;
  final String packageName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(manifestViewModelProvider(packageName));
    final vm = ref.read(manifestViewModelProvider(packageName).notifier);

    List<String> filterList(List<String> list) {
      if (state.summaryQuery.isEmpty) return list;
      return list.where((item) => item.toLowerCase().contains(state.summaryQuery.toLowerCase())).toList();
    }

    final filteredPermissions = filterList(summary.permissions);
    final filteredActivities = filterList(summary.activities);
    final filteredServices = filterList(summary.services);
    final filteredReceivers = filterList(summary.receivers);
    final filteredProviders = filterList(summary.providers);

    final metadataList = summary.metadata.entries
        .map((e) => '${e.key} = ${e.value}')
        .toList();
    final filteredMetadata = filterList(metadataList);

    if (state.summaryQuery.isNotEmpty) {
      if (filteredPermissions.isNotEmpty) vm.forceExpandSection('Permissions');
      if (filteredActivities.isNotEmpty) vm.forceExpandSection('Activities');
      if (filteredServices.isNotEmpty) vm.forceExpandSection('Services');
      if (filteredReceivers.isNotEmpty) vm.forceExpandSection('Receivers');
      if (filteredProviders.isNotEmpty) vm.forceExpandSection('Providers');
      if (filteredMetadata.isNotEmpty) vm.forceExpandSection('Metadata');
    }

    return Column(
      children: [

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, size: 20),
              hintText: 'Search components, permissions...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: vm.setSummaryQuery,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [

              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: context.isDarkMode ? const Color(0xFF18181B) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _identityRow(
                      context,
                      'Package',
                      summary.packageName,
                      onCopy: () => _copyToClipboard(context, summary.packageName, 'Package name copied'),
                    ),
                    if (summary.sharedUserId != null) ...[
                      const Divider(height: 20, thickness: 1),
                      _identityRow(
                        context,
                        'Shared user ID',
                        summary.sharedUserId!,
                        onCopy: () => _copyToClipboard(context, summary.sharedUserId!, 'Shared user ID copied'),
                      ),
                    ],
                    if (summary.signingSha256 != null) ...[
                      const Divider(height: 20, thickness: 1),
                      _identityRow(
                        context,
                        'Signing SHA-256',
                        summary.signingSha256!,
                        onCopy: () => _copyToClipboard(context, summary.signingSha256!, 'SHA-256 copied'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _expandablePanel(
                context,
                title: 'Permissions',
                icon: Icons.security,
                items: filteredPermissions,
                totalCount: summary.permissions.length,
                isExpanded: state.expandedSections.contains('Permissions'),
                onToggle: () => vm.toggleExpandSection('Permissions'),
                builder: (item) {
                  final parts = item.split('.');
                  final name = parts.last;
                  final prefix = parts.take(parts.length - 1).join('.');
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 14,
                          color: context.isDarkMode ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SelectableText.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: prefix.isNotEmpty ? '$prefix.' : '',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: context.isDarkMode ? const Color(0xFF71717A) : const Color(0xFF64748B),
                                  ),
                                ),
                                TextSpan(
                                  text: name,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              _expandablePanel(
                context,
                title: 'Activities',
                icon: Icons.window_outlined,
                items: filteredActivities,
                totalCount: summary.activities.length,
                isExpanded: state.expandedSections.contains('Activities'),
                onToggle: () => vm.toggleExpandSection('Activities'),
                builder: (item) => _boldItemFormat(context, item),
              ),

              _expandablePanel(
                context,
                title: 'Services',
                icon: Icons.miscellaneous_services_outlined,
                items: filteredServices,
                totalCount: summary.services.length,
                isExpanded: state.expandedSections.contains('Services'),
                onToggle: () => vm.toggleExpandSection('Services'),
                builder: (item) => _boldItemFormat(context, item),
              ),

              _expandablePanel(
                context,
                title: 'Receivers',
                icon: Icons.settings_input_antenna_outlined,
                items: filteredReceivers,
                totalCount: summary.receivers.length,
                isExpanded: state.expandedSections.contains('Receivers'),
                onToggle: () => vm.toggleExpandSection('Receivers'),
                builder: (item) => _boldItemFormat(context, item),
              ),

              _expandablePanel(
                context,
                title: 'Providers',
                icon: Icons.storage_outlined,
                items: filteredProviders,
                totalCount: summary.providers.length,
                isExpanded: state.expandedSections.contains('Providers'),
                onToggle: () => vm.toggleExpandSection('Providers'),
                builder: (item) => _boldItemFormat(context, item),
              ),

              _expandablePanel(
                context,
                title: 'Metadata',
                icon: Icons.info_outline,
                items: filteredMetadata,
                totalCount: summary.metadata.length,
                isExpanded: state.expandedSections.contains('Metadata'),
                onToggle: () => vm.toggleExpandSection('Metadata'),
                builder: (item) {
                  final idx = item.indexOf(' = ');
                  final key = idx != -1 ? item.substring(0, idx) : item;
                  final val = idx != -1 ? item.substring(idx + 3) : '';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          key,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF0F172A),
                          ),
                        ),
                        if (val.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: SelectableText(
                              val,
                              style: TextStyle(
                                fontSize: 12,
                                color: context.isDarkMode ? const Color(0xFFA1A1AA) : const Color(0xFF475569),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _boldItemFormat(BuildContext context, String item) {
    final parts = item.split('.');
    final name = parts.last;
    final prefix = parts.take(parts.length - 1).join('.');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: SelectableText.rich(
        TextSpan(
          children: [
            TextSpan(
              text: prefix.isNotEmpty ? '$prefix.' : '',
              style: TextStyle(
                fontSize: 12.5,
                color: context.isDarkMode ? const Color(0xFF71717A) : const Color(0xFF64748B),
              ),
            ),
            TextSpan(
              text: name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: context.isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _identityRow(BuildContext context, String label, String value, {required VoidCallback onCopy}) {
    final labelColor = context.isDarkMode ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);
    final valueColor = context.isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF0F172A);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 10, color: labelColor, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              SelectableText(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 16),
          onPressed: onCopy,
          visualDensity: VisualDensity.compact,
          tooltip: 'Copy',
        ),
      ],
    );
  }

  Widget _expandablePanel(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<String> items,
    required int totalCount,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget Function(String) builder,
  }) {
    if (totalCount == 0) return const SizedBox.shrink();
    final cardBg = context.isDarkMode ? const Color(0xFF18181B) : const Color(0xFFF1F5F9);
    final headerColor = context.isDarkMode ? const Color(0xFFE2E8F0) : const Color(0xFF334155);

    return Card(
      elevation: 0,
      color: cardBg,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          ListTile(
            leading: Icon(icon, color: context.isDarkMode ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8)),
            title: Text(
              '$title ($totalCount)',
              style: TextStyle(fontWeight: FontWeight.bold, color: headerColor),
            ),
            trailing: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
            onTap: onToggle,
          ),
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: items.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('No matches found', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: items.map((item) => builder(item)).toList(),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text, String snackBarMsg) {
    HapticsUtils.medium();
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackBarMsg)),
    );
  }
}

class _RawXmlView extends ConsumerStatefulWidget {
  const _RawXmlView({required this.xml, required this.packageName});

  final String xml;
  final String packageName;

  @override
  ConsumerState<_RawXmlView> createState() => _RawXmlViewState();
}

class _RawXmlViewState extends ConsumerState<_RawXmlView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  static final RegExp _xmlRegex = RegExp(
    r"""(<!--.*?-->)|(</?[a-zA-Z0-9_\-\:]+)|([a-zA-Z0-9_\-\:]+\s*=)|("[^"]*"|'[^']*')|(\/?>)""",
    multiLine: true,
    dotAll: true,
  );

  List<TextSpan> _highlightLine(String line, bool isDark) {
    final spans = <TextSpan>[];

    final commentColor = isDark ? const Color(0xFF71717A) : const Color(0xFF6B7280);
    final tagColor = isDark ? const Color(0xFFF43F5E) : const Color(0xFFD01740);
    final attrColor = isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A);
    final valColor = isDark ? const Color(0xFF34D399) : const Color(0xFF047857);
    final bracketColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);
    final textColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A);

    int lastIndex = 0;
    for (final match in _xmlRegex.allMatches(line)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: line.substring(lastIndex, match.start), style: TextStyle(color: textColor)));
      }

      final matchedText = match.group(0)!;
      if (match.group(1) != null) {
        spans.add(TextSpan(text: matchedText, style: TextStyle(color: commentColor, fontStyle: FontStyle.italic)));
      } else if (match.group(2) != null) {
        spans.add(TextSpan(text: matchedText, style: TextStyle(color: tagColor, fontWeight: FontWeight.w600)));
      } else if (match.group(3) != null) {
        spans.add(TextSpan(text: matchedText, style: TextStyle(color: attrColor)));
      } else if (match.group(4) != null) {
        spans.add(TextSpan(text: matchedText, style: TextStyle(color: valColor)));
      } else if (match.group(5) != null) {
        spans.add(TextSpan(text: matchedText, style: TextStyle(color: bracketColor)));
      }

      lastIndex = match.end;
    }

    if (lastIndex < line.length) {
      spans.add(TextSpan(text: line.substring(lastIndex), style: TextStyle(color: textColor)));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(manifestViewModelProvider(widget.packageName));
    final vm = ref.read(manifestViewModelProvider(widget.packageName).notifier);

    final lines = widget.xml.split('\n');
    final filteredIndices = <int>[];
    for (int i = 0; i < lines.length; i++) {
      if (state.xmlQuery.isEmpty || lines[i].toLowerCase().contains(state.xmlQuery.toLowerCase())) {
        filteredIndices.add(i);
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 20),
                    hintText: 'Filter XML lines...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: vm.setXmlQuery,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Copy complete XML',
                icon: const Icon(Icons.copy),
                onPressed: () {
                  HapticsUtils.medium();
                  Clipboard.setData(ClipboardData(text: widget.xml));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Manifest XML copied to clipboard')),
                  );
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: context.isDarkMode ? const Color(0xFF09090B) : const Color(0xFFF8FAFC),
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: filteredIndices.length,
              itemBuilder: (context, index) {
                final originalIndex = filteredIndices[index];
                final lineText = lines[originalIndex];

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5, horizontal: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '${originalIndex + 1}',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            color: context.isDarkMode ? const Color(0xFF3F3F46) : const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SelectableText.rich(
                          TextSpan(
                            children: _highlightLine(lineText, context.isDarkMode),
                          ),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
