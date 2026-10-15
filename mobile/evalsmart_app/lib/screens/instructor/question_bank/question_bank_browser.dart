import 'package:flutter/material.dart';

/// Search and selection shared by bank management and the exam bank picker.
class QuestionBankBrowser extends StatefulWidget {
  const QuestionBankBrowser({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.onSelectionChanged,
    this.onDelete,
    this.scrollable = false,
    this.enabled = true,
    this.emptyMessage = 'Question Bank is empty.',
  });

  final List<Map<String, dynamic>> items;
  final Widget Function(Map<String, dynamic>) itemBuilder;
  final ValueChanged<Set<int>>? onSelectionChanged;
  final Future<void> Function(List<int>)? onDelete;
  final bool scrollable;
  final bool enabled;
  final String emptyMessage;

  @override
  State<QuestionBankBrowser> createState() => _QuestionBankBrowserState();
}

class _QuestionBankBrowserState extends State<QuestionBankBrowser> {
  final _search = TextEditingController();
  final _selected = <int>{};
  final _deleted = <int>{};
  bool _busy = false;
  String? _error;

  int? _id(Map<String, dynamic> item) => int.tryParse('${item['id']}');
  bool get _enabled => widget.enabled && !_busy;
  List<Map<String, dynamic>> get _items => widget.items
      .where((item) => _id(item) != null && !_deleted.contains(_id(item)))
      .toList();

  @override
  void didUpdateWidget(covariant QuestionBankBrowser oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selected.retainAll(_items.map(_id).whereType<int>());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _changeSelection(VoidCallback change) {
    setState(change);
    widget.onSelectionChanged?.call(Set<int>.from(_selected));
  }

  Future<void> _deleteSelected() async {
    if (!_enabled || _selected.isEmpty || widget.onDelete == null) return;
    final ids = _selected.toList();
    final selectedItems = _items
        .where((item) => _selected.contains(_id(item)))
        .toList();
    setState(() {
      _busy = true;
      _error = null;
    });
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${ids.length} selected questions?'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This permanently removes the selected questions from the Question Bank, including selections hidden by your current search. Questions already added to exams will remain.',
                ),
                const SizedBox(height: 12),
                ...selectedItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(item['question_text']?.toString() ?? ''),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }
    try {
      await widget.onDelete!(ids);
      if (!mounted) return;
      _changeSelection(() {
        _deleted.addAll(ids);
        _selected.removeAll(ids);
      });
    } catch (e) {
      if (mounted)
        setState(
          () =>
              _error = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), ''),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final items = _items;
    final filtered = items.where((item) {
      final haystack = [
        'question_text',
        'choice_a',
        'choice_b',
        'choice_c',
        'choice_d',
        'topic',
        'source_reference',
        'bloom_label',
        'bloom_level',
        'difficulty_label',
        'difficulty',
      ].map((key) => item[key]?.toString() ?? '').join(' ').toLowerCase();
      return query.split(RegExp(r'\s+')).every(haystack.contains);
    }).toList();
    final visibleIds = filtered.map(_id).whereType<int>().toSet();
    final allSelected =
        visibleIds.isNotEmpty && visibleIds.every(_selected.contains);
    final hidden = _selected.difference(visibleIds).length;
    final list = filtered.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              items.isEmpty
                  ? widget.emptyMessage
                  : 'No questions match your search.',
            ),
          )
        : ListView.builder(
            shrinkWrap: !widget.scrollable,
            physics: widget.scrollable
                ? null
                : const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final item = filtered[index];
              final id = _id(item)!;
              return Row(
                key: ValueKey('bank-row-$id'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    label: 'Select question: ${item['question_text']}',
                    child: Checkbox(
                      key: ValueKey('bank-check-$id'),
                      value: _selected.contains(id),
                      onChanged: !_enabled
                          ? null
                          : (value) => _changeSelection(() {
                              if (value == true) {
                                _selected.add(id);
                              } else {
                                _selected.remove(id);
                              }
                            }),
                    ),
                  ),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: !_enabled,
                      child: widget.itemBuilder(item),
                    ),
                  ),
                ],
              );
            },
          );
    return Column(
      mainAxisSize: widget.scrollable ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          enabled: _enabled,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Search questions',
            hintText: 'Question, topic, choices or Bloom level',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: !_enabled ? null : () => setState(_search.clear),
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${filtered.length} of ${items.length} questions · ${_selected.length} selected'
          '${hidden > 0 ? ' ($hidden outside this search)' : ''}',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton.icon(
              onPressed: !_enabled || visibleIds.isEmpty
                  ? null
                  : () => _changeSelection(() {
                      if (allSelected) {
                        _selected.removeAll(visibleIds);
                      } else {
                        _selected.addAll(visibleIds);
                      }
                    }),
              icon: Icon(allSelected ? Icons.deselect : Icons.select_all),
              label: Text(
                allSelected
                    ? 'Deselect results'
                    : (query.isEmpty ? 'Select All' : 'Select All Results'),
              ),
            ),
            if (_selected.isNotEmpty)
              TextButton(
                onPressed: !_enabled
                    ? null
                    : () => _changeSelection(_selected.clear),
                child: const Text('Clear selection'),
              ),
            if (widget.onDelete != null)
              OutlinedButton.icon(
                onPressed: !_enabled || _selected.isEmpty
                    ? null
                    : _deleteSelected,
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  _busy
                      ? 'Please wait...'
                      : 'Delete Selected (${_selected.length})',
                ),
              ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (widget.scrollable) Expanded(child: list) else list,
      ],
    );
  }
}
