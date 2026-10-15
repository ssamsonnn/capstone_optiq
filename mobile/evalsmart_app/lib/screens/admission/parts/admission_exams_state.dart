part of '../admission_exams.dart';

class _AdmissionExamsScreenState extends State<AdmissionExamsScreen> {
  List<dynamic> _exams = [];
  bool _isLoading = true;
  int? _expandedExamId;
  List<dynamic> _questionsForExpanded = []; // legacy question UI kept for compatibility
  Map<String, dynamic> _answerKeyForExpanded = {};
  List<dynamic> _applicants = [];
  bool _isLoadingApplicants = false;
  Map<int, List<dynamic>> _schedulesByExam = {};
  Map<int, bool> _loadingSchedules = {};
  final Map<int, List<dynamic>> _sectionsByExam = {};

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    final content = Padding(
      padding: EdgeInsets.all(isMobile ? 18 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OsasPageHeading(title: 'Admission Exams',
            subtitle: 'Manage exams, answer keys and schedules.', actions: [
              if (!widget.embedded) OutlinedButton.icon(onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, size: 18), label: const Text('Back')),
              FilledButton.icon(onPressed: _showCreateExamDialog,
                icon: const Icon(Icons.add, size: 18), label: const Text('New exam'))]),

          const SizedBox(height: 24),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.adminPrimary,
                    ),
                  )
                : _exams.isEmpty
                ? const Center(
                    child: Text(
                      'No admission exams yet.',
                      style: TextStyle(color: AppColors.adminTextMuted),
                    ),
                  )
                : ListView.builder(
                    itemCount: _exams.length,
                    itemBuilder: (context, index) {
                      final exam = _exams[index];
                      final isExpanded = _expandedExamId == exam['id'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: OsasDesign.panel,
                        child: Column(
                          children: [
                            InkWell(borderRadius: BorderRadius.circular(18),
                              onTap: () => _toggleExpand(exam['id']),
                              child: _modernExamSummary(exam, isExpanded)),

                            if (isExpanded)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  4,
                                  18,
                                  20,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: AppColors.adminBorder),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 16),

                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.adminPrimary.withOpacity(0.05),
                                        border: Border.all(
                                          color: AppColors.adminPrimary.withOpacity(0.14),
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.verified_outlined,
                                            size: 18,
                                            color: AppColors.adminPrimary,
                                          ),
                                          SizedBox(width: 9),
                                          Expanded(
                                            child: Text(
                                              'Standardized admission exam layout is configured automatically. '
                                              'No manual section or question encoding is required.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.4,
                                                color: AppColors.adminTextMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    const Divider(
                                      height: 1,
                                      color: AppColors.adminBorder,
                                    ),

                                    const SizedBox(height: 14),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_month_outlined,
                                          size: 18,
                                          color: AppColors.adminPrimary,
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          'Schedules / Batches',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.adminText,
                                          ),
                                        ),
                                        const Spacer(),
                                      ],
                                    ),

                                    const SizedBox(height: 10),

                                    _buildScheduleSection(exam),

                                    const SizedBox(height: 16),

                                    const Divider(
                                      height: 1,
                                      color: AppColors.adminBorder,
                                    ),

                                    const SizedBox(height: 14),

                                    _buildAnswerKeyPanel(
                                      exam,
                                      isMobile: isMobile,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );

    if (widget.embedded) {
      return Container(
        color: AppColors.adminBackground,
        child: content,
      );
    }

    return Scaffold(backgroundColor: AppColors.adminBackground, body: content);
  }
  Widget _modernExamSummary(dynamic exam, bool expanded) {
    final active = exam['is_active'] == true;
    return Padding(padding: const EdgeInsets.all(18), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
            color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.assignment_outlined, color: AppColors.adminPrimary, size: 21)),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(exam['title']?.toString() ?? 'Admission exam',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              if ((exam['description'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 5), Text(exam['description'].toString(),
                  style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textGray))]])),
          PopupMenuButton<String>(tooltip: 'Exam actions',
            onSelected: (action) {
              if (action == 'edit') _showEditExamDialog(exam);
              if (action == 'delete') _confirmDeleteExam(exam);
            }, itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit exam')),
              PopupMenuItem(value: 'delete', child: Text('Delete exam',
                style: TextStyle(color: AppColors.adminDanger)))]),
        ]), const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 10, children: [
          Text('${_formatDate(exam['start_date'])} – ${_formatDate(exam['end_date'])}',
            style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          Text('Passing score: ${exam['qualifying_score'] ?? '—'}',
            style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          Text(active ? 'Active' : 'Inactive', style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.w600, color: active ? AppColors.adminSuccess : AppColors.textGray)),
        ]), const SizedBox(height: 12), Row(children: [
          Expanded(child: Text(expanded ? 'Hide schedules and answer key' : 'View schedules and answer key',
            style: const TextStyle(fontSize: 12, color: AppColors.adminPrimary))),
          Icon(expanded ? Icons.expand_less : Icons.expand_more, color: AppColors.adminPrimary),
        ]),
      ]));
  }

}
