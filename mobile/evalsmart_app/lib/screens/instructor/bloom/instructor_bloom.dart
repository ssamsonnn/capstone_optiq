part of '../instructor_dashboard.dart';

extension _InstructorBloomActions on _InstructorDashboardState {
  Widget _buildExpandedSections(Map<String, dynamic> test) {
    const primaryMaroon = Color(0xFF7A0019);
    const softMaroon = Color(0xFFF8E8EC);
    const darkText = Color(0xFF1F2937);
    const mutedText = Color(0xFF667085);
    const border = Color(0xFFE5E7EB);

    final testId = _toInt(test['id']);

    if (testId == null) {
      return const SizedBox();
    }

    final sections = _sectionsByTest[testId] ?? [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: softMaroon,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.view_list_rounded,
                  color: primaryMaroon,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sections',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Organize the test questions into clear sections.',
                      style: TextStyle(color: mutedText, fontSize: 10),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  _showAddSectionDialog(testId);
                },
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Section'),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: primaryMaroon,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (sections.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFB),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.view_list_outlined,
                    color: Color(0xFF98A2B3),
                    size: 28,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No sections yet',
                    style: TextStyle(
                      color: darkText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Add a section to organize the test questions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedText, fontSize: 10),
                  ),
                ],
              ),
            )
          else
            ...sections.map((section) {
              final sectionId = _toInt(section['id']);

              final title = section['title']?.toString() ?? 'Untitled Section';

              final instructions = section['instructions']?.toString() ?? '';

              final questionCount = _toInt(section['question_count']) ?? 0;
              final startItem = _toInt(section['start_item']);
              final endItem = _toInt(section['end_item']);

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEAECF0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: softMaroon,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.segment_rounded,
                        color: primaryMaroon,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: darkText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 7,
                            runSpacing: 5,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: border),
                                ),
                                child: Text(
                                  '$questionCount question${questionCount == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: mutedText,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: border),
                                ),
                                child: Text(
                                  startItem == null || endItem == null
                                      ? 'No item range'
                                      : 'Items $startItem–$endItem',
                                  style: const TextStyle(
                                    color: mutedText,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (instructions.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            Text(
                              instructions,
                              style: const TextStyle(
                                color: mutedText,
                                fontSize: 10,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (sectionId != null)
                      PopupMenuButton<String>(
                        tooltip: 'Section Actions',
                        color: Colors.white,
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showEditSectionDialog(testId, section);
                          } else if (value == 'delete') {
                            _deleteSection(testId, sectionId, title);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 10),
                                Text('Edit Section'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Color(0xFFDC2626),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Delete Section',
                                  style: TextStyle(color: Color(0xFFDC2626)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _showAddSectionDialog(int testId) async {
    final questions =
        _questionsByTest[testId] ?? const <Map<String, dynamic>>[];
    final unassignedOrders =
        questions
            .where((question) => question['section'] == null)
            .map((question) => _toInt(question['order']))
            .whereType<int>()
            .toList()
          ..sort();
    var saved = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AcademicSectionDialog(
        initialStartItem: unassignedOrders.isEmpty
            ? null
            : unassignedOrders.first,
        onSave: (draft) async {
          await InstructorService.createAcademicTestSection(
            token: widget.token,
            testId: testId,
            title: draft.title,
            instructions: draft.instructions,
            startItem: draft.startItem,
            endItem: draft.endItem,
          );
          if (!mounted) return;
          await _loadTestDetails(testId, force: true);
          saved = true;
        },
      ),
    );

    if (saved && mounted) {
      _showMessage('Section and item range added successfully.');
    }
  }

  Future<void> _showEditSectionDialog(int testId, dynamic section) async {
    final sectionId = _toInt(section['id']);
    if (sectionId == null) {
      _showMessage('Invalid section.', isError: true);
      return;
    }
    var saved = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AcademicSectionDialog(
        initialTitle: section['title']?.toString() ?? '',
        initialInstructions: section['instructions']?.toString() ?? '',
        initialStartItem: _toInt(section['start_item']),
        initialEndItem: _toInt(section['end_item']),
        onSave: (draft) async {
          await InstructorService.updateAcademicTestSection(
            token: widget.token,
            sectionId: sectionId,
            title: draft.title,
            instructions: draft.instructions,
            startItem: draft.startItem,
            endItem: draft.endItem,
          );
          if (!mounted) return;
          await _loadTestDetails(testId, force: true);
          saved = true;
        },
      ),
    );

    if (saved && mounted) {
      _showMessage('Section and item range updated successfully.');
    }
  }

  Future<void> _deleteSection(int testId, int sectionId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Section'),
          content: Text('Are you sure you want to delete "$title"?'),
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
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await InstructorService.deleteAcademicTestSection(
        token: widget.token,
        sectionId: sectionId,
      );

      if (!mounted) {
        return;
      }

      await _loadTestDetails(testId, force: true);

      _showMessage('Section deleted successfully.');
    } catch (e) {
      _showMessage(_cleanError(e), isError: true);
    }
  }
  // =========================================================
  // BLOOM'S TAXONOMY TRACKER
  // =========================================================

  Widget _buildBloomTracker(Map<String, dynamic> test) {
    final testId = _toInt(test['id']);
    if (testId == null) return const SizedBox.shrink();
    final tracker = _bloomBlueprintByTest[testId];
    if (tracker == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Loading Bloom question counts...'),
      );
    }
    return BloomProgressPanel(
      tracker: tracker,
      busy: _loadingTestDetails.contains(testId),
      onAutoTargets: () =>
          _showBloomTargetsDialog(testId, useCurrentCounts: true),
      onEditTargets: () => _showBloomTargetsDialog(testId),
      onRefreshLabels: () => _refreshBloomLabels(testId),
    );
  }

  Future<void> _showBloomTargetsDialog(
    int testId, {
    bool useCurrentCounts = false,
  }) async {
    final tracker = _bloomBlueprintByTest[testId];
    if (tracker == null || _loadingTestDetails.contains(testId)) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BloomTargetsDialog(
        tracker: tracker,
        useCurrentCounts: useCurrentCounts,
        onSave: (targets) async {
          final updated = await InstructorService.saveBloomBlueprint(
            token: widget.token,
            testId: testId,
            targets: targets,
          );
          if (!mounted) return;
          setState(() => _bloomBlueprintByTest[testId] = updated);
        },
      ),
    );
  }

  Future<void> _refreshBloomLabels(int testId) async {
    if (_loadingTestDetails.contains(testId)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Refresh automatic Bloom labels?'),
        content: const Text(
          'Recheck all existing questions using the updated classifier. '
          'This replaces their current Bloom labels, but leaves questions, answer keys, '
          'TOS targets, paper IDs and saved scores unchanged. '
          'The new labels are suggestions and still need instructor review.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Refresh Labels'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _loadingTestDetails.contains(testId))
      return;
    setState(() => _loadingTestDetails.add(testId));
    try {
      final response = await InstructorService.refreshBloomLabels(
        token: widget.token,
        testId: testId,
      );
      if (!mounted) return;
      setState(() {
        _bloomBlueprintByTest[testId] = Map<String, dynamic>.from(
          response['tracker'] as Map,
        );
        _questionsByTest[testId] = (response['questions'] as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
      });
      _showMessage(
        'Bloom labels refreshed. Review them before setting targets.',
      );
    } catch (error) {
      if (mounted) _showMessage(_cleanError(error), isError: true);
    } finally {
      if (mounted) setState(() => _loadingTestDetails.remove(testId));
    }
  }

  // =========================================================
  // EXPANDED QUESTIONS
  // =========================================================
}
