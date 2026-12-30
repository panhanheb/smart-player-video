import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../tokens.dart';
import 'app_sheet.dart';

/// Asks for one link per quality. HD is required.
Future<Map<String, String>?> showUrlSheet(BuildContext context, Strings s) =>
    showAppSheet<Map<String, String>>(context, builder: (_) => _UrlSheet(s));

class _UrlSheet extends StatefulWidget {
  const _UrlSheet(this.strings);
  final Strings strings;

  @override
  State<_UrlSheet> createState() => _UrlSheetState();
}

class _UrlSheetState extends State<_UrlSheet> {
  final _fields = {
    for (final label in const ['HD', '2K', '4K'])
      label: TextEditingController(),
  };
  Set<String> _invalid = const {};

  void _submit() {
    final links = <String, String>{};
    final invalid = <String>{};
    for (final field in _fields.entries) {
      final value = field.value.text.trim();
      if (value.isEmpty && field.key != 'HD') continue;
      final uri = Uri.tryParse(value);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        invalid.add(field.key);
      } else {
        links[field.key] = value;
      }
    }
    if (invalid.isEmpty) {
      Navigator.pop(context, links);
    } else {
      setState(() => _invalid = invalid);
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return Padding(
      // Stay above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetTitle(s.openVideo),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.urlHint, style: AppText.body),
                    for (final field in _fields.entries) ...[
                      const SizedBox(height: 14),
                      _field(field.key, field.value, s),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(s.cancel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _submit,
                            child: Text(s.open),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String quality, TextEditingController controller, Strings s) =>
      TextField(
        controller: controller,
        autofocus: quality == 'HD',
        keyboardType: TextInputType.url,
        autocorrect: false,
        enableSuggestions: false,
        style: AppText.item,
        decoration: InputDecoration(
          labelText: quality == 'HD'
              ? s.videoUrl
              : '${s.videoUrl} $quality (${s.optional})',
          filled: true,
          fillColor: AppColors.surfaceHigh,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
            borderSide: BorderSide.none,
          ),
          errorText: _invalid.contains(quality) ? s.invalidUrl : null,
          errorMaxLines: 3,
        ),
        onSubmitted: (_) => _submit(),
      );
}
