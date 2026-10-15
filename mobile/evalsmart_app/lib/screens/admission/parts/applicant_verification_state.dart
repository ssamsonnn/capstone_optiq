part of '../applicant_verification.dart';

class _ApplicantVerificationScreenState
    extends State<ApplicantVerificationScreen> {
  List<dynamic> _applications = [];

  bool _isLoading = true;

  String? _errorMessage;

  int? _processingApplicationId;

  int? _processingSubmissionId;

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  // =========================================================
  // LOAD APPLICANTS
  // =========================================================

  Future<void> _loadApplications() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final applications =
          await AuthService.getApplicantVerificationList(
        widget.token,
      );

      if (!mounted) return;

      setState(() {
        _applications = applications;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Failed to load applicant verification records.';
      });
    }
  }

  // =========================================================
  // REVIEW APPLICANT
  // =========================================================

  Future<void> _showReviewDialog(
    Map<String, dynamic> application,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isMobile = MediaQuery.of(context).size.width < 700;
            void updateDialog(VoidCallback update) {
              if (context.mounted) setDialogState(update);
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.all(isMobile ? 10 : 30),
              child: Container(
                width: isMobile ? double.infinity : 850,
                constraints: BoxConstraints(
                  maxHeight: isMobile
                      ? MediaQuery.of(context).size.height * 0.88
                      : 700,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.adminBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow.withValues(alpha: 0.06),
                      blurRadius: 26,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // HEADER
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 16 : 24,
                        vertical: isMobile ? 14 : 20,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.adminBorder,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.adminPrimarySoft,
                              borderRadius:
                                  BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.person_search_outlined,
                              color: AppColors.adminPrimary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Applicant Verification',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight:
                                        FontWeight.w700,
                                    color:
                                        AppColors.adminText,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  application['username']
                                          ?.toString() ??
                                      'Applicant',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color:
                                        AppColors.adminTextMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.pop(
                                dialogContext,
                              );
                            },
                            icon: const Icon(
                              Icons.close,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // CONTENT
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(isMobile ? 16 : 24),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            _buildApplicantInformation(
                              application,
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Submitted Requirements',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight:
                                    FontWeight.w700,
                                color:
                                    AppColors.adminText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Review each document and mark it as valid or invalid.',
                              style: TextStyle(
                                fontSize: 11,
                                color:
                                    AppColors.adminTextMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildRequirementsList(
                              application,
                              updateDialog,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // FOOTER
                    Container(
                      padding: EdgeInsets.all(isMobile ? 14 : 20),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: AppColors.adminBorder,
                          ),
                        ),
                      ),
                      child: isMobile
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                          OutlinedButton(
                            onPressed:
                                _processingApplicationId !=
                                        null
                                    ? null
                                    : () {
                                        _showIncompleteDialog(
                                          application,
                                          updateDialog,
                                        );
                                      },
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  AppColors.adminDanger,
                              side: const BorderSide(
                                color: AppColors.adminDanger,
                              ),
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Mark Incomplete',
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed:
                                _processingApplicationId !=
                                        null
                                    ? null
                                    : () {
                                        _verifyApplication(
                                          application,
                                          dialogContext,
                                          updateDialog,
                                        );
                                      },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  AppColors.adminPrimary,
                              foregroundColor:
                                  Colors.white,
                              elevation: 0,
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.verified_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Verify Applicant',
                            ),
                          ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: _processingApplicationId != null
                                      ? null
                                      : () {
                                          _showIncompleteDialog(
                                            application,
                                            updateDialog,
                                          );
                                        },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.adminDanger,
                                    side: const BorderSide(
                                      color: AppColors.adminDanger,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 13,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text('Mark Incomplete'),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  onPressed: _processingApplicationId != null
                                      ? null
                                      : () {
                                          _verifyApplication(
                                            application,
                                            dialogContext,
                                            updateDialog,
                                          );
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.adminPrimary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 13,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.verified_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Verify Applicant'),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    await _loadApplications();
  }

  // =========================================================
  // APPLICANT INFORMATION
  // =========================================================

  Widget _buildApplicantInformation(
    Map<String, dynamic> application,
  ) {
    final status =
        application['verification_status']?.toString() ?? 'NOT_SUBMITTED';
    final isMobile = MediaQuery.of(context).size.width < 700;

    final statusItem = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Status',
          style: TextStyle(fontSize: 10, color: AppColors.adminTextMuted),
        ),
        const SizedBox(height: 5),
        _statusBadge(status),
      ],
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: AppColors.adminSurfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.adminBorder),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _informationItem(
                  'Username',
                  application['username']?.toString() ?? '-',
                ),
                const SizedBox(height: 14),
                _informationItem(
                  'Email',
                  application['email']?.toString() ?? '-',
                ),
                const SizedBox(height: 14),
                statusItem,
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: _informationItem(
                    'Username',
                    application['username']?.toString() ?? '-',
                  ),
                ),
                Expanded(
                  child: _informationItem(
                    'Email',
                    application['email']?.toString() ?? '-',
                  ),
                ),
                Expanded(child: statusItem),
              ],
            ),
    );
  }

  Widget _informationItem(
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.adminTextMuted,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.adminText,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // REQUIREMENTS LIST
  // =========================================================

  Widget _buildRequirementsList(
    Map<String, dynamic> application,
    StateSetter setDialogState,
  ) {
    final requirements =
        (application['requirements']
                as List<dynamic>?) ??
            [];

    if (requirements.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppColors.adminBorder,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.folder_off_outlined,
              size: 32,
              color: AppColors.adminTextMuted,
            ),
            SizedBox(height: 10),
            Text(
              'No requirements have been uploaded.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.adminTextMuted,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: requirements.map<Widget>((item) {
        // cast() keeps a view of the list entry so saved reviews remain visible.
        final requirement = (item as Map).cast<String, dynamic>();

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _requirementCard(
            requirement,
            setDialogState,
          ),
        );
      }).toList(),
    );
  }

  Widget _requirementCard(
    Map<String, dynamic> requirement,
    StateSetter setDialogState,
  ) {
    final submissionId = requirement['id'];
    final name =
        requirement['requirement_name']?.toString() ?? 'Requirement';
    final reviewStatus = requirement['review_status']?.toString() ?? 'PENDING';
    final remarks = requirement['remarks']?.toString() ?? '';
    final fileUrl = requirement['file']?.toString() ?? '';
    final isProcessing = _processingSubmissionId == submissionId;
    final isMobile = MediaQuery.of(context).size.width < 700;

    final reviewActions = isProcessing
        ? const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.adminPrimary,
            ),
          )
        : Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () {
                  _showRequirementReviewDialog(
                    requirement,
                    'INVALID',
                    setDialogState,
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.adminDanger,
                  side: const BorderSide(color: AppColors.adminDanger),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                child: const Text('Invalid'),
              ),
              ElevatedButton(
                onPressed: () {
                  _showRequirementReviewDialog(
                    requirement,
                    'VALID',
                    setDialogState,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                child: const Text('Valid'),
              ),
            ],
          );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.adminText,
          ),
        ),
        const SizedBox(height: 6),
        _statusBadge(reviewStatus),
        if (remarks.isNotEmpty) ...[
          const SizedBox(height: 7),
          Text(
            'Remarks: $remarks',
            style: const TextStyle(fontSize: 11, color: AppColors.adminTextMuted),
          ),
        ],
        if (fileUrl.isNotEmpty) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _openRequirementDocument(fileUrl),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('View Document'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.adminPrimary,
              side: const BorderSide(color: AppColors.adminBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
        ],
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        border: Border.all(color: AppColors.adminBorder),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.adminPrimarySoft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: AppColors.adminPrimary,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerRight, child: reviewActions),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.adminPrimarySoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    color: AppColors.adminPrimary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(child: details),
                const SizedBox(width: 12),
                reviewActions,
              ],
            ),
    );
  }

  Future<void> _openRequirementDocument(String fileUrl) async {
    try {
      final uri = await AuthService.getRequirementDownloadUrl(widget.token, fileUrl);
      if (!mounted) return;
      // A button click after fetching the link lets browsers open the viewer.
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Document ready'),
          content: const Text('Open the document within 60 seconds. After that, request a new link.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                  if (!opened) throw Exception('Unable to open document.');
                } catch (_) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Unable to open the document. Please try again.'),
                  ));
                }
              },
              child: const Text('Open document'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Unable to access this document. Please retry or sign in again if your session expired.'),
      ));
    }
  }

  // =========================================================
  // REQUIREMENT REVIEW DIALOG
  // =========================================================

  Future<void> _showRequirementReviewDialog(
    Map<String, dynamic> requirement,
    String reviewStatus,
    StateSetter parentSetState,
  ) async {
    final remarksController =
        TextEditingController(
      text: requirement['remarks']?.toString() ??
          '',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.adminSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            reviewStatus == 'VALID'
                ? 'Mark Requirement as Valid'
                : 'Mark Requirement as Invalid',
          ),
          content: SizedBox(
            width: MediaQuery.of(dialogContext).size.width < 700
                ? double.maxFinite
                : 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  requirement['requirement_name']
                          ?.toString() ??
                      'Requirement',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: remarksController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: reviewStatus == 'INVALID'
                        ? 'Remarks / Reason'
                        : 'Remarks (Optional)',
                    hintText:
                        reviewStatus == 'INVALID'
                            ? 'Explain why the document is invalid.'
                            : 'Optional remarks',
                    border:
                        const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reviewStatus == 'INVALID' &&
                    remarksController.text
                        .trim()
                        .isEmpty) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please provide a reason for marking this document as invalid.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    reviewStatus == 'VALID'
                        ? AppColors.adminPrimary
                        : AppColors.adminDanger,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                reviewStatus == 'VALID'
                    ? 'Mark Valid'
                    : 'Mark Invalid',
              ),
            ),
          ],
        );
      },
    );

    if (result != true) {
      remarksController.dispose();
      return;
    }

    final submissionId = requirement['id'];

    setState(() {
      _processingSubmissionId =
          submissionId;
    });

    parentSetState(() {});

    try {
      final updated =
          await AuthService.reviewApplicantRequirement(
        widget.token,
        submissionId: submissionId,
        reviewStatus: reviewStatus,
        remarks: remarksController.text.trim(),
      );

      requirement['review_status'] =
          updated['review_status'] ??
              reviewStatus;

      requirement['remarks'] =
          updated['remarks'] ??
              remarksController.text.trim();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            reviewStatus == 'VALID'
                ? 'Requirement marked as valid.'
                : 'Requirement marked as invalid.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to review requirement: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingSubmissionId = null;
        });

        parentSetState(() {});
      }

      remarksController.dispose();
    }
  }

  // =========================================================
  // VERIFY APPLICANT
  // =========================================================

  Future<void> _verifyApplication(
    Map<String, dynamic> application,
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) async {
    final applicationId = application['id'];

    final requirements =
        (application['requirements']
                as List<dynamic>?) ??
            [];

    final hasInvalid = requirements.any(
      (requirement) =>
          requirement['review_status'] ==
          'INVALID',
    );

    final hasPending = requirements.any(
      (requirement) =>
          requirement['review_status'] ==
              'PENDING' ||
          requirement['review_status'] == null,
    );

    if (requirements.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This applicant has no submitted requirements.',
          ),
        ),
      );
      return;
    }

    if (hasInvalid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The applicant has an invalid requirement.',
          ),
        ),
      );
      return;
    }

    if (hasPending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Review all requirements before verifying the applicant.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) {
        return AlertDialog(
          backgroundColor: AppColors.adminSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Verify Applicant',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: Text(
            'Are you sure you want to verify '
            '${application['username'] ?? 'this applicant'}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  confirmContext,
                  false,
                );
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  confirmContext,
                  true,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Verify',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _processingApplicationId =
          applicationId;
    });

    setDialogState(() {});

    try {
      final updated =
          await AuthService.verifyApplicantApplication(
        widget.token,
        applicationId: applicationId,
      );

      application['verification_status'] =
          updated['verification_status'] ??
              'VERIFIED';

      if (!mounted) return;

      Navigator.pop(dialogContext);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Applicant verified successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to verify applicant: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingApplicationId = null;
        });
        setDialogState(() {});
      }
    }
  }

  // =========================================================
  // MARK INCOMPLETE
  // =========================================================

  Future<void> _showIncompleteDialog(
    Map<String, dynamic> application,
    StateSetter parentSetState,
  ) async {
    final remarksController =
        TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.adminSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Mark Application as Incomplete',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.adminText,
            ),
          ),
          content: SizedBox(
            width: MediaQuery.of(dialogContext).size.width < 700
                ? double.maxFinite
                : 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tell the applicant what needs to be corrected or resubmitted.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.adminTextMuted,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: remarksController,
                  maxLines: 4,
                  decoration:
                      const InputDecoration(
                    labelText: 'Remarks',
                    hintText:
                        'Example: Please upload a clearer copy of your birth certificate.',
                    border:
                        OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (remarksController.text
                    .trim()
                    .isEmpty) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please enter remarks for the applicant.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    AppColors.adminDanger,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Mark Incomplete',
              ),
            ),
          ],
        );
      },
    );

    if (result != true) {
      remarksController.dispose();
      return;
    }

    final applicationId =
        application['id'];

    setState(() {
      _processingApplicationId =
          applicationId;
    });

    parentSetState(() {});

    try {
      final updated =
          await AuthService.markApplicantIncomplete(
        widget.token,
        applicationId: applicationId,
        remarks:
            remarksController.text.trim(),
      );

      application['verification_status'] =
          updated['verification_status'] ??
              'INCOMPLETE';

      application['remarks'] =
          updated['remarks'] ??
              remarksController.text.trim();

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Application marked as incomplete.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to update application: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingApplicationId = null;
        });
        parentSetState(() {});
      }

      remarksController.dispose();
    }
  }

  // =========================================================
  // STATUS BADGE
  // =========================================================

  Widget _statusBadge(String status) {
    Color backgroundColor;
    Color textColor;

    switch (status) {
      case 'VERIFIED':
      case 'VALID':
        backgroundColor = AppColors.adminSuccessSoft;
        textColor = AppColors.adminSuccess;
        break;

      case 'INCOMPLETE':
      case 'INVALID':
        backgroundColor = AppColors.adminDangerSoft;
        textColor = AppColors.adminDanger;
        break;

      case 'FOR_VERIFICATION':
      case 'PENDING':
        backgroundColor = AppColors.adminWarningSoft;
        textColor = AppColors.adminWarning;
        break;

      default:
        backgroundColor = AppColors.adminSurfaceMuted;
        textColor = AppColors.adminTextMuted;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  // =========================================================
  // MAIN PAGE
  // =========================================================

  Widget _buildPageHeader(bool isMobile) {
    return OsasPageHeading(title: 'Applicant Verification',
      subtitle: 'Review requirements before applicants proceed to exam scheduling.', actions: [
        OutlinedButton.icon(onPressed: _isLoading ? null : _loadApplications,
          icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh'))]);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Container(
      color: AppColors.adminBackground,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 18 : 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPageHeader(isMobile),
            const SizedBox(height: 24),
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.adminPrimary,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 40,
              color: AppColors.adminDanger,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: AppColors.adminTextMuted,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loadApplications,
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_applications.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
          borderRadius:
              BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.adminBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.025),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_search_outlined,
              size: 40,
              color: AppColors.adminTextMuted,
            ),
            SizedBox(height: 12),
            Text(
              'No applicant applications found.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.adminTextMuted,
              ),
            ),
          ],
        ),
      );
    }

    final isMobile = MediaQuery.of(context).size.width < 700;

    if (isMobile) {
      return ListView.separated(
        itemCount: _applications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final application =
              Map<String, dynamic>.from(_applications[index]);
          return _buildApplicantCard(application);
        },
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.surfaceHighlight, AppColors.surfaceTint]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.adminBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildTableHeader(),
          Expanded(
            child: ListView.separated(
              itemCount: _applications.length,
              separatorBuilder: (_, __) =>
                  const Divider(
                height: 1,
                color: AppColors.adminBorder,
              ),
              itemBuilder: (context, index) {
                final application =
                    Map<String, dynamic>.from(
                  _applications[index],
                );

                return _buildApplicantRow(
                  application,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantCard(Map<String, dynamic> application) {
    final requirements =
        (application['requirements'] as List<dynamic>?) ?? [];
    final status =
        application['verification_status']?.toString() ?? 'NOT_SUBMITTED';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: OsasDesign.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserProfileAvatar(
  token: widget.token,
  userId: application['applicant'],
  refreshKey: application,
  size: 36,
  
  fallback: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.adminPrimarySoft,
                child: const Icon(
                  Icons.person_outline,
                  size: 18,
                  color: AppColors.adminPrimary,
                ),
              ),
),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      application['username']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.adminText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      application['email']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.adminTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${requirements.length} requirement(s) uploaded',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.adminTextMuted,
                  ),
                ),
              ),
              _statusBadge(status),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _showReviewDialog(application),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(status == 'VERIFIED' ? 'View' : 'Review'),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TABLE
  // =========================================================

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 13,
      ),
      decoration: const BoxDecoration(
        color: AppColors.adminSurfaceMuted,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: const Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              'Applicant',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'Email',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Requirements',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Status',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Text(
              'Action',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantRow(
    Map<String, dynamic> application,
  ) {
    final requirements =
        (application['requirements']
                as List<dynamic>?) ??
            [];

    final status =
        application['verification_status']
                ?.toString() ??
            'NOT_SUBMITTED';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 12,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                UserProfileAvatar(
  token: widget.token,
  userId: application['applicant'],
  refreshKey: application,
  size: 34,
  
  fallback: CircleAvatar(
                  radius: 17,
                  backgroundColor:
                      AppColors.adminPrimarySoft,
                  child: const Icon(
                    Icons.person_outline,
                    size: 17,
                    color:
                        AppColors.adminPrimary,
                  ),
                ),
),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    application['username']
                            ?.toString() ??
                        '-',
                    overflow:
                        TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w600,
                      color:
                          AppColors.adminText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              application['email']
                      ?.toString() ??
                  '-',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${requirements.length} uploaded',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.adminTextMuted,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment:
                  Alignment.centerLeft,
              child: _statusBadge(status),
            ),
          ),
          SizedBox(
            width: 100,
            child: ElevatedButton(
              onPressed: () {
                _showReviewDialog(
                  application,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  vertical: 9,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                status == 'VERIFIED'
                    ? 'View'
                    : 'Review',
                style: const TextStyle(
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
