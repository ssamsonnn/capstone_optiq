import 'package:flutter/material.dart';

class AcademicSectionDraft {
  final String title;
  final String instructions;
  final int startItem;
  final int endItem;

  const AcademicSectionDraft({
    required this.title,
    required this.instructions,
    required this.startItem,
    required this.endItem,
  });
}

class AcademicSectionDialog extends StatefulWidget {
  final String? initialTitle;
  final String? initialInstructions;
  final int? initialStartItem;
  final int? initialEndItem;
  final Future<void> Function(AcademicSectionDraft) onSave;

  const AcademicSectionDialog({
    super.key,
    required this.onSave,
    this.initialTitle,
    this.initialInstructions,
    this.initialStartItem,
    this.initialEndItem,
  });

  bool get editing => initialTitle != null;

  @override
  State<AcademicSectionDialog> createState() => _AcademicSectionDialogState();
}

class _AcademicSectionDialogState extends State<AcademicSectionDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _instructions;
  late final TextEditingController _start;
  late final TextEditingController _end;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialTitle ?? '');
    _instructions = TextEditingController(
      text: widget.initialInstructions ?? '',
    );
    _start = TextEditingController(
      text: widget.initialStartItem?.toString() ?? '',
    );
    _end = TextEditingController(text: widget.initialEndItem?.toString() ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  int? _item(TextEditingController controller) {
    final text = controller.text.trim();
    if (!RegExp(r'^\d+$').hasMatch(text)) return null;
    final value = int.tryParse(text);
    if (value == null || value <= 0 || value > 2147483647) return null;
    return value;
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (_saving || !_form.currentState!.validate()) return;
    final start = _item(_start)!;
    final end = _item(_end)!;
    if (end < start) {
      setState(
        () => _error = 'End item must be equal to or greater than start item.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(
        AcademicSectionDraft(
          title: _title.text.trim(),
          instructions: _instructions.text.trim(),
          startItem: start,
          endItem: end,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = _item(_start);
    final end = _item(_end);
    final itemCount = start != null && end != null && end >= start
        ? end - start + 1
        : null;

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
          widget.editing
              ? 'Edit Section and Item Range'
              : 'Add Section and Item Range',
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The selected item numbers are assigned immediately to this section and the title prints where the section begins.',
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('section-title'),
                    controller: _title,
                    enabled: !_saving,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      labelText: 'Section name',
                      hintText: 'Example: Mathematics',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Enter a section name.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _numberField(
                          key: const ValueKey('section-start'),
                          controller: _start,
                          label: 'Start item',
                          hint: '11',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _numberField(
                          key: const ValueKey('section-end'),
                          controller: _end,
                          label: 'End item',
                          hint: '20',
                        ),
                      ),
                    ],
                  ),
                  if (itemCount != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Items $start–$end • $itemCount question${itemCount == 1 ? '' : 's'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('section-instructions'),
                    controller: _instructions,
                    enabled: !_saving,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Instructions (optional)',
                      hintText: 'Example: Solve each item carefully.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'A range cannot overlap another section. Missing or duplicate question numbers are rejected instead of being partially assigned.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(
              _saving
                  ? 'Saving...'
                  : widget.editing
                  ? 'Save Section'
                  : 'Add Section',
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      enabled: !_saving,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() => _error = null),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      validator: (_) => _item(controller) == null
          ? 'Enter a whole number of 1 or more.'
          : null,
    );
  }
}
