part of '../applicant_dashboard.dart';

extension _ApplicantResultsActions on _ApplicantDashboardState {
  Widget _buildApplicantPageHeader({
    required String title,
    required String subtitle,
  }) {
    return PortalHeader(
      portalLabel: 'APPLICANT PORTAL',
      title: title,
      subtitle: subtitle,
    );
  }

  Future<void> _loadMyResults() async {
    if (!mounted) return;
    setState(() { _isLoadingResults = true; _dashboardResultsError = false; });
    try {
      final results = await AuthService.getMyAdmissionResults(widget.token);

      if (!mounted) {
        return;
      }

      setState(() {
        _myResults = results;
        _isLoadingResults = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() { _isLoadingResults = false; _dashboardResultsError = true; });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load admission result.')),
      );
    }
  }

  Widget _buildResultPage() {
    if (_isLoadingResults) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }

    final isMobile = MediaQuery.sizeOf(context).width < 700;

    if (!isMobile) {
      return Padding(
        padding: PortalHeader.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildApplicantPageHeader(
              title: 'My Result',
              subtitle:
                  'View your admission examination score and qualification result.',
            ),
            const SizedBox(height: 16),
            if (_myResults.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE3E7EF)),
                ),
                child: const Text(
                  'No examination result available yet.',
                  style: TextStyle(color: AppColors.textGray),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  itemCount: _myResults.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final result = _myResults[index];
                    final score = result['score'] ?? 0;
                    final totalItems = result['total_items'] ?? 0;
                    final status =
                        result['qualification_status']?.toString() ?? '-';
                    final isQualified = status == 'QUALIFIED';

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE3E7EF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result['exam_title']?.toString() ??
                                'Admission Examination',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _resultInfoBox(
                                'Score',
                                '$score / $totalItems',
                                Icons.grade_outlined,
                              ),
                              const SizedBox(width: 12),
                              _resultInfoBox(
                                'Qualifying Score',
                                result['qualifying_score']?.toString() ?? '0',
                                Icons.flag_outlined,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isQualified
                                        ? Colors.green.withValues(alpha: 0.08)
                                        : Colors.red.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isQualified
                                            ? 'QUALIFIED'
                                            : 'NOT QUALIFIED',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: isQualified
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Qualification',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textGray,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildApplicantPageHeader(
            title: 'My Result',
            subtitle:
                'View your admission examination score and qualification result.',
          ),
          const SizedBox(height: 16),
          if (_myResults.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: const Text(
                'No examination result available yet.',
                style: TextStyle(color: AppColors.textGray),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: _myResults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final result = _myResults[index];
                  final score = result['score'] ?? 0;
                  final totalItems = result['total_items'] ?? 0;
                  final status =
                      result['qualification_status']?.toString() ?? '-';
                  final isQualified = status == 'QUALIFIED';

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFFE3E7EF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result['exam_title']?.toString() ??
                              'Admission Examination',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _mobileResultInfoBox(
                                'Score',
                                '$score / $totalItems',
                                Icons.grade_outlined,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _mobileResultInfoBox(
                                'Qualifying Score',
                                result['qualifying_score']?.toString() ?? '0',
                                Icons.flag_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isQualified
                                ? Colors.green.withValues(alpha: 0.08)
                                : Colors.red.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isQualified ? 'QUALIFIED' : 'NOT QUALIFIED',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      isQualified ? Colors.green : Colors.red,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Qualification',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textGray,
                                ),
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
  }

  Widget _resultInfoBox(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.adminPrimary, size: 20),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mobileResultInfoBox(String label, String value, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.adminPrimary, size: 19),
          const SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 2,
            style: const TextStyle(fontSize: 10, color: AppColors.textGray),
          ),
        ],
      ),
    );
  }

  Widget _buildQualificationPage() {
    if (_isLoadingResults) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.adminPrimary),
      );
    }

    final latestResult = _myResults.isNotEmpty ? _myResults.first : null;
    final status =
        latestResult?['qualification_status']?.toString() ?? 'PENDING';
    final isQualified = status == 'QUALIFIED';
    final hasResult = latestResult != null;
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    if (!isMobile) {
      return Padding(
        padding: PortalHeader.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildApplicantPageHeader(
              title: 'Qualification Status',
              subtitle: 'View your current admission qualification status.',
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE3E7EF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Status',
                    style: TextStyle(fontSize: 14, color: AppColors.textGray),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hasResult
                        ? isQualified
                              ? 'QUALIFIED'
                              : 'NOT QUALIFIED'
                        : 'PENDING',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: !hasResult
                          ? AppColors.textDark
                          : isQualified
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    !hasResult
                        ? 'Your qualification status will appear here after your admission examination has been processed.'
                        : isQualified
                        ? 'Congratulations. You have met the qualifying score for this admission examination.'
                        : 'You did not meet the qualifying score for this admission examination.',
                    style: const TextStyle(color: AppColors.textGray),
                  ),
                  if (hasResult) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Exam: ${latestResult['exam_title'] ?? 'Admission Examination'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Score: ${latestResult['score'] ?? 0} / ${latestResult['total_items'] ?? 0}',
                      style: const TextStyle(color: AppColors.textGray),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Qualifying Score: ${latestResult['qualifying_score'] ?? 0}',
                      style: const TextStyle(color: AppColors.textGray),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildApplicantPageHeader(
            title: 'Qualification Status',
            subtitle: 'View your current admission qualification status.',
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE3E7EF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status',
                  style: TextStyle(fontSize: 13, color: AppColors.textGray),
                ),
                const SizedBox(height: 8),
                Text(
                  hasResult
                      ? isQualified
                            ? 'QUALIFIED'
                            : 'NOT QUALIFIED'
                      : 'PENDING',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: !hasResult
                        ? AppColors.textDark
                        : isQualified
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  !hasResult
                      ? 'Your qualification status will appear here after your admission examination has been processed.'
                      : isQualified
                      ? 'Congratulations. You have met the qualifying score for this admission examination.'
                      : 'You did not meet the qualifying score for this admission examination.',
                  style: const TextStyle(
                    color: AppColors.textGray,
                    height: 1.45,
                  ),
                ),
                if (hasResult) ...[
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Exam: ${latestResult['exam_title'] ?? 'Admission Examination'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Score: ${latestResult['score'] ?? 0} / ${latestResult['total_items'] ?? 0}',
                          style: const TextStyle(color: AppColors.textGray),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Qualifying Score: ${latestResult['qualifying_score'] ?? 0}',
                          style: const TextStyle(color: AppColors.textGray),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
