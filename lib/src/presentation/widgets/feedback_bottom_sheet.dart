import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/app_repository.dart';
import '../../domain/haptics_utils.dart';
import '../../domain/url_constants.dart';

class FeedbackBottomSheet extends StatefulWidget {
  final AppRepository repo;

  const FeedbackBottomSheet({
    super.key,
    required this.repo,
  });

  @override
  State<FeedbackBottomSheet> createState() => _FeedbackBottomSheetState();
}

class _FeedbackBottomSheetState extends State<FeedbackBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  String _type = 'Suggestion';

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;

    final subject = '[$_type] ${_subjectCtrl.text.trim()} — FrameX Feedback';
    final body =
        'Type: $_type\n'
        'Subject: ${_subjectCtrl.text.trim()}\n'
        '---\n\n'
        '${_bodyCtrl.text.trim()}';

    final uri = Uri(
      scheme: 'mailto',
      path: UrlConstants.supportEmail,
      query: _encodeQuery({'subject': subject, 'body': body}),
    );

    Navigator.pop(context);
    await HapticsUtils.medium();

    try {
      await widget.repo.launchUrl(uri.toString());
    } catch (_) {}
  }

  String _encodeQuery(Map<String, String> params) {
    return params.entries
        .map(
          (e) =>
              '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}',
        )
        .join('&');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final accent = context.colors.primary;
    final text = isDark ? const Color(0xFFF4F4F5) : const Color(0xFF0F172A);
    final labelColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF64748B);
    final bg = context.colors.surface;
    final inputFill = isDark
        ? const Color(0xFF27272A)
        : const Color(0xFFF1F5F9);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(
            color: context.colors.outline,
            width: 1,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Send Feedback',
                    style: TextStyle(
                      color: text,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                initialValue: _type,
                dropdownColor: bg,
                style: TextStyle(color: text, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Feedback Type',
                  labelStyle: TextStyle(color: labelColor, fontSize: 13),
                  filled: true,
                  fillColor: inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                items: [
                  'Suggestion',
                  'Bug Report',
                  'Feature Request',
                ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) {
                  HapticsUtils.selection();
                  setState(() => _type = v!);
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _subjectCtrl,
                style: TextStyle(color: text, fontSize: 14),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please enter a subject' : null,
                decoration: InputDecoration(
                  labelText: 'Subject',
                  labelStyle: TextStyle(color: labelColor, fontSize: 13),
                  filled: true,
                  fillColor: inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _bodyCtrl,
                style: TextStyle(color: text, fontSize: 14),
                maxLines: 4,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter a description'
                    : null,
                decoration: InputDecoration(
                  labelText: 'Description',
                  labelStyle: TextStyle(color: labelColor, fontSize: 13),
                  filled: true,
                  fillColor: inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _send,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Send Feedback',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
