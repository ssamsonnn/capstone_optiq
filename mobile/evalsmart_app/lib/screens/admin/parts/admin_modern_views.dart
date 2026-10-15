part of '../admin_dashboard.dart';

extension _AdminModernViews on _AdminDashboardState {
  Widget _modernPage({required String title, required String subtitle,
    required List<Widget> children, List<Widget> actions = const [], Key? key}) {
    return LayoutBuilder(key: key, builder: (context, box) => RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(box.maxWidth < 600 ? 18 : 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AdminPageHeading(title: title, subtitle: subtitle, actions: actions),
          const SizedBox(height: 26),
          if (_isLoadingDashboard) ...[const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 20)],
          if (_dashboardError != null) ...[
            AdminPanel(child: Row(children: [
              const Icon(Icons.error_outline, color: AdminColors.adminDanger),
              const SizedBox(width: 12), Expanded(child: Text(_dashboardError!)),
              TextButton(onPressed: _loadDashboardData, child: const Text('Retry'))])),
            const SizedBox(height: 18)], ...children]))));
  }

  Widget _modernRefresh() => OutlinedButton.icon(
    onPressed: _isLoadingDashboard ? null : _loadDashboardData,
    icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('Refresh'));

  String _metricValue(int value) => _isLoadingDashboard || _dashboardError != null ? '—' : '$value';

  String _resultMetricValue(int value) => _resultsLoadError != null ? '—' : _metricValue(value);

  Widget _resultsNotice() => AdminPanel(child: Row(children: [
    const Icon(Icons.info_outline, color: AdminColors.adminWarning),
    const SizedBox(width: 12), Expanded(child: Text(_resultsLoadError!)),
  ]));

  Widget _buildModernDashboard({Key? key}) => _modernPage(key: key,
    title: 'Dashboard', subtitle: 'Welcome, ${widget.username}. Here is your system overview.',
    actions: [_modernRefresh(), FilledButton.icon(
      onPressed: () => _openUserManagement(addUser: true),
      icon: const Icon(Icons.person_add_alt_1_outlined, size: 18), label: const Text('Add user'))],
    children: [
      if (_resultsLoadError != null) ...[_resultsNotice(), const SizedBox(height: 18)],
      AdminMetricGrid(children: [
        AdminMetricCard(title: 'Total users', value: _metricValue(_totalUsers),
          icon: Icons.people_outline, detail: 'Registered accounts'),
        AdminMetricCard(title: 'Applicants', value: _metricValue(_totalApplicants),
          icon: Icons.person_search_outlined, detail: 'Admission applicants'),
        AdminMetricCard(title: 'Qualified', value: _resultMetricValue(_qualified),
          icon: Icons.check_circle_outline, detail: 'Recorded results', accent: AdminColors.adminSuccess),
        AdminMetricCard(title: 'Pending results', value: _resultMetricValue(_pendingResults),
          icon: Icons.schedule_outlined, detail: 'Awaiting a result', accent: AdminColors.adminWarning),
      ]),
      const SizedBox(height: 22),
      LayoutBuilder(builder: (context, box) {
        final activity = _modernActivityPanel();
        final side = Column(children: [_modernQuickActions(),
          const SizedBox(height: 18), _modernCalendar()]);
        if (box.maxWidth < 950) return Column(children: [activity,
          const SizedBox(height: 18), side]);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 6, child: activity), const SizedBox(width: 20),
          Expanded(flex: 4, child: side)]);
      }),
    ]);

  Widget _modernActivityPanel() => AdminPanel(title: 'Recent activity',
    subtitle: 'Account changes recorded by EvalSmart',
    child: _isLoadingActivity ? const Padding(padding: EdgeInsets.all(24),
      child: Center(child: CircularProgressIndicator()))
      : _activityLoadError != null || _dashboardError != null ? AdminEmptyState(icon: Icons.cloud_off_outlined,
        title: 'Activity unavailable', message: _activityLoadError ?? 'Refresh to load recent activity.')
      : _activityLogs.isEmpty ? const AdminEmptyState(icon: Icons.history_outlined,
        title: 'No recent activity', message: 'Account updates will appear here as your team works.')
      : Column(children: [for (var i = 0; i < _activityLogs.take(6).length; i++) ...[
          if (i > 0) const Divider(height: 1),
          _modernActivityRow(_activityLogs[i]),
        ]]));

  Widget _modernActivityRow(Map<String, dynamic> activity) {
    final description = (activity['description'] ?? activity['target_name'] ?? '').toString();
    final time = _relativeActivityTime(activity['created_at']);
    return Padding(padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
          color: AdminColors.adminPrimarySoft, borderRadius: BorderRadius.circular(11)),
          child: Icon(_activityIcon(activity), color: AdminColors.adminPrimary, size: 18)),
        const SizedBox(width: 13), Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_activityTitle(activity), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            if (description.isNotEmpty) ...[const SizedBox(height: 4), Text(description,
              style: const TextStyle(fontSize: 12, height: 1.5, color: AdminColors.adminTextMuted))],
            if (time.isNotEmpty) ...[const SizedBox(height: 5), Text(time,
              style: const TextStyle(fontSize: 11, color: AdminColors.adminTextMuted))]]))]));
  }

  Widget _modernQuickActions() => AdminPanel(title: 'Quick actions', child: Column(children: [
    _modernAction(Icons.manage_accounts_outlined, 'Manage users',
      'Roles, departments and account access', () => _openUserManagement()),
    const Divider(height: 18),
    _modernAction(Icons.bar_chart_outlined, 'View reports',
      'Admission results overview', () => setState(() => selectedIndex = 2)),
    const Divider(height: 18),
    _modernAction(Icons.person_outline, 'My profile',
      'Administrator account', () => setState(() => selectedIndex = 3)),
  ]));

  Widget _modernAction(IconData icon, String title, String subtitle, VoidCallback onTap) =>
    Material(color: Colors.transparent, child: InkWell(onTap: onTap,
      borderRadius: BorderRadius.circular(10), child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
          Icon(icon, size: 20, color: AdminColors.adminPrimary), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3), Text(subtitle, style: const TextStyle(
              fontSize: 12, color: AdminColors.adminTextMuted))])),
          const SizedBox(width: 6), const Icon(Icons.chevron_right, size: 18,
            color: AdminColors.adminTextMuted)]))));

  Widget _modernCalendar() {
    final month = _adminCalendarMonth;
    final offset = DateTime(month.year, month.month, 1).weekday % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final today = DateTime.now();
    return AdminPanel(title: _adminMonthLabel(month), subtitle: 'Calendar',
      action: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: 'Previous month', icon: const Icon(Icons.chevron_left, size: 19),
          onPressed: () => setState(() => _adminCalendarMonth = DateTime(month.year, month.month - 1))),
        IconButton(tooltip: 'Next month', icon: const Icon(Icons.chevron_right, size: 19),
          onPressed: () => setState(() => _adminCalendarMonth = DateTime(month.year, month.month + 1)))]),
      child: Column(children: [
        Row(children: ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((label) => Expanded(
          child: Center(child: Text(label, style: const TextStyle(fontSize: 11,
            fontWeight: FontWeight.w600, color: AdminColors.adminTextMuted))))).toList()),
        const SizedBox(height: 8),
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          itemCount: ((days + offset + 6) ~/ 7) * 7,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4, mainAxisExtent: 34),
          itemBuilder: (context, index) {
            final day = index - offset + 1;
            if (day < 1 || day > days) return const SizedBox.shrink();
            final current = today.year == month.year && today.month == month.month && today.day == day;
            return Container(alignment: Alignment.center,
              decoration: BoxDecoration(color: current ? AdminColors.adminPrimary : Colors.transparent,
                borderRadius: BorderRadius.circular(9)),
              child: Text('$day', style: TextStyle(fontSize: 12,
                color: current ? Colors.white : AdminColors.adminText)));
          })]));
  }

  Widget _buildModernReports({Key? key}) => _modernPage(key: key,
    title: 'Reports', subtitle: 'A clear summary of recorded admission results.',
    actions: [_modernRefresh()], children: [
      if (_resultsLoadError != null) ...[_resultsNotice(), const SizedBox(height: 18)],
      AdminMetricGrid(children: [
        AdminMetricCard(title: 'Results recorded', value: _resultMetricValue(_reportsGenerated), icon: Icons.assessment_outlined),
        AdminMetricCard(title: 'Qualified', value: _resultMetricValue(_qualified), icon: Icons.check_circle_outline,
          accent: AdminColors.adminSuccess),
        AdminMetricCard(title: 'Not qualified', value: _resultMetricValue(_notQualified), icon: Icons.cancel_outlined,
          accent: AdminColors.adminDanger),
        AdminMetricCard(title: 'Pending results', value: _resultMetricValue(_pendingResults), icon: Icons.schedule,
          accent: AdminColors.adminWarning)]),
      const SizedBox(height: 22),
      AdminPanel(title: 'Result status', subtitle: 'Counts from the current system overview', child: Column(children: [
        _modernStatusRow('Qualified', _qualified, AdminColors.adminSuccess),
        const Divider(height: 28), _modernStatusRow('Not qualified', _notQualified, AdminColors.adminDanger),
        const Divider(height: 28), _modernStatusRow('Pending results', _pendingResults, AdminColors.adminWarning)])),
      const SizedBox(height: 20),
      const AdminPanel(child: AdminEmptyState(icon: Icons.description_outlined,
        title: 'Report downloads are coming soon',
        message: 'The summary above is available now. Detailed report generation and downloads are not available yet.')),
    ]);

  Widget _modernStatusRow(String title, int count, Color color) {
    final total = _qualified + _notQualified + _pendingResults;
    final available = !_isLoadingDashboard && _dashboardError == null && _resultsLoadError == null;
    return Column(children: [Row(children: [Container(width: 8, height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 9),
      Expanded(child: Text(title)), Text(_resultMetricValue(count),
        style: const TextStyle(fontWeight: FontWeight.w600))]), const SizedBox(height: 10),
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
        value: available && total > 0 ? count / total : 0,
        minHeight: 6, color: color, backgroundColor: AdminColors.adminSurfaceMuted))]);
  }

  Widget _buildModernProfile() => _modernPage(
    key: const ValueKey('admin-profile'),
    title: 'My profile',
    subtitle: 'Manage your personal email and account security.',
    children: [
      AccountProfileSection(
        token: widget.token,
        fallbackUsername: widget.username,
        roleLabel: 'Administrator',
      ),
      const SizedBox(height: 20),
      AdminPanel(
        title: 'Session',
        subtitle: 'Sign out when you finish using this device.',
        child: OutlinedButton.icon(
          onPressed: _showLogoutDialog,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Log out'),
        ),
      ),
    ],
  );
}
