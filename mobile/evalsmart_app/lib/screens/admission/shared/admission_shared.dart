part of '../admission_exams.dart';

extension _AdmissionSharedActions on _AdmissionExamsScreenState {
  void _toggleExpand(int examId) async {
    if (_expandedExamId == examId) {
      setState(() {
        _expandedExamId = null;
        _questionsForExpanded = [];
        _answerKeyForExpanded = {};
      });

      return;
    }

    try {
      final answerKey = await AuthService.getAdmissionAnswerKey(
        widget.token,
        examId,
      );

      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      final sections = await AuthService.getAdmissionExamSections(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _expandedExamId = examId;
        _questionsForExpanded = [];
        _answerKeyForExpanded = answerKey;
        _schedulesByExam[examId] = schedules;
        _sectionsByExam[examId] = sections;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load exam details.')),
      );
    }
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? initial) {
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
  }

  String _formatDate(String? isoString) {
    if (isoString == null) return '-';
    final date = DateTime.parse(isoString);
    return '${date.month}/${date.day}/${date.year}';
  }

}
