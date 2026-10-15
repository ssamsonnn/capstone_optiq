import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class QuestionBankTxtImport {
  const QuestionBankTxtImport({
    required this.file,
    required this.usageType,
    required this.difficulty,
    required this.topic,
    required this.sourceReference,
  });

  final PlatformFile file;
  final String usageType;
  final String difficulty;
  final String topic;
  final String sourceReference;
}

class QuestionBankImportDialog extends StatefulWidget {
  const QuestionBankImportDialog({
    super.key,
    required this.onImport,
    this.pickFile,
  });

  final Future<Map<String, dynamic>> Function(QuestionBankTxtImport) onImport;
  final Future<PlatformFile?> Function()? pickFile;

  @override
  State<QuestionBankImportDialog> createState() =>
      _QuestionBankImportDialogState();
}

class _QuestionBankImportDialogState extends State<QuestionBankImportDialog> {
  final _topic = TextEditingController();
  final _source = TextEditingController();
  PlatformFile? _file;
  String _usage = 'BOTH';
  String _difficulty = 'MEDIUM';
  String? _error;
  bool _busy = false;
  bool _picking = false;

  @override
  void dispose() {
    _topic.dispose();
    _source.dispose();
    super.dispose();
  }

  Future<void> _chooseFile() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final picker = widget.pickFile;
      final PlatformFile? file;
      if (picker != null) {
        file = await picker();
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['txt'],
          allowMultiple: false,
          withData: true,
        );
        file = result == null || result.files.isEmpty
            ? null
            : result.files.single;
      }
      if (!mounted || file == null) return;
      if (!file.name.toLowerCase().endsWith('.txt')) {
        throw Exception('Choose a .txt file.');
      }
      if (file.size > 2 * 1024 * 1024 ||
          (file.bytes?.length ?? 0) > 2 * 1024 * 1024) {
        throw Exception('The TXT file must be 2 MB or smaller.');
      }
      if (file.bytes == null || file.bytes!.isEmpty) {
        throw Exception(
          'This file is empty or could not be read. Choose it again.',
        );
      }
      setState(() => _file = file);
    } catch (e) {
      if (mounted)
        setState(() {
          _file = null;
          _error = _message(e);
        });
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String _message(Object error) =>
      error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');

  Future<void> _import() async {
    if (_busy || _file == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onImport(
        QuestionBankTxtImport(
          file: _file!,
          usageType: _usage,
          difficulty: _difficulty,
          topic: _topic.text.trim(),
          sourceReference: _source.text.trim(),
        ),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted)
        setState(() {
          _busy = false;
          _error = _message(e);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = _busy || _picking;
    return PopScope(
      canPop: !disabled,
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: const Text('Upload TXT to Question Bank'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Add many questions to this subject at once. Existing questions are kept; identical questions are skipped.',
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: disabled ? null : _chooseFile,
                  icon: const Icon(Icons.description_outlined),
                  label: Text(
                    _picking ? 'Opening files...' : 'Choose TXT file',
                  ),
                ),
                if (_file != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_file!.name, key: const Key('selected-file')),
                  ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _usage,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Use for all imported questions',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'BOTH', child: Text('Both')),
                    DropdownMenuItem(
                      value: 'REGULAR',
                      child: Text('Regular Exam'),
                    ),
                    DropdownMenuItem(
                      value: 'BOARD_PRACTICE',
                      child: Text('Board Exam Practice'),
                    ),
                  ],
                  onChanged: disabled
                      ? null
                      : (v) => setState(() => _usage = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _difficulty,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Difficulty for all imported questions',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'EASY', child: Text('Easy')),
                    DropdownMenuItem(value: 'MEDIUM', child: Text('Medium')),
                    DropdownMenuItem(value: 'HARD', child: Text('Hard')),
                  ],
                  onChanged: disabled
                      ? null
                      : (v) => setState(() => _difficulty = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _topic,
                  enabled: !disabled,
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Topic / Board Area (optional)',
                  ),
                ),
                TextField(
                  controller: _source,
                  enabled: !disabled,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Source / Reference (optional)',
                  ),
                ),
                const Text(
                  'These settings apply to the whole file. You can edit each question afterward. Bloom levels are suggested automatically; review them after importing.',
                ),
                const SizedBox(height: 12),
                const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('TXT format and example'),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        '1. What does CPU stand for?\nA. Central Processing Unit\nB. Computer Power Utility\nC. Central Program User\nD. Control Processing Utility\nAnswer: A\n\n2. Next question...\nA. Choice A\nB. Choice B\nC. Choice C\nD. Choice D\nAnswer: B\n\nUse unique item numbers, A-D choices and one Answer per item. UTF-8 TXT, up to 1,000 questions and 2 MB. If any item is invalid, nothing is imported.',
                      ),
                    ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      key: const Key('import-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: disabled ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: disabled || _file == null ? null : _import,
            child: Text(_busy ? 'Importing...' : 'Import Questions'),
          ),
        ],
      ),
    );
  }
}
