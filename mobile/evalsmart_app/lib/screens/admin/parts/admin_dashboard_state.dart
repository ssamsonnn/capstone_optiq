part of '../admin_dashboard.dart';

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;

  bool _isLoadingDashboard = true;
  String? _dashboardError;
  String? _resultsLoadError;
  String? _activityLoadError;

  int _totalUsers = 0;
  int _totalApplicants = 0;

  int _reportsGenerated = 0;
  int _qualified = 0;
  int _notQualified = 0;
  int _pendingResults = 0;

  List<Map<String, dynamic>> _activityLogs = [];
  bool _isLoadingActivity = true;
  bool _openAddUserOnLoad = false;

  DateTime _adminCalendarMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  final List<_MenuItem> menuItems = const [
    _MenuItem(
      icon: Icons.dashboard_outlined,
      title: 'Dashboard',
    ),
    _MenuItem(
      icon: Icons.people_outline_rounded,
      title: 'User Management',
    ),
    _MenuItem(
      icon: Icons.bar_chart_outlined,
      title: 'Reports',
    ),
    _MenuItem(
      icon: Icons.person_outline,
      title: 'Settings',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(data: AdminDesign.theme, child: LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 900) return _buildMobileScaffold();
      return Scaffold(backgroundColor: AdminColors.adminBackground,
        body: AdminWorkspace(child: Row(children: [
          _buildSidebar(), Expanded(child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
            child: _buildSelectedPage())),
        ])));
    }));
  }

  Widget _mobilePageHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AdminColors.adminPrimarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AdminColors.adminPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AdminColors.adminText,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AdminColors.adminTextMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mobileStatCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AdminColors.adminBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AdminColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: AdminColors.adminPrimary,
              size: 19,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: AdminColors.adminText,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AdminColors.adminTextMuted,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AdminColors.adminSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminColors.adminBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AdminColors.adminPrimarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: AdminColors.adminPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AdminColors.adminText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AdminColors.adminTextMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AdminColors.adminTextMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mobileActivityCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.adminBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AdminColors.adminPrimarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AdminColors.adminPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AdminColors.adminText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AdminColors.adminTextMuted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required String title,
  }) {
    final isSelected =
        selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(
        left: 6,
        bottom: 4,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              selectedIndex = index;
            });

            if (index == 0) {
              _loadDashboardData();
            }
          },
          borderRadius:
              const BorderRadius.only(
            topLeft:
                Radius.circular(24),
            bottomLeft:
                Radius.circular(24),
          ),
          child: SizedBox(
            height: 44,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<
                    double>(
                  tween: Tween<double>(
                    end: isSelected
                        ? 1.0
                        : 0.0,
                  ),
                  duration:
                      const Duration(
                    milliseconds: 280,
                  ),
                  curve:
                      Curves.easeOutCubic,
                  builder: (
                    context,
                    value,
                    child,
                  ) {
                    return Align(
                      alignment:
                          Alignment
                              .centerRight,
                      child:
                          FractionallySizedBox(
                        widthFactor:
                            value,
                        heightFactor: 1,
                        alignment:
                            Alignment
                                .centerRight,
                        child: child,
                      ),
                    );
                  },
                  child:
                      const DecoratedBox(
                    decoration:
                        BoxDecoration(
                      color: AdminColors
                          .adminBackground,
                      borderRadius:
                          BorderRadius.only(
                        topLeft:
                            Radius.circular(
                          24,
                        ),
                        bottomLeft:
                            Radius.circular(
                          24,
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  right: -1,
                  top: -12,
                  child:
                      IgnorePointer(
                    child:
                        AnimatedOpacity(
                      duration:
                          const Duration(
                        milliseconds:
                            180,
                      ),
                      opacity:
                          isSelected
                              ? 1
                              : 0,
                      child:
                          const CustomPaint(
                        size:
                            Size(12, 12),
                        painter:
                            _AdminSidebarConcaveCornerPainter(
                          isTop: true,
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  right: -1,
                  bottom: -12,
                  child:
                      IgnorePointer(
                    child:
                        AnimatedOpacity(
                      duration:
                          const Duration(
                        milliseconds:
                            180,
                      ),
                      opacity:
                          isSelected
                              ? 1
                              : 0,
                      child:
                          const CustomPaint(
                        size:
                            Size(12, 12),
                        painter:
                            _AdminSidebarConcaveCornerPainter(
                          isTop: false,
                        ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 15,
                  ),
                  child: Row(
                    children: [
                      TweenAnimationBuilder<
                          Color?>(
                        tween:
                            ColorTween(
                          end: isSelected
                              ? AdminColors
                                  .adminPrimary
                              : AdminColors.adminText
                                  .withValues(
                                  alpha:
                                      0.88,
                                ),
                        ),
                        duration:
                            const Duration(
                          milliseconds:
                              220,
                        ),
                        builder: (
                          context,
                          color,
                          _,
                        ) {
                          return Icon(
                            icon,
                            size: 19,
                            color: color,
                          );
                        },
                      ),
                      const SizedBox(
                        width: 11,
                      ),
                      Expanded(
                        child:
                            AnimatedDefaultTextStyle(
                          duration:
                              const Duration(
                            milliseconds:
                                220,
                          ),
                          curve:
                              Curves.easeOut,
                          style:
                              TextStyle(
                            fontSize:
                                12.5,
                            fontWeight:
                                isSelected
                                    ? FontWeight
                                        .w800
                                    : FontWeight
                                        .w600,
                            color:
                                isSelected
                                    ? AdminColors
                                        .adminPrimary
                                    : AdminColors.adminText
                                        .withValues(
                                        alpha:
                                            0.88,
                                      ),
                          ),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _desktopProfileCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
      decoration: BoxDecoration(
        color: AdminColors.adminSurface,
        border: Border.all(color: AdminColors.adminBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AdminColors.adminPrimarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              size: 18,
              color: AdminColors.adminPrimary,
            ),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.username,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.adminText,
                ),
              ),
              const Text(
                'Administrator',
                style: TextStyle(
                  fontSize: 9.5,
                  color: AdminColors.adminTextMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdminDashboardHeader() {
    return Container(
      width: double.infinity,
      constraints:
          const BoxConstraints(
        minHeight: 124,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AdminColors.adminPrimary,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.20,
              child: Image.asset(
                'assets/images/enverga_login_background.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AdminColors.adminPrimary,
                    AdminColors.adminPrimary.withValues(alpha: 0.88),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.48, 1],
                ),
              ),
            ),
          ),

          Padding(
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 20,
              vertical: 17,
            ),
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .center,
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Text(
                        'SYSTEM ADMINISTRATION',
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              FontWeight
                                  .w700,
                          letterSpacing:
                              0.7,
                          color: Colors
                              .white
                              .withValues(
                            alpha: 0.72,
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 5,
                      ),

                      const Text(
                        'Admin Dashboard',
                        style:
                            TextStyle(
                          fontSize: 28,
                          fontWeight:
                              FontWeight
                                  .w900,
                          color:
                              Colors.white,
                          height: 1.05,
                        ),
                      ),

                      const SizedBox(
                        height: 6,
                      ),

                      Text(
                        'Welcome, ${widget.username}. Monitor system accounts, admission results, reports, and administrator activity in one place.',
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          color: Colors
                              .white
                              .withValues(
                            alpha: 0.78,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  width: 18,
                ),

                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration:
                      BoxDecoration(
                    color: Colors
                        .white
                        .withValues(
                      alpha: 0.12,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(
                      12,
                    ),
                    border: Border.all(
                      color: Colors
                          .white
                          .withValues(
                        alpha: 0.14,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons
                            .calendar_month_outlined,
                        color:
                            Colors.white,
                        size: 18,
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Text(
                        _adminHeroDateLabel(),
                        style:
                            const TextStyle(
                          fontSize: 11,
                          fontWeight:
                              FontWeight
                                  .w700,
                          color:
                              Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildDashboardPage({required Key key}) {
    return _buildModernDashboard(key: key);
  }


  Widget _buildStatisticCard(
    _StatisticData data,
  ) {
    Color background =
        const Color(0xFFEAF1F7);
    Color iconBackground =
        const Color(0xFFD9E2E9);
    Color iconColor =
        AdminColors.adminPrimary;

    switch (data.title) {
      case 'Total Users':
        background =
            const Color(0xFFEAF1F7);
        iconBackground =
            const Color(0xFFD9E2E9);
        iconColor =
            AdminColors.adminPrimary;
        break;

      case 'Reports Generated':
        background =
            const Color(0xFFF7F9FC);
        iconBackground =
            const Color(0xFFD9E2E9);
        iconColor =
            const Color(0xFF2563EB);
        break;

      case 'Total Applicants':
        background =
            const Color(0xFFF9EFFB);
        iconBackground =
            const Color(0xFFF0DDF5);
        iconColor =
            const Color(0xFF8B3FA8);
        break;

      case 'Qualified':
        background =
            const Color(0xFFECFDF3);
        iconBackground =
            const Color(0xFFD7F7E3);
        iconColor =
            const Color(0xFF15803D);
        break;

      case 'Not Qualified':
        background =
            const Color(0xFFFEF2F2);
        iconBackground =
            const Color(0xFFFEE2E2);
        iconColor =
            const Color(0xFFDC2626);
        break;

      case 'Pending Results':
        background =
            const Color(0xFFFFF7ED);
        iconBackground =
            const Color(0xFFFFE9C7);
        iconColor =
            const Color(0xFFD97706);
        break;
    }

    return Container(
      padding:
          const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(
              alpha: 0.025,
            ),
            blurRadius: 12,
            offset:
                const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(
              color:
                  iconBackground,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
            ),
            child: Icon(
              data.icon,
              size: 21,
              color: iconColor,
            ),
          ),
          const SizedBox(
            width: 14,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment
                      .center,
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  data.value,
                  style:
                      const TextStyle(
                    fontSize: 21,
                    fontWeight:
                        FontWeight.w800,
                    color:
                        AdminColors
                            .adminText,
                  ),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  data.title,
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 10.5,
                    color:
                        AdminColors
                            .adminTextMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  String _activityTitle(
    Map<String, dynamic> activity,
  ) {
    final label = (activity['action_label'] ?? '')
        .toString()
        .trim();

    if (label.isNotEmpty) {
      return label;
    }

    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
        return 'Created account';
      case 'EDITED_ACCOUNT':
        return 'Edited account';
      case 'DELETED_ACCOUNT':
        return 'Deleted account';
      case 'CHANGED_ACCOUNT_STATUS':
        return 'Changed account status';
      case 'UPDATED_SYSTEM_SETTINGS':
        return 'Updated system settings';
      case 'CREATED_RECORD':
        return 'Created record';
      case 'UPDATED_RECORD':
        return 'Updated record';
      case 'DELETED_RECORD':
        return 'Deleted record';
      default:
        return 'Admin activity';
    }
  }

  IconData _activityIcon(
    Map<String, dynamic> activity,
  ) {
    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
        return Icons.person_add_alt_1_rounded;
      case 'EDITED_ACCOUNT':
        return Icons.manage_accounts_outlined;
      case 'DELETED_ACCOUNT':
        return Icons.person_remove_alt_1_outlined;
      case 'CHANGED_ACCOUNT_STATUS':
        return Icons.toggle_on_outlined;
      case 'UPDATED_SYSTEM_SETTINGS':
        return Icons.settings_outlined;
      case 'CREATED_RECORD':
        return Icons.add_circle_outline_rounded;
      case 'UPDATED_RECORD':
        return Icons.edit_note_rounded;
      case 'DELETED_RECORD':
        return Icons.delete_outline_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Color _activityAccent(
    Map<String, dynamic> activity,
  ) {
    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
      case 'CREATED_RECORD':
        return AdminColors.adminSuccess;

      case 'DELETED_ACCOUNT':
      case 'DELETED_RECORD':
        return AdminColors.adminDanger;

      case 'CHANGED_ACCOUNT_STATUS':
        return AdminColors.adminWarning;

      default:
        return AdminColors.adminPrimary;
    }
  }

  Color _activitySoftColor(
    Map<String, dynamic> activity,
  ) {
    final type = (activity['action_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    switch (type) {
      case 'CREATED_ACCOUNT':
      case 'CREATED_RECORD':
        return AdminColors.adminSuccessSoft;

      case 'DELETED_ACCOUNT':
      case 'DELETED_RECORD':
        return AdminColors.adminDangerSoft;

      case 'CHANGED_ACCOUNT_STATUS':
        return AdminColors.adminWarningSoft;

      default:
        return AdminColors.adminPrimarySoft;
    }
  }

  String _relativeActivityTime(
    dynamic rawValue,
  ) {
    if (rawValue == null) {
      return '';
    }

    try {
      final createdAt = DateTime.parse(
        rawValue.toString(),
      ).toLocal();

      final difference = DateTime.now().difference(
        createdAt,
      );

      if (difference.isNegative) {
        return 'Just now';
      }

      if (difference.inSeconds < 45) {
        return 'Just now';
      }

      if (difference.inMinutes < 60) {
        final minutes = difference.inMinutes;
        return '$minutes minute${minutes == 1 ? '' : 's'} ago';
      }

      if (difference.inHours < 24) {
        final hours = difference.inHours;
        return '$hours hour${hours == 1 ? '' : 's'} ago';
      }

      if (difference.inDays < 7) {
        final days = difference.inDays;
        return '$days day${days == 1 ? '' : 's'} ago';
      }

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      return '${months[createdAt.month - 1]} '
          '${createdAt.day}, ${createdAt.year}';
    } catch (_) {
      return rawValue.toString();
    }
  }

  String _todayLabel() {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final now = DateTime.now();

    return '${months[now.month - 1]} '
        '${now.day}, ${now.year}';
  }

  void _openUserManagement({
    bool addUser = false,
  }) {
    setState(() {
      _openAddUserOnLoad = addUser;
      selectedIndex = 1;
    });
  }

  Widget _activityItem(
    Map<String, dynamic> activity, {
    bool compact = false,
  }) {
    final title = _activityTitle(activity);

    final description = (
      activity['description'] ??
      activity['target_name'] ??
      ''
    ).toString();

    final actor = (
      activity['actor_name'] ??
      activity['actor_username'] ??
      'System'
    ).toString();

    final time = _relativeActivityTime(
      activity['created_at'],
    );

    final accent = _activityAccent(activity);
    final softColor = _activitySoftColor(activity);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 14,
        vertical: compact ? 11 : 13,
      ),
      decoration: BoxDecoration(
        color: AdminColors.adminSurfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AdminColors.adminBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: compact ? 34 : 38,
            height: compact ? 34 : 38,
            decoration: BoxDecoration(
              color: softColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _activityIcon(activity),
              size: compact ? 17 : 18,
              color: accent,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: compact ? 12 : 12.5,
                    color: AdminColors.adminText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    description,
                    maxLines: compact ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      color: AdminColors.adminTextMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 3,
                  children: [
                    Text(
                      actor,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(
                        fontSize: 9.5,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AdminColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? background,
    Color? foreground,
  }) {
    final cardBackground =
        background ??
            AdminColors.adminPrimarySoft;

    final cardForeground =
        foreground ??
            AdminColors.adminPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        child: Container(
          constraints:
              const BoxConstraints(
            minHeight: 108,
          ),
          padding:
              const EdgeInsets.all(
            15,
          ),
          decoration: BoxDecoration(
            color: cardBackground,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color:
                  AdminColors.adminBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration:
                    BoxDecoration(
                  color: AdminColors
                      .adminSurface
                      .withValues(
                    alpha: 0.78,
                  ),
                  borderRadius:
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color:
                      cardForeground,
                ),
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .center,
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      title,
                      style:
                          const TextStyle(
                        color:
                            AdminColors
                                .adminText,
                        fontSize:
                            12.5,
                        fontWeight:
                            FontWeight
                                .w800,
                      ),
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            AdminColors
                                .adminTextMuted,
                        fontSize:
                            10.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 8,
              ),
              Icon(
                Icons
                    .arrow_forward_ios_rounded,
                color:
                    cardForeground,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildQuickActionsPanel() {
    final actions = [
      (
        Icons.person_add_alt_1_rounded,
        'Add New User',
        'Create a new system account',
        const Color(0xFFEAF1F7),
        AdminColors.adminPrimary,
        () {
          _openUserManagement(
            addUser: true,
          );
        },
      ),
      (
        Icons.people_outline_rounded,
        'Manage Users',
        'View, edit, or delete accounts',
        const Color(0xFFECFDF3),
        const Color(0xFF15803D),
        () {
          _openUserManagement();
        },
      ),
      (
        Icons.bar_chart_outlined,
        'View Reports',
        'Open the reports section',
        const Color(0xFFFFF7ED),
        const Color(0xFFD97706),
        () {
          setState(() {
            selectedIndex = 2;
          });
        },
      ),
      (
        Icons.refresh_rounded,
        'Refresh Dashboard',
        'Reload statistics and activity',
        const Color(0xFFF7F9FC),
        const Color(0xFF2563EB),
        () {
          _loadDashboardData();
        },
      ),
    ];

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color:
            AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(
              alpha: 0.018,
            ),
            blurRadius: 14,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.bolt_rounded,
                size: 19,
                color:
                    AdminColors
                        .adminPrimary,
              ),
              SizedBox(
                width: 8,
              ),
              Text(
                'Quick Actions',
                style:
                    TextStyle(
                  fontSize: 15,
                  fontWeight:
                      FontWeight
                          .w800,
                  color:
                      AdminColors
                          .adminText,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 5,
          ),

          const Text(
            'Go directly to the tools you use most.',
            style: TextStyle(
              fontSize: 10.5,
              color:
                  AdminColors
                      .adminTextMuted,
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final columns =
                  constraints
                              .maxWidth >=
                          900
                      ? 4
                      : constraints
                                  .maxWidth >=
                              520
                          ? 2
                          : 1;

              const spacing =
                  12.0;

              final width =
                  (constraints
                              .maxWidth -
                          ((columns -
                                  1) *
                              spacing)) /
                      columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children:
                    actions.map(
                  (action) {
                    return SizedBox(
                      width: width,
                      child:
                          _dashboardQuickAction(
                        icon:
                            action.$1,
                        title:
                            action.$2,
                        subtitle:
                            action.$3,
                        background:
                            action.$4,
                        foreground:
                            action.$5,
                        onTap:
                            action.$6,
                      ),
                    );
                  },
                ).toList(),
              );
            },
          ),
        ],
      ),
    );
  }


  Widget _buildAdminCalendarPanel() {
    final month =
        _adminCalendarMonth;

    final firstDay =
        DateTime(
      month.year,
      month.month,
      1,
    );

    final daysInMonth =
        DateTime(
      month.year,
      month.month + 1,
      0,
    ).day;

    final leadingBlankCount =
        firstDay.weekday % 7;

    final now =
        DateTime.now();

    const weekdayLabels = [
      'SUN',
      'MON',
      'TUE',
      'WED',
      'THU',
      'FRI',
      'SAT',
    ];

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration: BoxDecoration(
        color:
            AdminColors.adminSurface,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color:
              AdminColors.adminBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withValues(
              alpha: 0.018,
            ),
            blurRadius: 14,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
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
                  color: AdminColors
                      .adminPrimarySoft,
                  borderRadius:
                      BorderRadius
                          .circular(
                    10,
                  ),
                ),
                child: const Icon(
                  Icons
                      .calendar_month_outlined,
                  size: 19,
                  color:
                      AdminColors
                          .adminPrimary,
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'Calendar',
                      style:
                          TextStyle(
                        fontSize:
                            15,
                        fontWeight:
                            FontWeight
                                .w800,
                        color:
                            AdminColors
                                .adminText,
                      ),
                    ),
                    SizedBox(
                      height: 3,
                    ),
                    Text(
                      'Monthly system calendar',
                      style:
                          TextStyle(
                        fontSize:
                            10.5,
                        color:
                            AdminColors
                                .adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _adminMonthLabel(
                  month,
                ),
                style:
                    const TextStyle(
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                  color:
                      AdminColors
                          .adminText,
                ),
              ),
              const SizedBox(
                width: 8,
              ),
              _adminCalendarNavButton(
                icon: Icons
                    .chevron_left_rounded,
                onTap: () {
                  setState(() {
                    _adminCalendarMonth =
                        DateTime(
                      month.year,
                      month.month -
                          1,
                    );
                  });
                },
              ),
              const SizedBox(
                width: 6,
              ),
              _adminCalendarNavButton(
                icon: Icons
                    .chevron_right_rounded,
                onTap: () {
                  setState(() {
                    _adminCalendarMonth =
                        DateTime(
                      month.year,
                      month.month +
                          1,
                    );
                  });
                },
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            children:
                weekdayLabels.map(
              (label) {
                return Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style:
                          const TextStyle(
                        fontSize:
                            8.5,
                        fontWeight:
                            FontWeight
                                .w700,
                        color:
                            AdminColors
                                .adminTextMuted,
                        letterSpacing:
                            0.4,
                      ),
                    ),
                  ),
                );
              },
            ).toList(),
          ),

          const SizedBox(
            height: 8,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              const spacing =
                  4.0;

              final cellWidth =
                  (constraints
                              .maxWidth -
                          (spacing *
                              6)) /
                      7;

              final cells =
                  <Widget>[];

              for (
                int i = 0;
                i <
                    leadingBlankCount;
                i++
              ) {
                cells.add(
                  SizedBox(
                    width:
                        cellWidth,
                    height: 34,
                  ),
                );
              }

              for (
                int day = 1;
                day <=
                    daysInMonth;
                day++
              ) {
                final isToday =
                    day ==
                            now.day &&
                        month.month ==
                            now.month &&
                        month.year ==
                            now.year;

                cells.add(
                  SizedBox(
                    width:
                        cellWidth,
                    height: 34,
                    child: Center(
                      child:
                          AnimatedContainer(
                        duration:
                            const Duration(
                          milliseconds:
                              180,
                        ),
                        width: 30,
                        height: 30,
                        alignment:
                            Alignment
                                .center,
                        decoration:
                            BoxDecoration(
                          color:
                              isToday
                                  ? AdminColors
                                      .adminPrimary
                                  : Colors
                                      .transparent,
                          shape:
                              BoxShape
                                  .circle,
                        ),
                        child: Text(
                          '$day',
                          style:
                              TextStyle(
                            fontSize:
                                10,
                            fontWeight:
                                isToday
                                    ? FontWeight
                                        .w800
                                    : FontWeight
                                        .w500,
                            color:
                                isToday
                                    ? Colors
                                        .white
                                    : AdminColors
                                        .adminText,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Wrap(
                spacing: spacing,
                runSpacing: 4,
                children: cells,
              );
            },
          ),

          const SizedBox(
            height: 12,
          ),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets
                    .symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration:
                BoxDecoration(
              color: AdminColors
                  .adminSurfaceMuted,
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
              border: Border.all(
                color:
                    AdminColors
                        .adminBorder,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration:
                      const BoxDecoration(
                    color:
                        AdminColors
                            .adminPrimary,
                    shape:
                        BoxShape.circle,
                  ),
                ),
                const SizedBox(
                  width: 8,
                ),
                Expanded(
                  child: Text(
                    'Today • ${_adminHeroDateLabel()}',
                    style:
                        const TextStyle(
                      fontSize: 10,
                      fontWeight:
                          FontWeight
                              .w600,
                      color:
                          AdminColors
                              .adminTextMuted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final today =
                        DateTime.now();

                    setState(() {
                      _adminCalendarMonth =
                          DateTime(
                        today.year,
                        today.month,
                      );
                    });
                  },
                  child:
                      const Text(
                    'Today',
                    style:
                        TextStyle(
                      fontSize: 10,
                      color:
                          AdminColors
                              .adminPrimary,
                      fontWeight:
                          FontWeight
                              .w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _adminCalendarNavButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color:
          AdminColors.adminSurface,
      borderRadius:
          BorderRadius.circular(
        9,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          9,
        ),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              9,
            ),
            border: Border.all(
              color:
                  AdminColors
                      .adminBorder,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color:
                AdminColors
                    .adminTextMuted,
          ),
        ),
      ),
    );
  }


  String _adminMonthLabel(
    DateTime date,
  ) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }


  String _adminHeroDateLabel() {
    const weekdays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final now =
        DateTime.now();

    return '${weekdays[now.weekday - 1]}, '
        '${months[now.month - 1]} '
        '${now.day}, ${now.year}';
  }


  Widget _buildDesktopActivityAndActions() {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final stacked =
            constraints.maxWidth <
                960;

        final recent =
            _buildRecentActivities();

        final calendar =
            _buildAdminCalendarPanel();

        if (stacked) {
          return Column(
            children: [
              _buildQuickActionsPanel(),
              const SizedBox(
                height: 12,
              ),
              recent,
              const SizedBox(
                height: 12,
              ),
              calendar,
            ],
          );
        }

        return Column(
          children: [
            _buildQuickActionsPanel(),
            const SizedBox(
              height: 12,
            ),
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: recent,
                ),
                const SizedBox(
                  width: 12,
                ),
                Expanded(
                  flex: 4,
                  child: calendar,
                ),
              ],
            ),
          ],
        );
      },
    );
  }


  Widget _buildComingSoonPage({required Key key, required IconData icon,
    required String title, required String subtitle}) {
    return _buildModernReports(key: key);
  }
}


class _AdminSidebarConcaveCornerPainter
    extends CustomPainter {
  final bool isTop;

  const _AdminSidebarConcaveCornerPainter({
    required this.isTop,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final paint = Paint()
      ..color =
          AdminColors.adminBackground
      ..style =
          PaintingStyle.fill;

    final path =
        Path();

    if (isTop) {
      path
        ..moveTo(
          size.width,
          0,
        )
        ..lineTo(
          size.width,
          size.height,
        )
        ..lineTo(
          0,
          size.height,
        )
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          0,
        )
        ..close();
    } else {
      path
        ..moveTo(
          0,
          0,
        )
        ..lineTo(
          size.width,
          0,
        )
        ..lineTo(
          size.width,
          size.height,
        )
        ..quadraticBezierTo(
          size.width,
          0,
          0,
          0,
        )
        ..close();
    }

    canvas.drawPath(
      path,
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant _AdminSidebarConcaveCornerPainter
        oldDelegate,
  ) {
    return oldDelegate.isTop !=
        isTop;
  }
}


class _MenuItem {
  final IconData icon;
  final String title;

  const _MenuItem({
    required this.icon,
    required this.title,
  });
}

class _StatisticData {
  final String title;
  final String value;
  final IconData icon;

  const _StatisticData({
    required this.title,
    required this.value,
    required this.icon,
  });
}
