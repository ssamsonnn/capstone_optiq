part of '../applicant_dashboard.dart';

class _ApplicantDashboardState extends State<ApplicantDashboard> {
  String _selectedMenu = 'Dashboard';
  bool _dashboardBookingLoading = true;
  bool _dashboardExamsLoading = true;
  bool _dashboardBookingError = false;
  bool _dashboardExamsError = false;
  bool _dashboardResultsError = false;
  bool _dashboardRequirementsError = false;

  List<dynamic> _admissionExams = [];

  Map<int, List<dynamic>> _schedulesByExam = {};

  int? _expandedExamId;

  bool _isLoadingSchedules = false;

  Map<String, dynamic>? _myBooking;

  List<dynamic> _myResults = [];

  bool _isLoadingResults = true;

  List<dynamic> _admissionIntakes = [];

  int? _selectedIntakeId;

  List<dynamic> _admissionRequirements = [];

  Map<String, dynamic>? _applicantApplication;

  bool _isLoadingRequirements = true;

  bool _isSubmittingRequirements = false;

  bool _isApplyingToIntake = false;

  int? _uploadingRequirementId;

  final List<Map<String, dynamic>> _pendingRequirementFiles = [];

  bool _isUploadingRequirementFiles = false;

  @override
  void initState() {
    super.initState();

    _loadAdmissionExams();
    _loadMyBooking();
    _loadMyResults();
    _loadApplicantAdmissionIntakes();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    if (isMobile) {
      return _buildMobileScaffold();
    }

    return Scaffold(
      backgroundColor: AdminColors.adminBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSidebar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _functionCard(
    IconData icon,
    String title,
    String subtitle,
    String destination,
  ) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedMenu = destination;
        });

        if (destination == 'Admission Requirements') {
          _loadApplicantAdmissionIntakes();
        }

        if (destination == 'Exam Schedule') {
          _loadAdmissionExams();
          _loadMyBooking();
        }

        if (destination == 'My Result' || destination == 'Qualification') {
          _loadMyResults();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AdminColors.adminSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AdminColors.adminBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: AdminColors.adminPrimary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.adminText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminColors.adminTextMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AdminColors.adminTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
