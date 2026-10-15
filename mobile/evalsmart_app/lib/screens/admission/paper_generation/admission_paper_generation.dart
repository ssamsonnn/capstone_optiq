part of '../admission_exams.dart';

extension _AdmissionPaperGenerationActions on _AdmissionExamsScreenState {
  Future<void> _showQuestionnairePrintDialog(dynamic exam) async {
    final copiesController = TextEditingController(text: '1');
    bool isGenerating = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<List<int>?> generatePdf() async {
              final copies = int.tryParse(copiesController.text.trim());

              if (copies == null || copies < 1 || copies > 500) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enter a number of copies from 1 to 500.',
                    ),
                  ),
                );
                return null;
              }

              setDialogState(() {
                isGenerating = true;
              });

              try {
                return await AuthService.generateAdmissionQuestionnaire(
                  widget.token,
                  examId: exam['id'],
                  copies: copies,
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Failed to generate questionnaire: $e',
                      ),
                    ),
                  );
                }
                return null;
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    isGenerating = false;
                  });
                }
              }
            }

            return AlertDialog(
              title: const Text('Print Questionnaires'),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width < 700
                    ? double.maxFinite
                    : 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam['title']?.toString() ?? 'Admission Exam',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'School name, logo, campus, academic year, and colors are loaded automatically from School Branding.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: copiesController,
                        enabled: !isGenerating,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Number of Questionnaire Copies',
                          hintText: 'Example: 50',
                          helperText:
                              'You can print more copies than the number of booked applicants.',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryStart.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 18,
                              color: AppColors.primaryStart,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Questionnaire only: questions and A/B/C/D choices. No name field, answer key, QR, Applicant ID grid, or answer bubbles.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textGray,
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
              actions: [
                TextButton(
                  onPressed: isGenerating
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                OutlinedButton.icon(
                  onPressed: isGenerating
                      ? null
                      : () async {
                          final pdfBytes = await generatePdf();
                          if (pdfBytes == null || !mounted) return;

                          downloadPdf(
                            pdfBytes,
                            'admission_exam_${exam['id']}_questionnaire.pdf',
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Questionnaire PDF generated successfully.',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Download PDF'),
                ),
                ElevatedButton.icon(
                  onPressed: isGenerating
                      ? null
                      : () async {
                          final pdfBytes = await generatePdf();
                          if (pdfBytes == null || !mounted) return;

                          await Printing.layoutPdf(
                            name: '${exam['title']} - Questionnaire',
                            onLayout: (format) async {
                              return Uint8List.fromList(pdfBytes);
                            },
                          );
                        },
                  icon: isGenerating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.print_outlined, size: 18),
                  label: Text(
                    isGenerating ? 'Preparing...' : 'Print Directly',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryStart,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    copiesController.dispose();
  }
}
