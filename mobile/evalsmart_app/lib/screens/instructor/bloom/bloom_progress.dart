import 'package:flutter/material.dart';

const bloomLevelNames = <String, String>{
  'REMEMBER': 'Remember',
  'UNDERSTAND': 'Understand',
  'APPLY': 'Apply',
  'ANALYZE': 'Analyze',
  'EVALUATE': 'Evaluate',
  'CREATE': 'Create',
};

int _count(dynamic value) => int.tryParse('$value')?.clamp(0, 2147483647) ?? 0;

Map<String, Map<String, int>> bloomCounts(Map<String, dynamic> tracker) {
  final counts = {
    for (final level in bloomLevelNames.keys) level: {'actual': 0, 'target': 0},
  };
  for (final row in (tracker['levels'] as List? ?? const []).whereType<Map>()) {
    final level = '${row['bloom_level']}'.toUpperCase();
    if (counts.containsKey(level)) {
      counts[level] = {
        'actual': _count(row['actual_count']),
        'target': _count(row['target_count']),
      };
    }
  }
  return counts;
}

class BloomProgressPanel extends StatelessWidget {
  final Map<String, dynamic> tracker;
  final bool busy;
  final VoidCallback onEditTargets;
  final VoidCallback onAutoTargets;
  final VoidCallback onRefreshLabels;

  const BloomProgressPanel({
    super.key,
    required this.tracker,
    required this.onEditTargets,
    required this.onAutoTargets,
    required this.onRefreshLabels,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final counts = bloomCounts(tracker);
    final actual = counts.values.fold(0, (sum, row) => sum + row['actual']!);
    final target = counts.values.fold(0, (sum, row) => sum + row['target']!);
    final matched = counts.values.fold(
      0,
      (sum, row) => sum + row['actual']!.clamp(0, row['target']!),
    );
    final remaining = target - matched;
    final complete = target > 0 && remaining == 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bloom question distribution',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 6),
          const Text(
            'Questions = what is already in your exam. Target = your planned number for each level.',
          ),
          const SizedBox(height: 6),
          const Text(
            'Automatic labels are suggestions, not a TOS approval. Review them against your learning objectives.',
            style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: busy || actual == 0 ? null : onAutoTargets,
                icon: const Icon(Icons.auto_fix_high, size: 18),
                label: const Text('Auto-fill targets'),
              ),
              OutlinedButton(
                onPressed: busy ? null : onEditTargets,
                child: const Text('Edit TOS targets'),
              ),
              TextButton.icon(
                onPressed: busy || actual == 0 ? null : onRefreshLabels,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Refresh automatic labels'),
              ),
            ],
          ),
          if (busy) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 550
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 10) / columns;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final entry in counts.entries)
                    SizedBox(
                      width: width,
                      child: _levelCard(entry.key, entry.value),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Existing questions: $actual  •  Planned total: $target',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 7),
          Text(
            target == 0
                ? 'No targets set. Use Auto-fill for these questions, or enter your TOS targets.'
                : complete
                ? 'Targets met. This does not certify the Bloom labels or TOS.'
                : '$remaining more questions needed in the planned levels.',
          ),
          if (target > 0) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: matched / target,
              color: complete
                  ? const Color(0xFF15803D)
                  : const Color(0xFF7A0019),
            ),
          ],
        ],
      ),
    );
  }

  Widget _levelCard(String level, Map<String, int> counts) {
    final actual = counts['actual']!;
    final target = counts['target']!;
    final complete = target > 0 && actual >= target;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: complete ? const Color(0xFFBBE4C9) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bloomLevelNames[level]!,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text('Questions: $actual'),
          Text(target == 0 ? 'Target: not set' : 'Target: $target'),
          if (target > 0) ...[
            const SizedBox(height: 6),
            Text(
              complete ? 'Target met' : '${target - actual} more needed',
              style: TextStyle(
                fontSize: 12,
                color: complete
                    ? const Color(0xFF15803D)
                    : const Color(0xFF7A0019),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BloomTargetsDialog extends StatefulWidget {
  final Map<String, dynamic> tracker;
  final bool useCurrentCounts;
  final Future<void> Function(Map<String, int>) onSave;

  const BloomTargetsDialog({
    super.key,
    required this.tracker,
    required this.onSave,
    this.useCurrentCounts = false,
  });

  @override
  State<BloomTargetsDialog> createState() => _BloomTargetsDialogState();
}

class _BloomTargetsDialogState extends State<BloomTargetsDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, Map<String, int>> _counts;
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _counts = bloomCounts(widget.tracker);
    _controllers = {
      for (final entry in _counts.entries)
        entry.key: TextEditingController(
          text: '${entry.value[widget.useCurrentCounts ? 'actual' : 'target']}',
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave({
        for (final entry in _controllers.entries)
          entry.key: int.parse(entry.value.text.trim()),
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted)
        setState(() {
          _saving = false;
          _error = '$error'.replaceFirst('Exception: ', '');
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final actual = _counts.values.fold(0, (sum, row) => sum + row['actual']!);
    final planned = _controllers.values.fold(
      0,
      (sum, c) => sum + (int.tryParse(c.text) ?? 0),
    );
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Plan Bloom targets'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Auto-fill copies the current question counts. It does not check your TOS or balance the exam. Review the values before saving.',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Existing targets stay unchanged until you press Save Targets.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _saving || actual == 0
                        ? null
                        : () => setState(() {
                            for (final entry in _controllers.entries) {
                              entry.value.text =
                                  '${_counts[entry.key]!['actual']}';
                            }
                          }),
                    icon: const Icon(Icons.auto_fix_high, size: 18),
                    label: const Text('Use current question counts'),
                  ),
                  const SizedBox(height: 8),
                  Text('Existing: $actual  •  Planned: $planned'),
                  const SizedBox(height: 12),
                  for (final entry in _controllers.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        key: ValueKey('bloom-target-${entry.key}'),
                        controller: entry.value,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: bloomLevelNames[entry.key],
                          helperText:
                              '${_counts[entry.key]!['actual']} questions currently in this level',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          final count = int.tryParse(text);
                          return !RegExp(r'^\d+$').hasMatch(text) ||
                                  count == null ||
                                  count > 2147483647
                              ? 'Enter a whole number of 0 or more.'
                              : null;
                        },
                      ),
                    ),
                  if (planned == 0)
                    const Text(
                      'With no targets, Board Exam Practice cannot generate a paper.',
                    ),
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: Colors.red)),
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
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save Targets'),
          ),
        ],
      ),
    );
  }
}
