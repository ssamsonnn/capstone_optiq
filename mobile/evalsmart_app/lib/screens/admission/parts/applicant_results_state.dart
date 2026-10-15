part of '../applicant_results.dart';

class _ApplicantResultsScreenState
    extends State<ApplicantResultsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  List<dynamic> _results = [];

  bool _isLoading = true;
  String _statusFilter = 'ALL';
  String? _error;

  @override
  void initState() {
    super.initState();

    _loadResults();

    _searchController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadResults() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data =
          await AuthService.getAdmissionResults(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _results = data;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
            'Unable to load applicant results.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<dynamic> get _filteredResults {
    final query =
        _searchController.text.trim().toLowerCase();

    return _results.where((item) {
      final status =
          (item['qualification_status'] ?? '')
              .toString();

      final matchesStatus =
          _statusFilter == 'ALL' ||
              status == _statusFilter;

      final applicant =
          (item['applicant_username'] ?? '')
              .toString()
              .toLowerCase();

      final email =
          (item['applicant_email'] ?? '')
              .toString()
              .toLowerCase();

      final exam =
          (item['exam_title'] ?? '')
              .toString()
              .toLowerCase();

      final matchesSearch =
          query.isEmpty ||
              applicant.contains(query) ||
              email.contains(query) ||
              exam.contains(query);

      return matchesStatus && matchesSearch;
    }).toList();
  }

  int get _qualifiedCount {
    return _results
        .where(
          (item) =>
              item['qualification_status'] ==
              'QUALIFIED',
        )
        .length;
  }

  int get _notQualifiedCount {
    return _results
        .where(
          (item) =>
              item['qualification_status'] ==
              'NOT_QUALIFIED',
        )
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final compact = box.maxWidth < 680;
      final unavailable = _isLoading || _error != null;
      return Padding(padding: EdgeInsets.all(box.maxWidth < 600 ? 18 : 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          OsasPageHeading(title: 'Applicant Results',
            subtitle: 'Review scores and applicant qualification status.'),
          const SizedBox(height: 22),
          Wrap(spacing: 16, runSpacing: 8, children: [
            _modernResultCount('Results', unavailable ? '—' : '${_results.length}', AppColors.adminPrimary),
            _modernResultCount('Qualified', unavailable ? '—' : '$_qualifiedCount', AppColors.adminSuccess),
            _modernResultCount('Not qualified', unavailable ? '—' : '$_notQualifiedCount', AppColors.adminDanger),
          ]), const SizedBox(height: 18),
          OsasPanel(padding: const EdgeInsets.all(14), child: compact
            ? Column(children: [_buildSearchField(), const SizedBox(height: 12),
                Row(children: [Expanded(child: _buildStatusFilter()),
                  const SizedBox(width: 10), _buildRefreshButton()])])
            : Row(children: [Expanded(child: _buildSearchField()), const SizedBox(width: 14),
                SizedBox(width: 200, child: _buildStatusFilter()),
                const SizedBox(width: 10), _buildRefreshButton()])),
          const SizedBox(height: 20), Expanded(child: _buildBody()),
        ]));
    });
  }

  Widget _modernResultCount(String title, String value, Color color) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: OsasDesign.panel, child: Text('$title  $value',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)));
  }

  Widget _buildSearchField() {
    return SizedBox(
      height: 42,
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 12, color: AppColors.adminText),
        decoration: InputDecoration(
          hintText: 'Search applicant, email, or exam...',
          hintStyle: const TextStyle(fontSize: 12, color: AppColors.adminTextMuted),
          prefixIcon: const Icon(
            Icons.search,
            size: 18,
            color: AppColors.adminTextMuted,
          ),
          filled: true,
          fillColor: AppColors.adminSurface,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.adminBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.adminBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.adminPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilter() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _statusFilter,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          style: const TextStyle(fontSize: 12, color: AppColors.adminText),
          items: const [
            DropdownMenuItem(value: 'ALL', child: Text('All Status')),
            DropdownMenuItem(value: 'QUALIFIED', child: Text('Qualified')),
            DropdownMenuItem(
              value: 'NOT_QUALIFIED',
              child: Text('Not Qualified'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _statusFilter = value;
              });
            }
          },
        ),
      ),
    );
  }

  Widget _buildRefreshButton() {
    return SizedBox(
      width: 42,
      height: 42,
      child: OutlinedButton(
        onPressed: _loadResults,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: AppColors.adminPrimary,
          side: const BorderSide(color: AppColors.adminBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Icon(Icons.refresh, size: 18),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.adminPrimary,
        ),
      );
    }

    if (_error != null) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
          border: Border.all(
            color: AppColors.adminBorder,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.025),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 34,
                color: AppColors.adminDanger,
              ),

              const SizedBox(height: 8),

              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.adminTextMuted,
                ),
              ),

              const SizedBox(height: 6),

              TextButton(
                onPressed: _loadResults,
                child:
                    const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    final results = _filteredResults;

    if (results.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
          border: Border.all(
            color: AppColors.adminBorder,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.025),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 34,
                color: AppColors.adminTextMuted,
              ),

              SizedBox(height: 10),

              Text(
                'No applicant results found.',
                style: TextStyle(
                  fontSize: 12,
                  color:
                      AppColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius:
            BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              headingRowHeight: 46,
              dataRowMinHeight: 48,
              dataRowMaxHeight: 54,
              horizontalMargin: 18,
              columnSpacing: 30,
              headingRowColor:
                  WidgetStateProperty.all(
                AppColors.adminSurfaceMuted,
              ),
              headingTextStyle:
                  const TextStyle(
                fontSize: 11,
                fontWeight:
                    FontWeight.w600,
                color: AppColors.adminTextMuted,
              ),
              dataTextStyle:
                  const TextStyle(
                fontSize: 11,
                color: AppColors.adminText,
              ),
              dividerThickness: 0.5,
              columns: const [
                DataColumn(
                  label: Text('Applicant'),
                ),
                DataColumn(
                  label: Text('Email'),
                ),
                DataColumn(
                  label: Text('Exam'),
                ),
                DataColumn(
                  label: Text('Score'),
                ),
                DataColumn(
                  label: Text(
                    'Qualifying',
                  ),
                ),
                DataColumn(
                  label: Text('Status'),
                ),
                DataColumn(
                  label: Text('Processed'),
                ),
                DataColumn(
                  label: Text('Actions'),
                ),
              ],
              rows:
                  results.map<DataRow>(
                (item) {
                  final isQualified =
                      item[
                              'qualification_status'] ==
                          'QUALIFIED';

                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          item[
                                      'applicant_username']
                                  ?.toString() ??
                              '-',
                        ),
                      ),

                      DataCell(
                        Text(
                          item[
                                      'applicant_email']
                                  ?.toString() ??
                              '-',
                        ),
                      ),

                      DataCell(
                        SizedBox(
                          width: 150,
                          child: Text(
                            item['exam_title']
                                    ?.toString() ??
                                '-',
                            overflow:
                                TextOverflow
                                    .ellipsis,
                          ),
                        ),
                      ),

                      DataCell(
                        Text(
                          '${item['score'] ?? 0}/'
                          '${item['total_items'] ?? 0}',
                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight
                                    .w600,
                          ),
                        ),
                      ),

                      DataCell(
                        Text(
                          '${item['qualifying_score'] ?? 0}',
                        ),
                      ),

                      DataCell(
                        _statusBadge(
                          isQualified,
                        ),
                      ),

                      DataCell(
                        Text(
                          _formatDate(
                            item[
                                    'processed_at']
                                ?.toString(),
                          ),
                        ),
                      ),

                      DataCell(
                        Row(
                          mainAxisSize:
                              MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip:
                                  'Result Details',
                              onPressed: () {
                                _showResultDetails(
                                  Map<String,
                                          dynamic>.from(
                                      item,
                                    ),
                                );
                              },
                              icon:
                                  const Icon(
                                Icons
                                    .visibility_outlined,
                                size: 18,
                                color: AppColors
                                    .primaryStart,
                              ),
                            ),

                            IconButton(
                              tooltip:
                                  'Item Analysis',
                              onPressed: () {
                                _showItemAnalysis(
                                  Map<String,
                                          dynamic>.from(
                                      item,
                                    ),
                                );
                              },
                              icon:
                                  const Icon(
                                Icons
                                    .analytics_outlined,
                                size: 18,
                                color: AppColors
                                    .textGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showResultDetails(
    Map<String, dynamic> item,
  ) async {
    final resultId = item['id'];

    if (resultId == null) {
      return;
    }

    try {
      final result =
          await AuthService
              .getAdmissionResultDetail(
        widget.token,
        resultId,
      );

      if (!mounted) return;

      final answers = List<dynamic>.from(
        result['answers'] ?? [],
      );

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppColors.adminSurface,
            surfaceTintColor:
                Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(16),
            ),
            titlePadding:
                const EdgeInsets.fromLTRB(
              24,
              22,
              24,
              0,
            ),
            contentPadding:
                const EdgeInsets.fromLTRB(
              24,
              18,
              24,
              10,
            ),
            actionsPadding:
                const EdgeInsets.fromLTRB(
              24,
              8,
              24,
              18,
            ),
            title: const Row(
              children: [
                Icon(
                  Icons
                      .assignment_turned_in_outlined,
                  size: 20,
                  color:
                      AppColors.adminPrimary,
                ),
                SizedBox(width: 10),
                Text(
                  'Admission Result Details',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        AppColors.adminText,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(dialogContext).size.width < 700
                  ? double.maxFinite
                  : 750,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding:
                          const EdgeInsets.all(
                        16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(
                          0xFFF8F9FB,
                        ),
                        borderRadius:
                            BorderRadius.circular(
                          12,
                        ),
                        border: Border.all(
                          color: const Color(
                            0xFFE6E9EF,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          _detailRow(
                            'Applicant',
                            '${result['applicant_first_name'] ?? ''} '
                                '${result['applicant_last_name'] ?? ''}',
                          ),
                          const SizedBox(
                            height: 12,
                          ),
                          _detailRow(
                            'Exam',
                            '${result['exam_title'] ?? ''}',
                          ),
                          const SizedBox(
                            height: 12,
                          ),
                          _detailRow(
                            'Score',
                            '${result['score'] ?? 0} / '
                                '${result['total_items'] ?? 0}',
                          ),
                          const SizedBox(
                            height: 12,
                          ),
                          _detailRow(
                            'Qualifying Score',
                            '${result['qualifying_score'] ?? 0}',
                          ),
                          const SizedBox(
                            height: 12,
                          ),
                          _detailRow(
                            'Status',
                            '${result['qualification_status'] ?? ''}',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Answer Details',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            AppColors.adminText,
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'Review the selected and correct answer for each item.',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            AppColors.adminTextMuted,
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (answers.isEmpty)
                      Container(
                        width: double.infinity,
                        padding:
                            const EdgeInsets.all(
                          20,
                        ),
                        decoration:
                            BoxDecoration(
                          border: Border.all(
                            color: const Color(
                              0xFFE6E9EF,
                            ),
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(12),
                        ),
                        child: const Text(
                          'No answer details available.',
                          textAlign:
                              TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors
                                .textGray,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        decoration:
                            BoxDecoration(
                          border: Border.all(
                            color: const Color(
                              0xFFE6E9EF,
                            ),
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(12),
                        ),
                        child:
                            SingleChildScrollView(
                          scrollDirection:
                              Axis.horizontal,
                          child: DataTable(
                            headingRowColor:
                                WidgetStateProperty
                                    .all(
                              const Color(
                                0xFFF8F9FB,
                              ),
                            ),
                            headingTextStyle:
                                const TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  FontWeight
                                      .w600,
                              color: AppColors
                                  .textGray,
                            ),
                            dataTextStyle:
                                const TextStyle(
                              fontSize: 11,
                              color: AppColors
                                  .textDark,
                            ),
                            columns: const [
                              DataColumn(
                                label:
                                    Text('#'),
                              ),
                              DataColumn(
                                label: Text(
                                  'Selected',
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Correct',
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Result',
                                ),
                              ),
                            ],
                            rows:
                                answers.map(
                              (answer) {
                                final isCorrect =
                                    answer[
                                            'is_correct'] ==
                                        true;

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        '${answer['question_order'] ?? ''}',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        answer['selected_answer']
                                                ?.toString() ??
                                            'BLANK',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        answer['correct_answer']
                                                ?.toString() ??
                                            '',
                                      ),
                                    ),
                                    DataCell(
                                      Icon(
                                        isCorrect
                                            ? Icons
                                                .check_circle_outline
                                            : Icons
                                                .cancel_outlined,
                                        size: 18,
                                        color: isCorrect
                                            ? AppColors.adminSuccess
                                            : AppColors.adminDanger,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ).toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                  );
                },
                child: const Text(
                  'Close',
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Failed to load result details: $e',
          ),
        ),
      );
    }
  }

  Future<void> _showItemAnalysis(
    Map<String, dynamic> item,
  ) async {
    final examId = item['exam'];

    if (examId == null) {
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const Center(
          child: CircularProgressIndicator(
            color: AppColors.adminPrimary,
          ),
        );
      },
    );

    try {
      final data =
          await AuthService
              .getAdmissionItemAnalysis(
        widget.token,
        int.parse(examId.toString()),
      );

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      final analysis =
          (data['analysis'] as List<dynamic>?) ??
              [];

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: AppColors.adminSurface,
            surfaceTintColor:
                Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(16),
            ),
            titlePadding:
                const EdgeInsets.fromLTRB(
              24,
              22,
              24,
              0,
            ),
            contentPadding:
                const EdgeInsets.fromLTRB(
              24,
              18,
              24,
              10,
            ),
            actionsPadding:
                const EdgeInsets.fromLTRB(
              24,
              8,
              24,
              18,
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.analytics_outlined,
                  size: 20,
                  color:
                      AppColors.adminPrimary,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    data['exam_title']
                            ?.toString() ??
                        'Item Analysis',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight:
                          FontWeight.w600,
                      color:
                          AppColors.adminText,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(context).size.width < 700
                  ? double.maxFinite
                  : 850,
              height: MediaQuery.of(context).size.width < 700
                  ? MediaQuery.of(context).size.height * 0.62
                  : 500,
              child: analysis.isEmpty
                  ? const Center(
                      child: Text(
                        'No item analysis data available.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors
                              .textGray,
                        ),
                      ),
                    )
                  : Container(
                      decoration:
                          BoxDecoration(
                        border: Border.all(
                          color: const Color(
                            0xFFE6E9EF,
                          ),
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(12),
                      ),
                      child:
                          SingleChildScrollView(
                        scrollDirection:
                            Axis.horizontal,
                        child:
                            SingleChildScrollView(
                          child: DataTable(
                            headingRowColor:
                                WidgetStateProperty
                                    .all(
                              const Color(
                                0xFFF8F9FB,
                              ),
                            ),
                            headingTextStyle:
                                const TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  FontWeight
                                      .w600,
                              color: AppColors
                                  .textGray,
                            ),
                            dataTextStyle:
                                const TextStyle(
                              fontSize: 11,
                              color: AppColors
                                  .textDark,
                            ),
                            columns: const [
                              DataColumn(
                                label: Text(
                                  'Item',
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Question',
                                ),
                              ),
                              DataColumn(
                                label:
                                    Text('A'),
                              ),
                              DataColumn(
                                label:
                                    Text('B'),
                              ),
                              DataColumn(
                                label:
                                    Text('C'),
                              ),
                              DataColumn(
                                label:
                                    Text('D'),
                              ),
                              DataColumn(
                                label: Text(
                                  'Correct',
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Incorrect',
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Blank',
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  'Difficulty',
                                ),
                              ),
                            ],
                            rows: analysis.map<
                                DataRow>(
                              (question) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        question['question_order']
                                                ?.toString() ??
                                            '-',
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 250,
                                        child:
                                            Text(
                                          question['question_text']
                                                  ?.toString() ??
                                              '-',
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['answer_distribution']
                                                        ?[
                                                        'A']
                                                    ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['answer_distribution']
                                                        ?[
                                                        'B']
                                                    ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['answer_distribution']
                                                        ?[
                                                        'C']
                                                    ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['answer_distribution']
                                                        ?[
                                                        'D']
                                                    ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['correct_count']
                                                ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['incorrect_count']
                                                ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        question['blank_count']
                                                ?.toString() ??
                                            '0',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        '${question['difficulty_percentage'] ?? 0}% '
                                        '(${question['difficulty_level'] ?? 'NO DATA'})',
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ).toList(),
                          ),
                        ),
                      ),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context)
                      .pop();
                },
                child: const Text(
                  'Close',
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to load item analysis.',
          ),
        ),
      );
    }
  }

  Widget _detailRow(
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.adminTextMuted,
            ),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.adminText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
          border: Border.all(
            color: AppColors.adminBorder,
          ),
          borderRadius:
              BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.025),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.adminPrimarySoft,
                borderRadius:
                    BorderRadius.circular(
                  10,
                ),
              ),
              child: Icon(
                icon,
                color:
                    AppColors.adminPrimary,
                size: 18,
              ),
            ),

            const SizedBox(width: 13),

            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight:
                        FontWeight.w700,
                    color:
                        AppColors.adminText,
                  ),
                ),

                const SizedBox(height: 1),

                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color:
                        AppColors.adminTextMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _statusBadge(
    bool isQualified,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: isQualified
            ? AppColors.adminSuccessSoft
            : AppColors.adminDangerSoft,
        borderRadius:
            BorderRadius.circular(999),
      ),
      child: Text(
        isQualified
            ? 'Qualified'
            : 'Not Qualified',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isQualified
              ? AppColors.adminSuccess
              : AppColors.adminDanger,
        ),
      ),
    );
  }

  String _formatDate(
    String? value,
  ) {
    if (value == null ||
        value.isEmpty) {
      return '-';
    }

    try {
      final date =
          DateTime.parse(value).toLocal();

      return '${date.month}/'
          '${date.day}/'
          '${date.year}';
    } catch (_) {
      return value;
    }
  }
}
