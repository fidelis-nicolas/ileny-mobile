import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/recruitment_repository.dart';
import 'recruitment_widgets.dart';

enum HiringFieldType { text, longText, integer, decimal, choice, date, time }

class HiringField {
  const HiringField(
    this.name,
    this.label, {
    this.type = HiringFieldType.text,
    this.required = true,
    this.options = const {},
    this.maxLength,
    this.minimum,
    this.maximum,
  });

  final String name;
  final String label;
  final HiringFieldType type;
  final bool required;
  final Map<String, String> options;
  final int? maxLength;
  final num? minimum;
  final num? maximum;
}

class HiringFormScreen extends StatefulWidget {
  const HiringFormScreen({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    this.values = const {},
    this.action = 'Save',
    this.info,
    this.extra,
  });

  final String title;
  final List<HiringField> fields;
  final Future<void> Function(RecruitmentJson values) onSubmit;
  final RecruitmentJson values;
  final String action;
  final Widget? info;
  final Widget Function(RecruitmentJson values)? extra;

  @override
  State<HiringFormScreen> createState() => _HiringFormScreenState();
}

class _HiringFormScreenState extends State<HiringFormScreen> {
  final _form = GlobalKey<FormState>();
  final _dates = <String, DateTime>{};
  late final _values = RecruitmentJson.of(widget.values);

  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      if (field.type != HiringFieldType.date &&
          field.type != HiringFieldType.time) {
        continue;
      }
      final date = DateTime.tryParse(
        _values[field.name]?.toString() ?? '',
      )?.toLocal();
      if (date != null) _dates[field.name] = date;
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    await widget.onSubmit(_values);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.info != null) ...[
                widget.info!,
                const SizedBox(height: 16),
              ],
              for (final field in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildField(field),
                ),
              if (widget.extra != null) ...[
                widget.extra!(_values),
                const SizedBox(height: 14),
              ],
              HiringAction(widget.action, _submit, primary: true),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildField(HiringField field) {
    final initial = _values[field.name]?.toString();
    final decoration = InputDecoration(
      labelText: field.label,
      alignLabelWithHint: true,
    );
    if (field.type == HiringFieldType.choice) {
      return DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: field.options.containsKey(initial) ? initial : null,
        decoration: decoration,
        items: [
          if (!field.required)
            const DropdownMenuItem(value: '', child: Text('None')),
          for (final entry in field.options.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        validator: field.required ? hiringRequired : null,
        onChanged: (_) {},
        onSaved: (value) => _values[field.name] = value == '' ? null : value,
      );
    }
    if (field.type == HiringFieldType.date ||
        field.type == HiringFieldType.time) {
      final includeTime = field.type == HiringFieldType.time;
      return FormField<DateTime>(
        initialValue: _dates[field.name],
        validator: (value) =>
            field.required && value == null ? 'Choose a date.' : null,
        onSaved: (value) => _values[field.name] = value == null
            ? null
            : includeTime
            ? value.toUtc().toIso8601String()
            : DateFormat('yyyy-MM-dd').format(value),
        builder: (state) => OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            state.value == null
                ? field.label
                : '${field.label} · ${hiringDate(state.value!.toIso8601String(), time: includeTime)}',
          ),
          onPressed: () async {
            final chosen = await pickHiringDate(
              context,
              current: state.value,
              time: includeTime,
            );
            if (chosen != null && state.mounted) state.didChange(chosen);
          },
          style: state.hasError
              ? OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                )
              : null,
        ),
      );
    }
    final integer = field.type == HiringFieldType.integer;
    final decimal = field.type == HiringFieldType.decimal;
    final multiline = field.type == HiringFieldType.longText;
    return TextFormField(
      initialValue: initial,
      decoration: decoration,
      maxLength: field.maxLength,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? 6 : 1,
      keyboardType: integer || decimal
          ? TextInputType.numberWithOptions(decimal: decimal)
          : multiline
          ? TextInputType.multiline
          : TextInputType.text,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return field.required ? 'Enter a value.' : null;
        if (integer || decimal) {
          final number = integer ? int.tryParse(text) : double.tryParse(text);
          if (number == null || !number.isFinite) {
            return 'Enter a valid number.';
          }
          if ((field.minimum != null && number < field.minimum!) ||
              (field.maximum != null && number > field.maximum!)) {
            return 'Enter a number in the allowed range.';
          }
        }
        return null;
      },
      onSaved: (value) {
        final text = value?.trim() ?? '';
        _values[field.name] = text.isEmpty && !field.required
            ? null
            : integer
            ? int.parse(text)
            : decimal
            ? double.parse(text)
            : text;
      },
    );
  }
}

Map<String, String> hiringDirectory(
  List<RecruitmentJson> rows, {
  String? exclude,
}) => {
  for (final row in rows)
    if (row.id != exclude) row.id: row.text('label'),
};

Map<String, String> hiringChoices(List<String> values) => {
  for (final value in values) value: hiringLabel(value),
};

Future<bool?> openHiringForm(BuildContext context, HiringFormScreen form) =>
    Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => form));

Future<String?> readHiringNote(
  BuildContext context,
  String title,
  String label,
) async {
  final result = await Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) => _HiringNoteScreen(title: title, label: label),
    ),
  );
  return result;
}

class _HiringNoteScreen extends StatefulWidget {
  const _HiringNoteScreen({required this.title, required this.label});
  final String title;
  final String label;

  @override
  State<_HiringNoteScreen> createState() => _HiringNoteScreenState();
}

class _HiringNoteScreenState extends State<_HiringNoteScreen> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _note,
              decoration: InputDecoration(labelText: widget.label),
              minLines: 3,
              maxLines: 6,
              maxLength: 1000,
              validator: hiringRequired,
            ),
            FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  Navigator.pop(context, _note.text.trim());
                }
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    ),
  );
}
