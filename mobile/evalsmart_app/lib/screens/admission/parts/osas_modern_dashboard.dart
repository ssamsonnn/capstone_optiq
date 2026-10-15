part of '../osas_dashboard.dart';

extension _OsasModernDashboard on _OsasDashboardState {
  void _openModernPage(String menu) {
    setState(() => _selectedMenu = menu);
    if (menu == 'Dashboard') _loadDashboardStats();
  }

  String _modernCount(int value) => _isLoadingStats || _statsError != null ? '—' : '$value';

  Widget _buildModernDashboard() => LayoutBuilder(builder: (context, box) {
    final canScan = kIsWeb || _isMobilePlatform;
    return RefreshIndicator(onRefresh: _loadDashboardStats,
      child: SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(box.maxWidth < 600 ? 18 : 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          OsasPageHeading(title: 'Admission overview',
            subtitle: 'Welcome, ${widget.username}. Manage applications, verification and results.',
            actions: [OutlinedButton.icon(onPressed: _isLoadingStats ? null : _loadDashboardStats,
              icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
              if (canScan) FilledButton.icon(onPressed: () => _openModernPage('OMR Scanner'),
                icon: const Icon(Icons.document_scanner_outlined, size: 18), label: const Text('Open scanner'))]),
          const SizedBox(height: 26),
          if (_isLoadingStats) ...[const LinearProgressIndicator(minHeight: 2), const SizedBox(height: 18)],
          if (_statsError != null) ...[OsasPanel(child: Row(children: [
            const Icon(Icons.cloud_off_outlined, color: AppColors.adminDanger),
            const SizedBox(width: 12), Expanded(child: Text(_statsError!)),
          ])), const SizedBox(height: 18)],
          OsasMetricGrid(children: [
            OsasMetricCard(title: 'Active exams', value: _modernCount(_activeExams),
              icon: Icons.assignment_outlined, detail: 'Available admission exams'),
            OsasMetricCard(title: 'Applicants', value: _modernCount(_totalApplicants),
              icon: Icons.people_outline, detail: 'Registered applicants'),
            OsasMetricCard(title: 'Qualified', value: _modernCount(_qualified),
              icon: Icons.check_circle_outline, detail: 'Recorded results', accent: AppColors.adminSuccess),
            OsasMetricCard(title: 'Pending results', value: _modernCount(_pendingResults),
              icon: Icons.schedule_outlined, detail: 'Awaiting a result', accent: AppColors.adminWarning),
          ]), const SizedBox(height: 24),
          LayoutBuilder(builder: (context, inner) {
            final applicants = _modernApplicants();
            final actions = _modernWorkflows(canScan: canScan);
            if (inner.maxWidth < 960) return Column(children: [actions,
              const SizedBox(height: 20), applicants]);
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 6, child: applicants), const SizedBox(width: 20),
              Expanded(flex: 4, child: actions)]);
          }),
          const SizedBox(height: 22), _modernResultSummary(),
        ])));
  });

  Widget _modernApplicants() => OsasPanel(title: 'Applicant overview',
    subtitle: 'A preview of the current applicant list',
    action: TextButton(onPressed: () => _openModernPage('Applicant Verification'), child: const Text('Review')),
    child: _isLoadingStats ? const Padding(padding: EdgeInsets.all(30),
      child: Center(child: CircularProgressIndicator()))
      : _statsError != null ? const OsasEmptyState(icon: Icons.cloud_off_outlined,
        title: 'Applicants unavailable', message: 'Refresh to load the latest admission records.')
      : _recentApplicants.isEmpty ? const OsasEmptyState(icon: Icons.people_outline,
        title: 'No applicants yet', message: 'Applicant records will appear here when they are available.')
      : Column(children: [for (var i = 0; i < _recentApplicants.length; i++) ...[
        if (i > 0) const Divider(height: 1),
        Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Row(children: [
          const CircleAvatar(backgroundColor: AppColors.primarySoft,
            child: Icon(Icons.person_outline, color: AppColors.adminPrimary)),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(_applicantName(_recentApplicants[i]), style: const TextStyle(fontSize: 14,
              fontWeight: FontWeight.w600)), const SizedBox(height: 4),
              Text(_applicantEmail(_recentApplicants[i]), style: const TextStyle(fontSize: 12,
                color: AppColors.textGray)), const SizedBox(height: 4),
              Text(_applicantCode(_recentApplicants[i]), style: const TextStyle(fontSize: 11,
                color: AppColors.textGray))])),
        ])),
      ]]));

  Widget _modernWorkflows({required bool canScan}) => OsasPanel(title: 'Quick actions',
    subtitle: 'Continue your admission work', child: Column(children: [
      _modernAction(Icons.how_to_reg_outlined, 'Verify applicants',
        'Review submitted requirements', 'Applicant Verification'),
      const Divider(height: 18),
      _modernAction(Icons.fact_check_outlined, 'Applicant results',
        'Review scores and qualification', 'Applicant Results'),
      if (!_isMobilePlatform) ...[
        const Divider(height: 18),
        _modernAction(Icons.assignment_outlined, 'Admission exams',
          'Manage exams, answer keys and schedules', 'Admission Exams'),
        const Divider(height: 18),
        _modernAction(Icons.description_outlined, 'Applications',
          'Manage application periods and requirements', 'Admission Applications'),
        const Divider(height: 18),
        _modernAction(Icons.school_outlined, 'Admission programs',
          'Review program qualification criteria', 'Admission Programs'),
      ],
      if (canScan) ...[const Divider(height: 18),
        _modernAction(Icons.document_scanner_outlined, 'OMR scanner',
          'Scan standardized answer sheets', 'OMR Scanner')],
    ]));

  Widget _modernAction(IconData icon, String title, String subtitle, String destination) =>
    Material(color: Colors.transparent, child: InkWell(
      onTap: () => _openModernPage(destination), borderRadius: BorderRadius.circular(12),
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
        Icon(icon, color: AppColors.adminPrimary, size: 21), const SizedBox(width: 13),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4), Text(subtitle, style: const TextStyle(fontSize: 12,
            height: 1.4, color: AppColors.textGray))])),
        const SizedBox(width: 8), const Icon(Icons.chevron_right, color: AppColors.textGray, size: 18),
      ]))));

  Widget _modernResultSummary() => OsasPanel(title: 'Result status',
    subtitle: 'Overview from recorded admission results', child: Column(children: [
      _modernStatus('Qualified', _qualified, AppColors.adminSuccess),
      const SizedBox(height: 20), _modernStatus('Not qualified', _notQualified, AppColors.adminDanger),
      const SizedBox(height: 20), _modernStatus('Pending results', _pendingResults, AppColors.adminWarning),
    ]));

  Widget _modernStatus(String label, int count, Color color) {
    final total = _qualified + _notQualified + _pendingResults;
    final available = !_isLoadingStats && _statsError == null;
    return Column(children: [Row(children: [Expanded(child: Text(label,
      style: const TextStyle(fontSize: 13))), Text(_modernCount(count),
        style: const TextStyle(fontWeight: FontWeight.w600))]), const SizedBox(height: 8),
      ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
        value: available && total > 0 ? count / total : 0, color: color,
        backgroundColor: AppColors.surfaceMuted, minHeight: 6))]);
  }
}
