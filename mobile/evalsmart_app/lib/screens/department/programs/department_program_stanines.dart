part of '../dept_dashboard.dart';

extension _DepartmentProgramStanineActions on _DeptDashboardState {
  Future<void> _loadProgramStanines() async {
    if (mounted) setState(() => _isLoadingProgramStanines = true);

    try {
      final data = await AuthService.getDepartmentProgramStanines(widget.token);
      if (!mounted) return;
      setState(() {
        _programStanines = data;
        _isLoadingProgramStanines = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingProgramStanines = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _editProgramStanine(dynamic rawProgram) async {
    final program = Map<String, dynamic>.from(rawProgram as Map);
    final programId = int.tryParse(program['id']?.toString() ?? '');
    if (programId == null) return;

    int? selectedStanine = int.tryParse(
      program['required_stanine']?.toString() ?? '',
    );

    final availableSections = ((program['available_sections'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final selectedSections = <String>{
      ...((program['required_sections'] as List?) ?? const []).map((e) => e.toString()),
    };

    final value = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return AlertDialog(
              title: const Text('Program Admission Requirements'),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${program['code'] ?? ''} - ${program['name'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Select only the standardized aptitude sections that applicants for this program are required to answer. Non-required sections are ignored during scoring.',
                        style: TextStyle(fontSize: 12, color: AppColors.textGray),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Required Aptitude Sections',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      ...availableSections.map(
                        (section) => CheckboxListTile(
                          value: selectedSections.contains(section),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(section),
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (checked) {
                            setLocalState(() {
                              if (checked == true) {
                                selectedSections.add(section);
                              } else {
                                selectedSections.remove(section);
                              }
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedStanine,
                        decoration: const InputDecoration(
                          labelText: 'Required Overall Stanine',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          9,
                          (index) => DropdownMenuItem<int>(
                            value: index + 1,
                            child: Text('Stanine ${index + 1}'),
                          ),
                        ),
                        onChanged: (value) {
                          setLocalState(() => selectedStanine = value);
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        selectedSections.isEmpty
                            ? 'Select at least one required section.'
                            : 'Overall stanine = sum of ${selectedSections.length} required section stanines ÷ ${selectedSections.length}, rounded to the nearest whole stanine.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: selectedSections.isEmpty
                              ? AdminColors.adminPrimary
                              : AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: selectedStanine == null || selectedSections.isEmpty
                      ? null
                      : () => Navigator.pop(
                            dialogContext,
                            {
                              'required_stanine': selectedStanine,
                              'required_sections': selectedSections.toList(),
                            },
                          ),
                  child: const Text('Save Requirements'),
                ),
              ],
            );
          },
        );
      },
    );

    if (value == null) return;

    try {
      await AuthService.updateDepartmentProgramRequiredStanine(
        widget.token,
        programId: programId,
        requiredStanine: value['required_stanine'] as int?,
        requiredSections: List<String>.from(value['required_sections'] as List),
      );
      await _loadProgramStanines();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Program admission requirements updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Widget _buildProgramStaninesPage() {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 18 : 30,
        24,
        isMobile ? 18 : 30,
        36,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Admission Stanine Requirements',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Choose the aptitude sections required by each program and set its minimum overall stanine.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textGray),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _isLoadingProgramStanines ? null : _loadProgramStanines,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AdminColors.adminSurfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminColors.adminBorder),
            ),
            child: const Text(
              'Only sections selected for the applicant\'s program are scored. Their stanines are added and divided by the number of required sections, then rounded to the nearest whole stanine.',
              style: TextStyle(fontSize: 12, color: AdminColors.adminTextMuted),
            ),
          ),
          const SizedBox(height: 18),
          if (_isLoadingProgramStanines)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_programStanines.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AdminColors.adminBorder),
              ),
              child: const Text(
                'No active admission programs are assigned to your department yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGray),
              ),
            )
          else
            ..._programStanines.map((raw) {
              final program = Map<String, dynamic>.from(raw as Map);
              final required = program['required_stanine'];
              final sections = ((program['required_sections'] as List?) ?? const [])
                  .map((e) => e.toString())
                  .toList();

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AdminColors.adminBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AdminColors.adminPrimary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.school_outlined,
                          color: AdminColors.adminPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${program['code'] ?? ''} - ${program['name'] ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              required == null
                                  ? 'Required overall stanine: Not configured'
                                  : 'Required overall stanine: $required',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGray,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sections.isEmpty
                                  ? 'Required sections: Not configured'
                                  : 'Required sections (${sections.length}): ${sections.join(', ')}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: sections.isEmpty
                                    ? AdminColors.adminPrimary
                                    : AppColors.textGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => _editProgramStanine(program),
                        icon: const Icon(Icons.tune_rounded, size: 17),
                        label: const Text('Configure'),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
