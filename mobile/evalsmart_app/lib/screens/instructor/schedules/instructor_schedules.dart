part of '../instructor_dashboard.dart';

extension _InstructorSchedulesActions on _InstructorDashboardState {
  Widget _buildExpandedSchedules(
    Map<String, dynamic> test,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);
    const softMaroon =
        Color(0xFFF8E8EC);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);

    final testId =
        _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final schedules =
        _schedulesByTest[testId] ??
        [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          12,
        ),
        border: Border.all(
          color: border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration:
                    BoxDecoration(
                  color: softMaroon,
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .event_note_rounded,
                  color:
                      primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(
                width: 11,
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Schedules / Batches',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 16,
                        fontWeight:
                            FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Create test schedules and manage batch capacity.',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  _showCreateScheduleDialog(
                    testId,
                  );
                },
                icon: const Icon(
                  Icons.add_rounded,
                  size: 17,
                ),
                label:
                    const Text(
                  'Add Batch',
                ),
                style:
                    ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor:
                      primaryMaroon,
                  foregroundColor:
                      Colors.white,
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(
                      9,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          if (schedules.isEmpty)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 16,
                vertical: 30,
              ),
              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFFFAFAFB,
                ),
                borderRadius:
                    BorderRadius.circular(
                  10,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons
                        .event_busy_outlined,
                    color:
                        Color(
                      0xFF98A2B3,
                    ),
                    size: 30,
                  ),
                  SizedBox(
                    height: 8,
                  ),
                  Text(
                    'No batches yet',
                    style: TextStyle(
                      color:
                          darkText,
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  SizedBox(
                    height: 3,
                  ),
                  Text(
                    'Create a schedule or batch for this test.',
                    textAlign:
                        TextAlign.center,
                    style: TextStyle(
                      color:
                          mutedText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            )
          else
            ...schedules.map(
              (schedule) =>
                  _scheduleCard(
                test,
                schedule,
              ),
            ),
        ],
      ),
    );
  }

  Widget _scheduleCard(
    Map<String, dynamic> test,
    Map<String, dynamic> schedule,
  ) {
    const primaryMaroon =
        Color(0xFF7A0019);
    const softMaroon =
        Color(0xFFF8E8EC);
    const darkText =
        Color(0xFF1F2937);
    const mutedText =
        Color(0xFF667085);
    const border =
        Color(0xFFE5E7EB);
    const success =
        Color(0xFF15803D);
    const successSoft =
        Color(0xFFECFDF3);

    final testId =
        _toInt(test['id']);

    final scheduleId =
        _toInt(schedule['id']);

    final participantCount =
        _toInt(
          schedule[
              'participant_count'],
        ) ??
        0;

    final capacity =
        _toInt(
          schedule['capacity'],
        ) ??
        0;

    final isActive =
        schedule['is_active'] !=
        false;

    final percentage =
        capacity <= 0
            ? 0.0
            : (participantCount /
                    capacity)
                .clamp(
              0.0,
              1.0,
            );

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 9,
      ),
      padding: const EdgeInsets.all(
        14,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFFAFAFB,
        ),
        borderRadius:
            BorderRadius.circular(
          10,
        ),
        border: Border.all(
          color: const Color(
            0xFFEAECF0,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration:
                BoxDecoration(
              color: softMaroon,
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            child: const Icon(
              Icons.groups_2_outlined,
              color:
                  primaryMaroon,
              size: 20,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment:
                      WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${schedule['schedule_date'] ?? ''}',
                      style:
                          const TextStyle(
                        color: darkText,
                        fontSize: 12,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            isActive
                                ? successSoft
                                : const Color(
                                    0xFFF2F4F7,
                                  ),
                        borderRadius:
                            BorderRadius.circular(
                          20,
                        ),
                      ),
                      child: Text(
                        isActive
                            ? 'ACTIVE'
                            : 'INACTIVE',
                        style:
                            TextStyle(
                          color:
                              isActive
                                  ? success
                                  : mutedText,
                          fontSize: 8,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 7,
                ),

                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _scheduleMetaChip(
                      icon: Icons
                          .schedule_rounded,
                      label:
                          '${_friendlyTime(schedule['start_time'])} - ${_friendlyTime(schedule['end_time'])}',
                    ),
                    _scheduleMetaChip(
                      icon: Icons
                          .groups_outlined,
                      label:
                          '$participantCount / $capacity students',
                    ),
                  ],
                ),

                const SizedBox(
                  height: 10,
                ),

                ClipRRect(
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                  child:
                      LinearProgressIndicator(
                    value:
                        percentage,
                    minHeight: 5,
                    backgroundColor:
                        const Color(
                      0xFFEDEFF2,
                    ),
                    valueColor:
                        const AlwaysStoppedAnimation<
                            Color>(
                      primaryMaroon,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (
            testId != null &&
            scheduleId != null
          ) ...[
            const SizedBox(
              width: 8,
            ),
            PopupMenuButton<String>(
              tooltip:
                  'Batch Actions',
              color:
                  Colors.white,
              onSelected:
                  (value) {
                if (value ==
                    'edit') {
                  _showEditScheduleDialog(
                    testId,
                    schedule,
                  );
                } else if (
                  value ==
                      'delete'
                ) {
                  _deleteSchedule(
                    testId,
                    scheduleId,
                  );
                }
              },
              itemBuilder:
                  (context) =>
                      const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(
                        Icons
                            .edit_outlined,
                        size: 18,
                      ),
                      SizedBox(
                        width: 10,
                      ),
                      Text(
                        'Edit Batch',
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value:
                      'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons
                            .delete_outline,
                        size: 18,
                        color:
                            Color(
                          0xFFDC2626,
                        ),
                      ),
                      SizedBox(
                        width: 10,
                      ),
                      Text(
                        'Delete Batch',
                        style:
                            TextStyle(
                          color:
                              Color(
                            0xFFDC2626,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _scheduleMetaChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color: const Color(
            0xFFE5E7EB,
          ),
        ),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: const Color(
              0xFF667085,
            ),
          ),
          const SizedBox(
            width: 5,
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(
                0xFF667085,
              ),
              fontSize: 9,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }


  // =========================================================
  // ADD TEST
  // =========================================================

  Future<void> _showCreateScheduleDialog(int testId) async {
    await _showScheduleEditorDialog(testId: testId, title: 'Add Batch');
  }

  // =========================================================
  // EDIT BATCH
  // =========================================================

  Future<void> _showEditScheduleDialog(
    int testId,
    Map<String, dynamic> schedule,
  ) async {
    await _showScheduleEditorDialog(
      testId: testId,
      title: 'Edit Batch',
      schedule: schedule,
    );
  }

  Future<void> _showScheduleEditorDialog({
    required int testId,
    required String title,
    Map<String, dynamic>? schedule,
  }) async {
    DateTime? scheduleDate = _tryParseDate(schedule?['schedule_date']);
    TimeOfDay? startTime = _tryParseTime(schedule?['start_time']);
    TimeOfDay? endTime = _tryParseTime(schedule?['end_time']);
    final capacityController = TextEditingController(
      text: schedule?['capacity']?.toString() ?? '30',
    );
    bool isActive = schedule?['is_active'] != false;
    bool saving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: scheduleDate ?? DateTime.now(),
                                  firstDate: DateTime(2025),
                                  lastDate: DateTime(2035),
                                );

                                if (picked != null) {
                                  setDialogState(() {
                                    scheduleDate = picked;
                                  });
                                }
                              },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          scheduleDate == null
                              ? 'Schedule Date'
                              : _formatPickerDate(scheduleDate!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          startTime ??
                                          const TimeOfDay(hour: 8, minute: 0),
                                    );

                                    if (picked != null) {
                                      setDialogState(() {
                                        startTime = picked;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              startTime == null
                                  ? 'Start Time'
                                  : startTime!.format(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: saving
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime:
                                          endTime ??
                                          const TimeOfDay(hour: 10, minute: 0),
                                    );

                                    if (picked != null) {
                                      setDialogState(() {
                                        endTime = picked;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              endTime == null
                                  ? 'End Time'
                                  : endTime!.format(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: capacityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Capacity'),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active'),
                      value: isActive,
                      onChanged: saving
                          ? null
                          : (value) {
                              setDialogState(() {
                                isActive = value;
                              });
                            },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final capacity = int.tryParse(
                            capacityController.text.trim(),
                          );

                          if (scheduleDate == null ||
                              startTime == null ||
                              endTime == null ||
                              capacity == null ||
                              capacity <= 0) {
                            _showMessage(
                              'Complete the batch details correctly.',
                              isError: true,
                            );
                            return;
                          }

                          if (_minutesOfDay(endTime!) <=
                              _minutesOfDay(startTime!)) {
                            _showMessage(
                              'End time must be later than start time.',
                              isError: true,
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final scheduleId = _toInt(schedule?['id']);

                            if (scheduleId == null) {
                              await InstructorService.createTestSchedule(
                                token: widget.token,
                                testId: testId,
                                scheduleDate: scheduleDate!,
                                startTime: _apiTime(startTime!),
                                endTime: _apiTime(endTime!),
                                capacity: capacity,
                                isActive: isActive,
                              );
                            } else {
                              await InstructorService.updateTestSchedule(
                                token: widget.token,
                                scheduleId: scheduleId,
                                scheduleDate: scheduleDate,
                                startTime: _apiTime(startTime!),
                                endTime: _apiTime(endTime!),
                                capacity: capacity,
                                isActive: isActive,
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);
                            _showMessage(
                              scheduleId == null
                                  ? 'Batch created successfully.'
                                  : 'Batch updated successfully.',
                            );

                            await _loadTestDetails(testId, force: true);

                            final subjectId = _toInt(_selectedSubject?['id']);
                            if (subjectId != null) {
                              await _loadTests(subjectId);
                            }
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                            });

                            _showMessage(_cleanError(e), isError: true);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    capacityController.dispose();
  }

  // =========================================================
  // DELETE BATCH
  // =========================================================

  Future<void> _deleteSchedule(int testId, int scheduleId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Batch'),
          content: const Text(
            'Deleting this batch will also remove its student assignments.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await InstructorService.deleteTestSchedule(
        token: widget.token,
        scheduleId: scheduleId,
      );

      if (!mounted) return;

      _showMessage('Batch deleted.');
      await _loadTestDetails(testId, force: true);

      final subjectId = _toInt(_selectedSubject?['id']);
      if (subjectId != null) {
        await _loadTests(subjectId);
      }
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }

  // =========================================================
  // BATCH STUDENTS
  // =========================================================

  Future<void> _showBatchStudentsDialog(
    int testId,
    Map<String, dynamic> schedule,
  ) async {
    final scheduleId = _toInt(schedule['id']);

    if (scheduleId == null) return;

    List<Map<String, dynamic>> available = [];
    List<Map<String, dynamic>> participants = [];
    final selectedIds = <int>{};
    bool loading = true;
    bool saving = false;

    Future<void> loadData(void Function(void Function()) setDialogState) async {
      try {
        final results = await Future.wait([
          InstructorService.getBatchAvailableStudents(
            token: widget.token,
            scheduleId: scheduleId,
          ),
          InstructorService.getBatchParticipants(
            token: widget.token,
            scheduleId: scheduleId,
          ),
        ]);

        setDialogState(() {
          available = List<Map<String, dynamic>>.from(results[0]);
          participants = List<Map<String, dynamic>>.from(results[1]);
          selectedIds.clear();
          loading = false;
        });
      } catch (e) {
        setDialogState(() {
          loading = false;
        });
        _showMessage(_cleanError(e), isError: true);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (loading && available.isEmpty && participants.isEmpty) {
              Future.microtask(() => loadData(setDialogState));
            }

            final selectable = available.where((student) {
              final alreadyAssigned = student['already_assigned'] == true;
              final assignedHere = student['assigned_to_this_batch'] == true;
              return !alreadyAssigned || assignedHere;
            }).toList();

            return AlertDialog(
              title: const Text('Batch Students'),
              content: SizedBox(
                width: 760,
                height: 560,
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Available Enrolled Students',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: selectable.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No available enrolled students.',
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: selectable.length,
                                          itemBuilder: (context, index) {
                                            final student = selectable[index];
                                            final id = _toInt(student['id']);
                                            if (id == null) {
                                              return const SizedBox();
                                            }

                                            final assignedHere =
                                                student['assigned_to_this_batch'] ==
                                                true;

                                            return CheckboxListTile(
                                              dense: true,
                                              value: assignedHere
                                                  ? true
                                                  : selectedIds.contains(id),
                                              onChanged: assignedHere
                                                  ? null
                                                  : (checked) {
                                                      setDialogState(() {
                                                        if (checked == true) {
                                                          selectedIds.add(id);
                                                        } else {
                                                          selectedIds.remove(
                                                            id,
                                                          );
                                                        }
                                                      });
                                                    },
                                              title: Text(
                                                student['full_name']
                                                        ?.toString() ??
                                                    student['username']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              subtitle: Text(
                                                assignedHere
                                                    ? 'Already in this batch'
                                                    : student['email']
                                                              ?.toString() ??
                                                          '',
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const VerticalDivider(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Students in Batch (${participants.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: participants.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'No students assigned yet.',
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: participants.length,
                                          itemBuilder: (context, index) {
                                            final participant =
                                                participants[index];
                                            final studentId = _toInt(
                                              participant['student'],
                                            );

                                            return ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              title: Text(
                                                participant['student_name']
                                                        ?.toString() ??
                                                    participant['student_username']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              subtitle: Text(
                                                participant['student_email']
                                                        ?.toString() ??
                                                    '',
                                              ),
                                              trailing: studentId == null
                                                  ? null
                                                  : Wrap(
                                                      spacing: 2,
                                                      children: [
                                                        IconButton(
                                                          tooltip:
                                                              'Remove from Batch',
                                                          onPressed: () async {
                                                            try {
                                                              await InstructorService.removeStudentFromBatch(
                                                                token: widget
                                                                    .token,
                                                                scheduleId:
                                                                    scheduleId,
                                                                studentId:
                                                                    studentId,
                                                              );
                                                              await loadData(
                                                                setDialogState,
                                                              );
                                                              await _loadTestDetails(
                                                                testId,
                                                                force: true,
                                                              );
                                                            } catch (e) {
                                                              _showMessage(
                                                                _cleanError(e),
                                                                isError: true,
                                                              );
                                                            }
                                                          },
                                                          icon: const Icon(
                                                            Icons.close,
                                                            color:
                                                                AppColors.error,
                                                            size: 19,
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
                          ),
                        ],
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
                ElevatedButton.icon(
                  onPressed: selectedIds.isEmpty || saving
                      ? null
                      : () async {
                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            await InstructorService.addStudentsToBatch(
                              token: widget.token,
                              scheduleId: scheduleId,
                              studentIds: selectedIds.toList(),
                            );

                            await loadData(setDialogState);
                            await _loadTestDetails(testId, force: true);

                            if (!mounted) return;
                            _showMessage(
                              'Students added to batch successfully.',
                            );
                          } catch (e) {
                            _showMessage(_cleanError(e), isError: true);
                          } finally {
                            setDialogState(() {
                              saving = false;
                            });
                          }
                        },
                  icon: const Icon(Icons.person_add_outlined),
                  label: const Text('Add Selected'),
                ),
              ],
            );
          },
        );
      },
    );
  }                                                                                                       

}
