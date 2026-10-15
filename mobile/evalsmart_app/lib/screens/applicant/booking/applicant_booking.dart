part of '../applicant_dashboard.dart';

extension _ApplicantBookingActions on _ApplicantDashboardState {
  Future<void> _loadAdmissionExams() async {
    if (!mounted) return;
    setState(() { _dashboardExamsLoading = true; _dashboardExamsError = false; });
    try {
      final exams = await AuthService.getAdmissionExams(widget.token);

      if (!mounted) return;

      setState(() {
        _admissionExams = exams;
      });
      if (mounted) setState(() { _dashboardExamsLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _dashboardExamsLoading = false; _dashboardExamsError = true; });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load admission exams.')),
      );
    }
  }

  Future<void> _toggleExamSchedule(int examId) async {
    if (_expandedExamId == examId) {
      setState(() {
        _expandedExamId = null;
      });

      return;
    }

    setState(() {
      _isLoadingSchedules = true;
    });

    try {
      final schedules = await AuthService.getExamSchedules(
        widget.token,
        examId,
      );

      if (!mounted) return;

      setState(() {
        _expandedExamId = examId;
        _schedulesByExam[examId] = schedules;
        _isLoadingSchedules = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingSchedules = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load exam schedules.')),
      );
    }
  }

  Widget _buildMyScheduleCard() {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    if (_myBooking == null) {
      final details = const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Exam Schedule',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'You have not selected an exam schedule yet.',
            style: TextStyle(fontSize: 12, color: AppColors.textGray),
          ),
        ],
      );

      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(isMobile ? 16 : 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(isMobile ? 15 : 10),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.adminPrimary.withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.calendar_month_outlined,
                          color: AppColors.adminPrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: details),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _selectedMenu = 'Exam Schedule';
                        });
                      },
                      child: const Text('Select Schedule'),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: AppColors.adminPrimary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: details),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedMenu = 'Exam Schedule';
                      });
                    },
                    child: const Text('Select Schedule'),
                  ),
                ],
              ),
      );
    }

    final scheduleDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your Exam Schedule',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.adminPrimary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          _myBooking?['exam_title']?.toString() ?? 'Admission Examination',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: AppColors.textGray,
                ),
                const SizedBox(width: 6),
                Text(
                  _myBooking?['schedule_date']?.toString() ?? '-',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: 15,
                  color: AppColors.textGray,
                ),
                const SizedBox(width: 6),
                Text(
                  '${_myBooking?['start_time'] ?? '-'} - '
                  '${_myBooking?['end_time'] ?? '-'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 18),
      decoration: BoxDecoration(
        color: AppColors.adminPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(isMobile ? 15 : 10),
        border: Border.all(color: AppColors.adminPrimary),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.adminPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: scheduleDetails),
          if (!isMobile) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check_circle, color: AppColors.adminPrimary),
          ],
        ],
      ),
    );
  }

  Widget _buildAvailableSchedules(dynamic exam) {
    final int examId = exam['id'];
    final schedules = _schedulesByExam[examId] ?? [];
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    final activeSchedules = schedules.where((schedule) {
      return schedule['is_active'] == true;
    }).toList();

    if (_isLoadingSchedules && _expandedExamId != examId) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.adminPrimary),
        ),
      );
    }

    if (activeSchedules.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE3E7EF)),
        ),
        child: const Text(
          'No available schedules for this exam.',
          style: TextStyle(fontSize: 12, color: AppColors.textGray),
        ),
      );
    }

    return Column(
      children: activeSchedules.map((schedule) {
        final int availableSlots = schedule['available_slots'] ?? 0;
        final int capacity = schedule['capacity'] ?? 0;
        final int bookedCount = schedule['booked_count'] ?? 0;
        final bool isFull = availableSlots <= 0;
        final bool hasBooking = _myBooking != null;
        final bool isSelected = _myBooking?['schedule_id'] == schedule['id'];
        final bool isOtherSchedule = hasBooking && !isSelected;
        final bool isBookingOpen = schedule['is_booking_open'] == true;
        final bool canBook = schedule['can_book'] == true;
        final String verificationStatus =
            schedule['verification_status']?.toString() ?? '';
        final bool notVerified = verificationStatus != 'VERIFIED';

        final button = isSelected
            ? const OutlinedButton(onPressed: null, child: Text('Selected'))
            : ElevatedButton(
                onPressed: isFull || !isBookingOpen || !canBook
                    ? null
                    : () {
                        _confirmScheduleBooking(exam, schedule);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  !isBookingOpen
                      ? 'Closed'
                      : notVerified
                      ? 'Verification Required'
                      : isOtherSchedule
                      ? 'Change Schedule'
                      : isFull
                      ? 'Full'
                      : 'Select Schedule',
                ),
              );

        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSelected) ...[
              const Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 17,
                    color: AppColors.adminPrimary,
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'YOUR SELECTED SCHEDULE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.adminPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.adminPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    schedule['schedule_date']?.toString() ?? '-',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: 16,
                  color: AppColors.textGray,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${schedule['start_time']} - ${schedule['end_time']}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              '$bookedCount / $capacity applicants',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              isFull && !isSelected
                  ? 'No slots available'
                  : '$availableSlots slot(s) available',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isFull && !isSelected
                    ? AppColors.error
                    : AppColors.adminPrimary,
              ),
            ),
          ],
        );

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: EdgeInsets.all(isMobile ? 13 : 14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.adminPrimary.withValues(alpha: 0.06)
                : const Color(0xFFF8F9FC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? AppColors.adminPrimary
                  : const Color(0xFFE3E7EF),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    details,
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: button),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 16),
                    button,
                  ],
                ),
        );
      }).toList(),
    );
  }

  Future<void> _confirmScheduleBooking(dynamic exam, dynamic schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Exam Schedule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                exam['title']?.toString() ?? 'Admission Exam',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 14),

              Text('Date: ${schedule['schedule_date']}'),

              const SizedBox(height: 6),

              Text(
                'Time: ${schedule['start_time']} - '
                '${schedule['end_time']}',
              ),

              const SizedBox(height: 14),

              Text(
                _myBooking != null &&
                        _myBooking?['schedule_id'] != schedule['id']
                    ? 'You already have a selected schedule. '
                          'Do you want to change it to this schedule?'
                    : 'Are you sure you want to select this schedule?',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await AuthService.bookExamSchedule(widget.token, schedule['id']);

      await _loadMyBooking();

      if (!mounted) return;

      final schedules = await AuthService.getExamSchedules(
        widget.token,
        exam['id'],
      );

      if (!mounted) return;

      setState(() {
        _schedulesByExam[exam['id']] = schedules;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exam schedule selected successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to select schedule: $e')));
    }
  }

  Future<void> _loadMyBooking() async {
    if (!mounted) return;
    setState(() { _dashboardBookingLoading = true; _dashboardBookingError = false; });
    try {
      final booking = await AuthService.getMyAdmissionBooking(widget.token);

      if (!mounted) return;

      setState(() {
        _myBooking = booking;
      });
      if (mounted) setState(() { _dashboardBookingLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _dashboardBookingLoading = false; _dashboardBookingError = true; });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load selected schedule.')),
      );
    }
  }

  Widget _buildExamSchedulePage() {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 18 : 24,
        isMobile ? 18 : 22,
        isMobile ? 18 : 24,
        isMobile ? 18 : 40,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeading(
            title: 'Exam Schedule',
            subtitle: 'Select an available schedule for your admission examination.',
          ),
          const SizedBox(height: 22),
          Expanded(
            child: _admissionExams.isEmpty
                ? const Center(
                    child: Text(
                      'No admission exams available.',
                      style: TextStyle(color: AppColors.textGray),
                    ),
                  )
                : ListView.builder(
                    itemCount: _admissionExams.length,
                    itemBuilder: (context, index) {
                      final exam = _admissionExams[index];
                      final int examId = exam['id'];
                      final bool isExpanded = _expandedExamId == examId;

                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(isMobile ? 14 : 10),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(isMobile ? 14 : 10),
                            border: Border.all(
                              color: const Color(0xFFE3E7EF),
                            ),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: isMobile ? 14 : 18,
                                  vertical: 8,
                                ),
                                title: Text(
                                  exam['title']?.toString() ?? 'Admission Exam',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                subtitle: Text(
                                  exam['description']?.toString() ?? '',
                                  maxLines: isMobile ? 2 : null,
                                  overflow: isMobile
                                      ? TextOverflow.ellipsis
                                      : TextOverflow.visible,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textGray,
                                  ),
                                ),
                                trailing: Icon(
                                  isExpanded
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  color: AppColors.textGray,
                                ),
                                onTap: () {
                                  _toggleExamSchedule(examId);
                                },
                              ),
                              if (isExpanded)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    isMobile ? 12 : 18,
                                    0,
                                    isMobile ? 12 : 18,
                                    isMobile ? 12 : 18,
                                  ),
                                  child: _buildAvailableSchedules(exam),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

}
