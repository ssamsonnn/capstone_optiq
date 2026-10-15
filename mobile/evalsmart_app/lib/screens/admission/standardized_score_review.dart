import 'package:flutter/material.dart';

import 'package:evalsmart_app/services/auth_service.dart';
import 'package:evalsmart_app/theme/app_theme.dart';

class StandardizedScoreReviewScreen extends StatefulWidget {
  final String token;
  final int examId;
  final int scheduleId;
  final int applicantId;
  final List<Map<String, dynamic>> pages;

  const StandardizedScoreReviewScreen({
    super.key,
    required this.token,
    required this.examId,
    required this.scheduleId,
    required this.applicantId,
    required this.pages,
  });

  @override
  State<StandardizedScoreReviewScreen> createState() =>
      _StandardizedScoreReviewScreenState();
}

class _StandardizedScoreReviewScreenState
    extends State<StandardizedScoreReviewScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;

  Map<String, dynamic>? _preview;
  Map<String, dynamic>? _savedResult;

  final Map<String, TextEditingController> _percentileControllers = {};
  final Map<String, TextEditingController> _stanineControllers = {};

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  @override
  void dispose() {
    for (final controller in _percentileControllers.values) {
      controller.dispose();
    }
    for (final controller in _stanineControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPreview() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await AuthService.previewStandardizedAdmissionScore(
        widget.token,
        examId: widget.examId,
        scheduleId: widget.scheduleId,
        applicantId: widget.applicantId,
        pages: widget.pages,
      );

      if (!mounted) return;

      final existingMetrics = <String, Map<String, dynamic>>{};
      for (final raw in (data['existing_metrics'] as List?) ?? const []) {
        if (raw is! Map) continue;
        final metric = Map<String, dynamic>.from(raw);
        final title = metric['section_title']?.toString() ?? '';
        if (title.isNotEmpty) existingMetrics[title] = metric;
      }

      for (final raw in (data['section_scores'] as List?) ?? const []) {
        if (raw is! Map) continue;
        final section = Map<String, dynamic>.from(raw);
        final title = section['section_title']?.toString() ?? '';
        if (title.isEmpty) continue;

        final old = existingMetrics[title];
        _percentileControllers.putIfAbsent(
          title,
          () => TextEditingController(
            text: old?['percentile']?.toString() ?? '',
          ),
        );
        _stanineControllers.putIfAbsent(
          title,
          () => TextEditingController(
            text: old?['stanine']?.toString() ?? '',
          ),
        );
      }

      setState(() {
        _preview = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _cleanError(e);
      });
    }
  }

  List<Map<String, dynamic>> get _sections {
    final source = (_preview?['section_scores'] as List?) ?? const [];
    return source
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  double? get _stanineAverage {
    if (_sections.isEmpty) return null;

    final values = <int>[];
    for (final section in _sections) {
      final title = section['section_title']?.toString() ?? '';
      final value = int.tryParse(_stanineControllers[title]?.text.trim() ?? '');
      if (value == null || value < 1 || value > 9) return null;
      values.add(value);
    }

    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  int? get _overallStanine {
    final average = _stanineAverage;
    if (average == null) return null;
    final rounded = double.parse(average.toStringAsFixed(2)).round();
    return rounded.clamp(1, 9).toInt();
  }

  Future<void> _saveResult() async {
    final metrics = <Map<String, dynamic>>[];

    for (final section in _sections) {
      final title = section['section_title']?.toString() ?? '';
      final percentile = int.tryParse(
        _percentileControllers[title]?.text.trim() ?? '',
      );
      final stanine = int.tryParse(
        _stanineControllers[title]?.text.trim() ?? '',
      );

      if (percentile == null || percentile < 1 || percentile > 99) {
        _showMessage(
          'Enter a percentile from 1 to 99 for $title.',
          isError: true,
        );
        return;
      }

      if (stanine == null || stanine < 1 || stanine > 9) {
        _showMessage(
          'Enter a stanine from 1 to 9 for $title.',
          isError: true,
        );
        return;
      }

      metrics.add({
        'section_title': title,
        'percentile': percentile,
        'stanine': stanine,
      });
    }

    setState(() => _saving = true);

    try {
      final response = await AuthService.saveStandardizedAdmissionResult(
        widget.token,
        examId: widget.examId,
        scheduleId: widget.scheduleId,
        applicantId: widget.applicantId,
        pages: widget.pages,
        metrics: metrics,
      );

      if (!mounted) return;
      setState(() {
        _saving = false;
        _savedResult = response['result'] is Map
            ? Map<String, dynamic>.from(response['result'] as Map)
            : null;
      });

      _showMessage(
        response['message']?.toString() ?? 'Admission result saved.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(_cleanError(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        title: const Text(
          'Standardized Score Review',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 44,
              color: Color(0xFFB42318),
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Unable to calculate score.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadPreview,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final applicant = _preview?['applicant'] is Map
        ? Map<String, dynamic>.from(_preview!['applicant'] as Map)
        : <String, dynamic>{};

    final average = _stanineAverage;
    final overall = _overallStanine;
    final reviewCount = _toInt(_preview?['review_count']) ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_preview?['is_test_key'] == true) ...[
            const MaterialBanner(
              content: Text('TEST-ONLY ANSWER KEY: These scores and entered norms are for scanner testing, not official admission decisions.'),
              leading: Icon(Icons.science_outlined),
              actions: [SizedBox.shrink()],
            ),
            const SizedBox(height: 12),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  applicant['name']?.toString() ?? 'Applicant',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                if (_preview?['program'] is Map) ...[
                  const SizedBox(height: 5),
                  Text(
                    '${(_preview!['program'] as Map)['code'] ?? ''} - ${(_preview!['program'] as Map)['name'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    _summaryText(
                      'Raw Score',
                      '${_preview?['score'] ?? 0}/${_preview?['total_items'] ?? 0}',
                    ),
                    _summaryText(
                      'Raw %',
                      '${_preview?['percentage'] ?? 0}%',
                    ),
                    _summaryText(
                      'Blank',
                      '${_preview?['blank_count'] ?? 0}',
                    ),
                    _summaryText(
                      'Review',
                      '$reviewCount',
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (reviewCount > 0) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFDBA74)),
              ),
              child: const Text(
                'There are UNCLEAR or MULTIPLE marks. Rescan the affected page before saving the final result.',
                style: TextStyle(color: Color(0xFF9A3412)),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Section Scores',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          ..._sections.map(_buildSectionCard),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Stanine',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  average == null
                      ? 'Complete all ${_sections.length} required section stanines.'
                      : '${average.toStringAsFixed(2)} average → Stanine $overall',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: average == null
                        ? AppColors.textGray
                        : AppColors.adminPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Overall stanine = average of the section stanines, rounded to the nearest whole stanine.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
          if (_savedResult != null) ...[
            const SizedBox(height: 14),
            _buildSavedResultCard(),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving || reviewCount > 0 ? null : _saveResult,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save Final Result'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(Map<String, dynamic> section) {
    final title = section['section_title']?.toString() ?? 'Section';
    final percentileController = _percentileControllers[title]!;
    final stanineController = _stanineControllers[title]!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                _summaryText(
                  'Raw Score',
                  '${section['raw_score'] ?? 0}/${section['total_items'] ?? 0}',
                ),
                _summaryText(
                  'Raw %',
                  '${section['percentage'] ?? 0}%',
                ),
                _summaryText(
                  'Blank',
                  '${section['blank_count'] ?? 0}',
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 520;
                final percentileField = TextField(
                  controller: percentileController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Percentile Rank (1-99)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                );
                final stanineField = TextField(
                  controller: stanineController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stanine (1-9)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                );

                if (narrow) {
                  return Column(
                    children: [
                      percentileField,
                      const SizedBox(height: 10),
                      stanineField,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: percentileField),
                    const SizedBox(width: 12),
                    Expanded(child: stanineField),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedResultCard() {
    final details = _savedResult?['qualification_details'] is Map
        ? Map<String, dynamic>.from(
            _savedResult!['qualification_details'] as Map,
          )
        : <String, dynamic>{};
    final status = _savedResult?['qualification_status']?.toString() ?? 'PENDING';
    final required = details['required_stanine'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: status == 'QUALIFIED'
            ? const Color(0xFFECFDF3)
            : status == 'NOT_QUALIFIED'
                ? const Color(0xFFFEF2F2)
                : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Qualification: $status',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Overall Stanine: ${_savedResult?['overall_stanine'] ?? '-'}'
            '${required == null ? '' : ' • Required: $required'}',
          ),
          if (details['reason'] != null) ...[
            const SizedBox(height: 4),
            Text(
              details['reason'].toString(),
              style: const TextStyle(fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryText(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textGray,
        ),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFC5C1CD)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? const Color(0xFFB42318) : const Color(0xFF166534),
        ),
      );
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
