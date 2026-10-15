part of '../user_management.dart';

extension _ModernUserManagement on _UserManagementState {
  Widget _buildModernUsers() => LayoutBuilder(builder: (context, box) {
    final compact = box.maxWidth < 920 || MediaQuery.textScalerOf(context).scale(14) > 19;
    final padding = box.maxWidth < 600 ? 18.0 : 28.0;
    final active = users.where((user) => user['is_active'] == true).length;
    return ColoredBox(color: AdminColors.adminBackground, child: RefreshIndicator(
      onRefresh: loadUsers,
      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverPadding(padding: EdgeInsets.fromLTRB(padding, padding, padding, 0),
          sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [AdminPageHeading(title: 'User Management',
              subtitle: 'Manage accounts, roles and department access.', actions: [
                OutlinedButton.icon(onPressed: isLoading ? null : loadUsers,
                  icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
                FilledButton.icon(onPressed: showAddUserDialog,
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 18), label: const Text('Add user'))]),
              const SizedBox(height: 24),
              if (_usersLoadError != null) ...[
                AdminPanel(child: Text(_usersLoadError!, style: const TextStyle(color: AdminColors.adminDanger))),
                const SizedBox(height: 18)],
              if (box.maxWidth >= 600) ...[
                LayoutBuilder(builder: (context, inner) {
                  final columns = MediaQuery.textScalerOf(context).scale(14) > 19 ? 1 : 3;
                  final width = (inner.maxWidth - (columns - 1) * 14) / columns;
                  return Wrap(spacing: 14, runSpacing: 14, children: [
                    SizedBox(width: width, child: AdminMetricCard(title: 'All accounts',
                      value: isLoading || _usersLoadError != null ? '—' : '${users.length}', icon: Icons.groups_outlined)),
                    SizedBox(width: width, child: AdminMetricCard(title: 'Active',
                      value: isLoading || _usersLoadError != null ? '—' : '$active', icon: Icons.check_circle_outline,
                      accent: AdminColors.adminSuccess)),
                    SizedBox(width: width, child: AdminMetricCard(title: 'Inactive',
                      value: isLoading || _usersLoadError != null ? '—' : '${users.length - active}', icon: Icons.block_outlined)),
                  ]);
                }), const SizedBox(height: 20)],
              AdminPanel(padding: const EdgeInsets.all(16), child: Column(children: [
                _buildUserSearchField(), const SizedBox(height: 8),
                if (compact) Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(tilePadding: EdgeInsets.zero, childrenPadding: EdgeInsets.zero,
                    title: const Text('Filter accounts', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(_modernFilterSummary(), style: const TextStyle(fontSize: 12)),
                    children: [_modernFilters()]))
                else _modernFilters(),
              ])), const SizedBox(height: 20),
              Row(children: [const Expanded(child: Text('Account directory',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                Text(isLoading ? 'Loading…' : '${filteredUsers.length} of ${users.length}',
                  style: const TextStyle(fontSize: 12, color: AdminColors.adminTextMuted))]),
              const SizedBox(height: 12),
              if (!compact && !isLoading && filteredUsers.isNotEmpty) _modernTableHeader(),
            ]))),
        if (isLoading)
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(50),
            child: Center(child: CircularProgressIndicator())))
        else if (filteredUsers.isEmpty)
          SliverPadding(padding: EdgeInsets.all(padding), sliver: SliverToBoxAdapter(
            child: AdminPanel(child: AdminEmptyState(icon: Icons.person_search_outlined,
              title: users.isEmpty ? (_usersLoadError != null ? 'Directory unavailable' : 'No accounts to display') : 'No matching accounts',
              message: users.isEmpty ? 'Add an account or refresh the directory.'
                : 'Try another search or clear the selected filters.',
              action: users.isEmpty ? OutlinedButton(onPressed: loadUsers, child: const Text('Refresh'))
                : TextButton(onPressed: _clearUserFilters, child: const Text('Clear filters'))))))
        else SliverPadding(padding: EdgeInsets.fromLTRB(padding, 0, padding, padding),
          sliver: SliverList(delegate: SliverChildBuilderDelegate((context, index) =>
            _modernUserRow(filteredUsers[index], compact: compact), childCount: filteredUsers.length))),
      ])));
  });

  String _modernFilterSummary() {
    final count = [selectedDepartmentFilter, selectedRoleFilter, selectedStatusFilter]
      .where((value) => value != 'ALL').length;
    return count == 0 ? 'All departments, roles and statuses' : '$count active filter${count == 1 ? '' : 's'}';
  }

  Widget _modernFilters() => LayoutBuilder(builder: (context, box) {
    final columns = box.maxWidth >= 750 ? 3 : box.maxWidth >= 460 ? 2 : 1;
    final width = (box.maxWidth - (columns - 1) * 12) / columns;
    final fields = [
      _buildFilterDropdown(label: 'Department', value: selectedDepartmentFilter,
        items: _departmentFilterItems(), icon: Icons.account_balance_outlined,
        onChanged: (value) => _applyUserFilters(department: value ?? 'ALL')),
      _buildFilterDropdown(label: 'Role', value: selectedRoleFilter,
        items: _roleFilterItems(), icon: Icons.badge_outlined,
        onChanged: (value) => _applyUserFilters(role: value ?? 'ALL')),
      _buildFilterDropdown(label: 'Status', value: selectedStatusFilter,
        items: _statusFilterItems(), icon: Icons.toggle_on_outlined,
        onChanged: (value) => _applyUserFilters(status: value ?? 'ALL')),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 10), Wrap(spacing: 12, runSpacing: 14,
        children: fields.map((field) => SizedBox(width: width, child: field)).toList()),
      if ([selectedDepartmentFilter, selectedRoleFilter, selectedStatusFilter].any((value) => value != 'ALL'))
        Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: _clearUserFilters,
          icon: const Icon(Icons.filter_alt_off_outlined, size: 17), label: const Text('Clear filters'))),
    ]);
  });

  Widget _modernTableHeader() => Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    decoration: const BoxDecoration(color: AdminColors.adminPrimarySoft,
      borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
    child: const Row(children: [
      Expanded(flex: 4, child: Text('User', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      Expanded(flex: 2, child: Text('Role', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      Expanded(flex: 2, child: Text('Department', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      Expanded(flex: 2, child: Text('Status', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
      SizedBox(width: 48),
    ]));

  Widget _modernUserRow(Map<String, dynamic> user, {required bool compact}) {
    final first = (user['first_name'] ?? '').toString();
    final last = (user['last_name'] ?? '').toString();
    final email = (user['email'] ?? '').toString();
    final full = '$first $last'.trim();
    final name = full.isEmpty ? (user['username'] ?? 'Unnamed user').toString() : full;
    final role = (user['role'] ?? 'STUDENT').toString();
    final code = (user['department_code'] ?? '').toString();
    final department = code.isNotEmpty ? code : (user['department_name'] ?? '—').toString();
    final active = user['is_active'] == true;
    final identity = Row(children: [UserProfileAvatar(
  token: widget.token,
  userId: user['id'],
  refreshKey: user,
  size: 40,
  
  fallback: CircleAvatar(radius: 20,
      backgroundColor: AdminColors.adminPrimarySoft, foregroundColor: AdminColors.adminPrimary,
      child: Text(_initials(first, last, email), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
),
      const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          maxLines: compact ? 2 : 1, overflow: TextOverflow.ellipsis), const SizedBox(height: 4),
          Tooltip(message: email, child: Text(email, maxLines: compact ? 2 : 1,
            overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12,
              color: AdminColors.adminTextMuted)))]))]);
    final menu = PopupMenuButton<String>(tooltip: 'Actions for $name',
      icon: const Icon(Icons.more_horiz, color: AdminColors.adminTextMuted),
      onSelected: (action) {
        switch (action) {
          case 'edit': showEditUserDialog(user); break;
          case 'delete': showDeleteUserDialog(user); break;
          case 'student': showCreateStudentAccountDialog(user); break;
          case 'send': showSendStudentLoginDialog(user); break;
        }
      }, itemBuilder: (context) => [
        const PopupMenuItem(value: 'edit', child: Text('Edit user')),
        if (role == 'APPLICANT')
          const PopupMenuItem(value: 'student', child: Text('Create student account')),
        if (role == 'STUDENT' && (user['school_email'] ?? '').toString().isNotEmpty)
          const PopupMenuItem(value: 'send', child: Text('Send student login')),
        const PopupMenuItem(value: 'delete', child: Text('Delete user',
          style: TextStyle(color: AdminColors.adminDanger))),
      ]);
    if (compact) return Padding(padding: const EdgeInsets.only(bottom: 12),
      child: AdminPanel(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [Expanded(child: identity), menu]), const SizedBox(height: 16),
        Align(alignment: Alignment.centerLeft, child: Wrap(spacing: 8, runSpacing: 8, children: [
          _modernTag(role.replaceAll('_', ' ')), _statusBadge(active), _modernTag(department)])),
      ])));
    return Container(decoration: const BoxDecoration(color: AdminColors.adminSurface,
      border: Border(bottom: BorderSide(color: AdminColors.adminBorder))),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(children: [Expanded(flex: 4, child: Padding(padding: const EdgeInsets.only(right: 16), child: identity)),
        Expanded(flex: 2, child: Padding(padding: const EdgeInsets.only(right: 12), child: Text(role.replaceAll('_', ' '),
          style: const TextStyle(fontSize: 12, color: AdminColors.adminTextMuted)))),
        Expanded(flex: 2, child: Padding(padding: const EdgeInsets.only(right: 12), child: Text(department,
          style: const TextStyle(fontSize: 12, color: AdminColors.adminTextMuted)))),
        Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: _statusBadge(active))),
        SizedBox(width: 48, child: menu)]));
  }

  Widget _modernTag(String label) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: AdminColors.adminSurfaceMuted, borderRadius: BorderRadius.circular(7)),
    child: Text(label, style: const TextStyle(fontSize: 11, color: AdminColors.adminTextMuted)));
}
