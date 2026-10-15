part of '../student_dashboard.dart';

extension _StudentExamsActions on _StudentDashboardState {
  Widget _buildExams() {
    return _simplePage(
      title: 'Academic Calendar',
      subtitle: 'View scheduled tests from your enrolled subjects',
      child: _buildCalendarContent(),
    );
  }

  Widget _examCard(Map<String, dynamic> test) {
    final title = test['title']?.toString() ?? 'Academic Test';
    final subjectCode = test['subject_code']?.toString() ?? '';
    final subjectName = test['subject_name']?.toString() ?? '';
    final status = (test['status'] ?? 'UPCOMING').toString().toUpperCase();
    final hasBatch = test['has_batch'] == true;
    final scoreStatus = (test['score_status'] ?? 'NOT_AVAILABLE')
        .toString()
        .toUpperCase();

    String scheduleText;
    if (hasBatch) {
      scheduleText = '${_formatDate(test['schedule_date'])} • '
          '${_formatTime(test['start_time'])} - ${_formatTime(test['end_time'])}';
    } else {
      scheduleText = 'Schedule to be announced';
    }

    String scoreText = 'Score not available yet';
    if (scoreStatus == 'PENDING') {
      scoreText = 'Score pending';
    } else if (scoreStatus == 'AVAILABLE') {
      scoreText = '${test['score'] ?? '-'} / ${test['total_items'] ?? '-'}';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: () => _showTestInformation(test),
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE3E7EF)),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _studentPrimary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: _studentPrimary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _studentTextDark,
                              ),
                            ),
                          ),
                          _statusChip(status),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        [subjectCode, subjectName]
                            .where((value) => value.isNotEmpty)
                            .join(' • '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 18,
                        runSpacing: 6,
                        children: [
                          _smallInfo(Icons.schedule_outlined, scheduleText),
                          _smallInfo(Icons.bar_chart_outlined, scoreText),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textGray,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
