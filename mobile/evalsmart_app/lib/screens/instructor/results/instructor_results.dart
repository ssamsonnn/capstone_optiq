part of '../instructor_dashboard.dart';

extension _InstructorResultsActions on _InstructorDashboardState {
  Future<void> _loadAcademicResultsForSubject(int subjectId) async {
    if (_isLoadingAcademicResults) return;

    setState(() {
      _isLoadingAcademicResults = true;
      _academicResultsError = null;
    });

    try {
      final results = await InstructorService.getAcademicResults(
        token: widget.token,
        subjectId: subjectId,
      );

      if (!mounted) return;

      setState(() {
        _academicResults = results;
        _isLoadingAcademicResults = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingAcademicResults = false;
        _academicResultsError = _cleanError(e);
      });
    }
  }

  Widget _buildAcademicResults(Map<String, dynamic> subject) {
    const primaryBlue = AdminColors.adminPrimary;
    const softBlue = AdminColors.adminPrimarySoft;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    final subjectId = _toInt(subject['id']);
    final grouped = <int, List<Map<String, dynamic>>>{};

    for (final result in _academicResults) {
      final testId = _toInt(result['test']);
      if (testId == null) continue;
      grouped.putIfAbsent(testId, () => <Map<String, dynamic>>[]).add(result);
    }

    final percentages = _academicResults.map((result) {
      final score = _resultInt(result['score']);
      final total = _resultInt(result['total_items']);
      return total <= 0 ? 0.0 : (score / total) * 100.0;
    }).toList();

    final overallAverage = percentages.isEmpty
        ? 0.0
        : percentages.reduce((a, b) => a + b) / percentages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: softBlue,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.analytics_outlined,
                color: primaryBlue,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Results & Analytics',
                    style: TextStyle(
                      color: darkText,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Confirmed OMR results, class performance, Bloom performance, and item analysis.',
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: subjectId == null || _isLoadingAcademicResults
                  ? null
                  : () => _loadAcademicResultsForSubject(subjectId),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryBlue,
                side: const BorderSide(color: border),
                backgroundColor: AdminColors.adminSurface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Refresh'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (!_isLoadingAcademicResults &&
            _academicResultsError == null &&
            _academicResults.isNotEmpty) ...[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _resultsOverviewCard(
                title: 'Recorded Results',
                value: '${_academicResults.length}',
                icon: Icons.fact_check_outlined,
              ),
              _resultsOverviewCard(
                title: 'Tests with Results',
                value: '${grouped.length}',
                icon: Icons.assignment_outlined,
              ),
              _resultsOverviewCard(
                title: 'Overall Average',
                value: '${overallAverage.toStringAsFixed(1)}%',
                icon: Icons.query_stats_rounded,
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],
        if (_isLoadingAcademicResults)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 42),
            child: Center(
              child: CircularProgressIndicator(color: primaryBlue),
            ),
          )
        else if (_academicResultsError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AdminColors.adminSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: AppColors.error,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  _academicResultsError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
            ),
          )
        else if (_academicResults.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 38,
            ),
            decoration: BoxDecoration(
              color: AdminColors.adminSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.fact_check_outlined,
                  color: AdminColors.adminTextMuted,
                  size: 34,
                ),
                SizedBox(height: 9),
                Text(
                  'No recorded scores yet',
                  style: TextStyle(
                    color: darkText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Confirmed OMR scans will appear here automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: mutedText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          )
        else
          ...grouped.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _testResultsGroupCard(
                testId: entry.key,
                results: entry.value,
              ),
            ),
          ),
      ],
    );
  }

  Widget _resultsOverviewCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    const primaryBlue = AdminColors.adminPrimary;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    return Container(
      width: 205,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AdminColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: primaryBlue, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: darkText,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    color: mutedText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _testResultsGroupCard({
    required int testId,
    required List<Map<String, dynamic>> results,
  }) {
    const primaryBlue = AdminColors.adminPrimary;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    final first = results.first;
    final title = first['test_title']?.toString() ?? 'Academic Test';
    final passed = results.where((result) {
      return (result['result_status'] ?? '').toString().toUpperCase() == 'PASSED';
    }).length;

    final percentages = results.map((result) {
      final score = _resultInt(result['score']);
      final total = _resultInt(result['total_items']);
      return total <= 0 ? 0.0 : (score / total) * 100.0;
    }).toList();

    final average = percentages.isEmpty
        ? 0.0
        : percentages.reduce((a, b) => a + b) / percentages.length;
    final passRate = results.isEmpty ? 0.0 : (passed / results.length) * 100.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AdminColors.adminPrimarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.assignment_turned_in_outlined,
                    color: primaryBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: darkText,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _smallResultPill('${results.length} scanned'),
                          _smallResultPill('Avg ${average.toStringAsFixed(1)}%'),
                          _smallResultPill('Pass ${passRate.toStringAsFixed(1)}%'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _showAcademicAnalytics(
                    testId: testId,
                    testTitle: title,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryBlue,
                    side: const BorderSide(color: border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: const Icon(Icons.analytics_outlined, size: 17),
                  label: const Text('Analytics'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: border),
          for (var index = 0; index < results.length; index++) ...[
            _academicResultRow(results[index]),
            if (index != results.length - 1)
              const Divider(height: 1, color: border),
          ],
        ],
      ),
    );
  }

  Widget _smallResultPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AdminColors.adminSurfaceMuted,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminColors.adminBorder),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AdminColors.adminTextMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _academicResultRow(Map<String, dynamic> result) {
    const primaryBlue = AdminColors.adminPrimary;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;

    final score = _resultInt(result['score']);
    final total = _resultInt(result['total_items']);
    final percentage = total <= 0 ? 0.0 : (score / total) * 100.0;
    final status = result['result_status']?.toString() ?? '';
    final passed = status.toUpperCase() == 'PASSED';

    final studentName = result['student_name']?.toString().trim();
    final studentNo =
        (result['student_number'] ?? result['student_username'] ?? '')
            .toString();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: primaryBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (studentName == null || studentName.isEmpty)
                          ? studentNo
                          : studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: darkText,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      studentNo,
                      style: const TextStyle(color: mutedText, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 92,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$score / $total',
                      style: const TextStyle(
                        color: primaryBlue,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: const TextStyle(color: mutedText, fontSize: 10),
                    ),
                  ],
                ),
              ),
              if (status.isNotEmpty) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: passed
                        ? AppColors.adminSuccessSoft
                        : AppColors.adminDangerSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: passed
                          ? AppColors.adminSuccess
                          : AppColors.adminDanger,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 12, bottom: 8),
            child: TextButton.icon(
              onPressed: _toInt(result['id']) == null
                  ? null
                  : () => _showAcademicAnswerReview(result),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('View Answers'),
              style: TextButton.styleFrom(foregroundColor: primaryBlue),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showAcademicAnswerReview(Map<String, dynamic> result) async {
    final resultId = _toInt(result['id']);
    if (resultId == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AcademicAnswerReviewDialog(
        result: result,
        loadResult: () => InstructorService.getAcademicResultDetails(
          token: widget.token,
          resultId: resultId,
        ),
      ),
    );
  }

  Future<void> _showAcademicAnalytics({
    required int testId,
    required String testTitle,
  }) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AdminColors.adminPrimary),
      ),
    );

    try {
      final analytics = await InstructorService.getAcademicAnalytics(
        token: widget.token,
        testId: testId,
      );

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _analyticsDialog(
          dialogContext: dialogContext,
          analytics: analytics,
          fallbackTitle: testTitle,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      _showMessage(_cleanError(e), isError: true);
    }
  }

  Widget _analyticsDialog({
    required BuildContext dialogContext,
    required Map<String, dynamic> analytics,
    required String fallbackTitle,
  }) {
    const primaryBlue = AdminColors.adminPrimary;
    const softBlue = AdminColors.adminPrimarySoft;
    const darkText = AdminColors.adminText;
    const mutedText = AdminColors.adminTextMuted;
    const border = AdminColors.adminBorder;

    final test = _resultMap(analytics['test']);
    final summary = _resultMap(analytics['summary']);
    final bloom = _resultMapList(analytics['bloom_performance']);
    final topics = _resultMapList(analytics['topic_performance']);
    final items = _resultMapList(analytics['item_analysis']);
    final distribution = _resultMapList(analytics['score_distribution']);
    final title = test['title']?.toString() ?? fallbackTitle;
    final mode = test['exam_mode_display']?.toString() ?? '';
    final answerRecords = _resultInt(analytics['answer_records_available']);
    final scanned = _resultInt(summary['scanned_students']);

    final maxDialogWidth = MediaQuery.sizeOf(dialogContext).width - 32;
    final dialogWidth = maxDialogWidth < 980 ? maxDialogWidth : 980.0;
    final maxDialogHeight = MediaQuery.sizeOf(dialogContext).height * 0.88;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: dialogWidth,
        constraints: BoxConstraints(maxHeight: maxDialogHeight),
        decoration: BoxDecoration(
          color: AdminColors.adminSurfaceMuted,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
              decoration: const BoxDecoration(
                color: primaryBlue,
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.analytics_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (mode.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            '$mode • Results & Analytics',
                            style: const TextStyle(
                              color: AdminColors.adminPrimarySoft,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _analyticsStatCard(
                          'Scanned',
                          '${_resultInt(summary['scanned_students'])}',
                          Icons.document_scanner_outlined,
                        ),
                        _analyticsStatCard(
                          'Average',
                          '${_resultDouble(summary['average_percentage']).toStringAsFixed(1)}%',
                          Icons.query_stats_rounded,
                        ),
                        _analyticsStatCard(
                          'Highest',
                          '${_resultDouble(summary['highest_percentage']).toStringAsFixed(1)}%',
                          Icons.trending_up_rounded,
                        ),
                        _analyticsStatCard(
                          'Lowest',
                          '${_resultDouble(summary['lowest_percentage']).toStringAsFixed(1)}%',
                          Icons.trending_down_rounded,
                        ),
                        _analyticsStatCard(
                          'Pass Rate',
                          '${_resultDouble(summary['pass_rate']).toStringAsFixed(1)}%',
                          Icons.verified_outlined,
                        ),
                        _analyticsStatCard(
                          'Completion',
                          '${_resultDouble(summary['completion_rate']).toStringAsFixed(1)}%',
                          Icons.people_alt_outlined,
                        ),
                      ],
                    ),
                    if (scanned > 0 && answerRecords == 0) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF7E6),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF7D794)),
                        ),
                        child: const Text(
                          'These are older score-only records. Detailed item, Bloom, and topic analytics will populate from OMR scans confirmed after the analytics update.',
                          style: TextStyle(
                            color: Color(0xFF8A5A00),
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _analyticsSectionTitle(
                      icon: Icons.stacked_bar_chart_rounded,
                      title: 'Score Distribution',
                      subtitle: 'Number of students in each percentage range.',
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: distribution.map((row) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AdminColors.adminSurface,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: border),
                          ),
                          child: Text(
                            '${row['range'] ?? '-'}  •  ${_resultInt(row['count'])}',
                            style: const TextStyle(
                              color: darkText,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),
                    _analyticsSectionTitle(
                      icon: Icons.account_tree_outlined,
                      title: "Bloom's Taxonomy Performance",
                      subtitle: 'Class accuracy grouped by the cognitive level of each item.',
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminColors.adminSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        children: bloom.map((row) {
                          final percentage = _resultDouble(row['percentage']);
                          final progress = (percentage / 100.0).clamp(0.0, 1.0).toDouble();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        row['bloom_label']?.toString() ??
                                            row['bloom_level']?.toString() ??
                                            '-',
                                        style: const TextStyle(
                                          color: darkText,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${_resultInt(row['correct_count'])}/${_resultInt(row['total_responses'])}  •  ${percentage.toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        color: mutedText,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 7,
                                    backgroundColor: softBlue,
                                    valueColor: const AlwaysStoppedAnimation<Color>(
                                      primaryBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (topics.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _analyticsSectionTitle(
                        icon: Icons.category_outlined,
                        title: mode.toUpperCase().contains('BOARD')
                            ? 'Board Area / Topic Performance'
                            : 'Topic Performance',
                        subtitle: 'Accuracy based on Question Bank topic tags.',
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AdminColors.adminSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          children: [
                            for (var index = 0; index < topics.length; index++) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        topics[index]['topic']?.toString() ?? '-',
                                        style: const TextStyle(
                                          color: darkText,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${_resultInt(topics[index]['correct_count'])}/${_resultInt(topics[index]['total_responses'])}',
                                      style: const TextStyle(
                                        color: mutedText,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    SizedBox(
                                      width: 58,
                                      child: Text(
                                        '${_resultDouble(topics[index]['percentage']).toStringAsFixed(1)}%',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          color: primaryBlue,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (index != topics.length - 1)
                                const Divider(height: 1, color: border),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    _analyticsSectionTitle(
                      icon: Icons.fact_check_outlined,
                      title: 'Item Analysis',
                      subtitle: 'Correct, incorrect, blank, answer distribution, and difficulty per item.',
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AdminColors.adminSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            AdminColors.adminSurfaceMuted,
                          ),
                          columns: const [
                            DataColumn(label: Text('Item')),
                            DataColumn(label: Text('Bloom')),
                            DataColumn(label: Text('Correct')),
                            DataColumn(label: Text('Wrong')),
                            DataColumn(label: Text('Blank')),
                            DataColumn(label: Text('A')),
                            DataColumn(label: Text('B')),
                            DataColumn(label: Text('C')),
                            DataColumn(label: Text('D')),
                            DataColumn(label: Text('Difficulty')),
                          ],
                          rows: items.map((row) {
                            final answerDistribution = _resultMap(
                              row['answer_distribution'],
                            );
                            return DataRow(
                              cells: [
                                DataCell(Text('${_resultInt(row['order'])}')),
                                DataCell(Text(row['bloom_level']?.toString() ?? '-')),
                                DataCell(Text('${_resultInt(row['correct_count'])}')),
                                DataCell(Text('${_resultInt(row['incorrect_count'])}')),
                                DataCell(Text('${_resultInt(row['blank_count'])}')),
                                DataCell(Text('${_resultInt(answerDistribution['A'])}')),
                                DataCell(Text('${_resultInt(answerDistribution['B'])}')),
                                DataCell(Text('${_resultInt(answerDistribution['C'])}')),
                                DataCell(Text('${_resultInt(answerDistribution['D'])}')),
                                DataCell(
                                  Text(
                                    '${row['difficulty_level'] ?? '-'} (${_resultDouble(row['difficulty_percentage']).toStringAsFixed(1)}%)',
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _analyticsStatCard(String title, String value, IconData icon) {
    return Container(
      width: 142,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AdminColors.adminBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AdminColors.adminPrimary, size: 19),
          const SizedBox(height: 9),
          Text(
            value,
            style: const TextStyle(
              color: AdminColors.adminText,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              color: AdminColors.adminTextMuted,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _analyticsSectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AdminColors.adminPrimarySoft,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            icon,
            color: AdminColors.adminPrimary,
            size: 18,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AdminColors.adminText,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AdminColors.adminTextMuted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  int _resultInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _resultDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  Map<String, dynamic> _resultMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _resultMapList(dynamic value) {
    if (value is! List) return <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}
