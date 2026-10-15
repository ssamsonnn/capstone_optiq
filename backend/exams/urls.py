from django.urls import path
from .question_bank_import import AcademicQuestionBankImportView
from .question_bank_bulk import AcademicQuestionBankBulkDeleteView

from .views import (
    # ADMISSION
    SchoolBrandingView,
    AdmissionIntakeListCreateView,
    AdmissionIntakeDetailView,

    AdmissionProgramMasterListCreateView,
    AdmissionProgramMasterDetailView,
    AdmissionProgramListCreateView,
    AdmissionProgramDetailView,
    AdmissionProgramQualificationCriterionListCreateView,
    AdmissionProgramQualificationCriterionDetailView,
    DepartmentProgramStanineListView,
    DepartmentProgramStanineDetailView,

    AdmissionExamListCreateView,
    AdmissionExamDetailView,

    UploadQuestionsView,
    QuestionListView,
    QuestionCreateView,
    QuestionDetailView,
    AdmissionAnswerKeyView,
    AdmissionAnswerKeyUploadView,

    AdmissionResultListCreateView,
    AdmissionResultDetailView,

    AdmissionExamScheduleListCreateView,
    AdmissionExamScheduleDetailView,
    ProcessAdmissionResultView,
    AdmissionStandardizedScorePreviewView,
    AdmissionStandardizedResultSaveView,

    AdmissionExamBookingListView,
    AdmissionExamBookScheduleView,
    MyAdmissionScheduleBookingView,

    GenerateAdmissionQuestionnaireView,
    GenerateAdmissionPaperView,
    GenerateAdmissionBatchPaperView,

    ApplicantAdmissionResultListView,

    AdmissionItemAnalysisView,
    AdmissionExamSectionListCreateView,
    AdmissionExamSectionDetailView,
    AssignQuestionsToSectionView,


    # =====================================================
    # INSTRUCTOR ACADEMIC
    # =====================================================
    AcademicTestListCreateView,
    AcademicTestDetailView,

    AcademicQuestionBankListCreateView,
    AcademicQuestionBankDetailView,
    AcademicQuestionBankAddToTestView,

    AcademicBloomBlueprintView,

    AcademicUploadQuestionsView,
    AcademicQuestionListView,
    AcademicQuestionCreateView,
    AcademicQuestionDetailView,

    AcademicTestScheduleListCreateView,
    AcademicTestScheduleDetailView,

    AcademicBatchAvailableStudentsView,
    AcademicBatchParticipantListAddView,
    AcademicBatchParticipantRemoveView,

    GenerateAcademicPaperView,

    AcademicResultListCreateView,
    AcademicResultDetailView,

    AcademicTestSectionListCreateView,
    AcademicTestSectionDetailView,
    AssignAcademicQuestionsToSectionView,
)

from .student_views import (
    StudentAcademicCalendarView,
    StudentAcademicTestDetailView,
)

from .scanner_views import (
    CameraCaptureCheckView,
    AdmissionScannerContextView,
    AdmissionOMRScanView,
    AdmissionStandardizedOMRScanView,
    AcademicOMRScanView,
    AcademicOMRSaveResultView,
    AcademicTestAnalyticsView,
)


urlpatterns = [
    path(
        'academic/subjects/<int:subject_id>/question-bank/bulk-delete/',
        AcademicQuestionBankBulkDeleteView.as_view(),
        name='academic-question-bank-bulk-delete',
    ),
    path(
        'academic/subjects/<int:subject_id>/question-bank/import/',
        AcademicQuestionBankImportView.as_view(),
        name='academic-question-bank-import',
    ),
    path('omr/capture-check/', CameraCaptureCheckView.as_view(),
         name='camera-capture-check'),
    # =========================================================
    # =========================================================
    # ADMISSION
    # =========================================================
    # =========================================================

    # =========================================================
    # SCHOOL / INSTITUTION BRANDING
    # =========================================================

    path(
        'school-branding/',
        SchoolBrandingView.as_view(),
        name='school-branding',
    ),

    # =========================================================
# ADMISSION INTAKES
# =========================================================

    path(
        'admission-intakes/',
        AdmissionIntakeListCreateView.as_view(),
        name='admission-intake-list-create',
    ),

    path(
        'admission-intakes/<int:pk>/',
        AdmissionIntakeDetailView.as_view(),
        name='admission-intake-detail',
    ),
    # =========================================================
    # ADMISSION PROGRAM MASTER
    # =========================================================

    path(
        'admission-program-master/',
        AdmissionProgramMasterListCreateView.as_view(),
        name='admission-program-master-list-create',
    ),

    path(
        'admission-program-master/<int:pk>/',
        AdmissionProgramMasterDetailView.as_view(),
        name='admission-program-master-detail',
    ),

    # =========================================================
    # ADMISSION PROGRAMS
    # =========================================================

    path(
        'admission-programs/',
        AdmissionProgramListCreateView.as_view(),
        name='admission-program-list-create',
    ),

    path(
        'admission-programs/<int:pk>/',
        AdmissionProgramDetailView.as_view(),
        name='admission-program-detail',
    ),

    path(
        'admission-program-criteria/',
        AdmissionProgramQualificationCriterionListCreateView.as_view(),
        name='admission-program-criterion-list-create',
    ),

    path(
        'admission-program-criteria/<int:pk>/',
        AdmissionProgramQualificationCriterionDetailView.as_view(),
        name='admission-program-criterion-detail',
    ),

    path(
        'department/program-stanines/',
        DepartmentProgramStanineListView.as_view(),
        name='department-program-stanine-list',
    ),

    path(
        'department/program-stanines/<int:program_id>/',
        DepartmentProgramStanineDetailView.as_view(),
        name='department-program-stanine-detail',
    ),

    path(
        'admission/',
        AdmissionExamListCreateView.as_view(),
        name='admission-exam-list',
    ),

    path(
        'admission/<int:pk>/',
        AdmissionExamDetailView.as_view(),
        name='admission-exam-detail',
    ),

    path(
        'admission/'
        '<int:exam_id>/'
        'upload-questions/',
        UploadQuestionsView.as_view(),
        name='upload-questions',
    ),

    path(
        'admission/<int:exam_id>/answer-key/',
        AdmissionAnswerKeyView.as_view(),
        name='admission-answer-key',
    ),

    path(
        'admission/<int:exam_id>/answer-key/upload/',
        AdmissionAnswerKeyUploadView.as_view(),
        name='admission-answer-key-upload',
    ),

    path(
        'admission/<int:exam_id>/sections/',
        AdmissionExamSectionListCreateView.as_view(),
        name='admission-section-list-create',
    ),

    path(
        'admission/sections/<int:pk>/',
        AdmissionExamSectionDetailView.as_view(),
        name='admission-section-detail',
    ),

    path(
        'admission/sections/<int:section_id>/assign-questions/',
        AssignQuestionsToSectionView.as_view(),
        name='assign-admission-questions-to-section',
    ),

    path(
        'admission/'
        '<int:exam_id>/'
        'questions/',
        QuestionListView.as_view(),
        name='question-list',
    ),

    path(
        'questions/create/',
        QuestionCreateView.as_view(),
        name='question-create',
    ),

    path(
        'questions/<int:pk>/',
        QuestionDetailView.as_view(),
        name='question-detail',
    ),

    path(
        'admission-results/',
        AdmissionResultListCreateView.as_view(),
        name='admission-result-list',
    ),

    path(
        'admission-results/<int:pk>/',
        AdmissionResultDetailView.as_view(),
        name='admission-result-detail',
    ),

    path(
        'admission/'
        '<int:exam_id>/'
        'schedules/',
        AdmissionExamScheduleListCreateView.as_view(),
        name='admission-exam-schedules',
    ),

    path(
        'admission/'
        'schedules/'
        '<int:pk>/',
        AdmissionExamScheduleDetailView.as_view(),
        name='admission-exam-schedule-detail',
    ),

    path(
        'admission/'
        'schedules/'
        '<int:schedule_id>/'
        'bookings/',
        AdmissionExamBookingListView.as_view(),
        name='admission-schedule-bookings',
    ),

    path(
        'admission/'
        'schedules/'
        '<int:schedule_id>/'
        'book/',
        AdmissionExamBookScheduleView.as_view(),
        name='admission-schedule-book',
    ),
    path(
        'admission/my-booking/',
        MyAdmissionScheduleBookingView.as_view(),
        name='my-admission-booking',
    ),

    path(
        'admission/'
        '<int:exam_id>/'
        'questionnaire/',
        GenerateAdmissionQuestionnaireView.as_view(),
        name='generate-admission-questionnaire',
    ),

    path(
        'admission/'
        '<int:exam_id>/'
        'paper/'
        '<int:applicant_id>/',
        GenerateAdmissionPaperView.as_view(),
        name='generate-admission-paper',
    ),

    path(
        'admission/'
        '<int:exam_id>/'
        'schedules/'
        '<int:schedule_id>/'
        'generate-paper/',
        GenerateAdmissionBatchPaperView.as_view(),
        name='generate-admission-batch-paper',
    ),

    path(
        'admission/<int:exam_id>/process-result/',
        ProcessAdmissionResultView.as_view(),
        name='process-admission-result',
    ),

    path(
        'admission/<int:exam_id>/standardized-score/preview/',
        AdmissionStandardizedScorePreviewView.as_view(),
        name='preview-standardized-admission-score',
    ),

    path(
        'admission/<int:exam_id>/standardized-score/save/',
        AdmissionStandardizedResultSaveView.as_view(),
        name='save-standardized-admission-result',
    ),

    path(
        'admission/<int:exam_id>/schedules/<int:schedule_id>/scanner-context/',
        AdmissionScannerContextView.as_view(),
        name='admission-scanner-context',
    ),

    path(
        'admission/<int:exam_id>/schedules/<int:schedule_id>/scan-omr/',
        AdmissionOMRScanView.as_view(),
        name='admission-scan-omr',
    ),

    path(
        'admission/<int:exam_id>/schedules/<int:schedule_id>/scan-standardized-omr/',
        AdmissionStandardizedOMRScanView.as_view(),
        name='admission-scan-standardized-omr',
    ),

    path(
        'admission/<int:exam_id>/item-analysis/',
        AdmissionItemAnalysisView.as_view(),
        name='admission-item-analysis',
    ),

    # =========================================================
    # =========================================================
    # INSTRUCTOR ACADEMIC TESTS
    # =========================================================
    # =========================================================

    path(
        'academic/'
        'subjects/'
        '<int:subject_id>/'
        'question-bank/',
        AcademicQuestionBankListCreateView.as_view(),
        name='academic-question-bank-list-create',
    ),

    path(
        'academic/'
        'question-bank/'
        '<int:item_id>/',
        AcademicQuestionBankDetailView.as_view(),
        name='academic-question-bank-detail',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'question-bank/'
        'add/',
        AcademicQuestionBankAddToTestView.as_view(),
        name='academic-question-bank-add-to-test',
    ),

    path(
        'academic/'
        'subjects/'
        '<int:subject_id>/'
        'tests/',
        AcademicTestListCreateView.as_view(),
        name='academic-test-list-create',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/',
        AcademicTestDetailView.as_view(),
        name='academic-test-detail',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'bloom-blueprint/',
        AcademicBloomBlueprintView.as_view(),
        name='academic-bloom-blueprint',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'upload-questions/',
        AcademicUploadQuestionsView.as_view(),
        name='academic-upload-questions',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'questions/',
        AcademicQuestionListView.as_view(),
        name='academic-question-list',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'questions/'
        'create/',
        AcademicQuestionCreateView.as_view(),
        name='academic-question-create',
    ),

    path(
        'academic/'
        'questions/'
        '<int:question_id>/',
        AcademicQuestionDetailView.as_view(),
        name='academic-question-detail',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'schedules/',
        AcademicTestScheduleListCreateView.as_view(),
        name='academic-test-schedules',
    ),

    path(
        'academic/'
        'schedules/'
        '<int:schedule_id>/',
        AcademicTestScheduleDetailView.as_view(),
        name='academic-schedule-detail',
    ),

    path(
        'academic/'
        'schedules/'
        '<int:schedule_id>/'
        'available-students/',
        AcademicBatchAvailableStudentsView.as_view(),
        name='academic-batch-available-students',
    ),

    path(
        'academic/'
        'schedules/'
        '<int:schedule_id>/'
        'participants/',
        AcademicBatchParticipantListAddView.as_view(),
        name='academic-batch-participants',
    ),

    path(
        'academic/'
        'schedules/'
        '<int:schedule_id>/'
        'participants/'
        '<int:student_id>/',
        AcademicBatchParticipantRemoveView.as_view(),
        name='academic-remove-batch-participant',
    ),

    path(
        'academic/'
        'tests/'
        '<int:test_id>/'
        'paper/',
        GenerateAcademicPaperView.as_view(),
        name='generate-academic-paper',
    ),

    path(
        'academic/omr/scan/',
        AcademicOMRScanView.as_view(),
        name='academic-omr-scan',
    ),

    path(
        'academic/omr/save-result/',
        AcademicOMRSaveResultView.as_view(),
        name='academic-omr-save-result',
    ),

    path(
        'academic/tests/<int:test_id>/analytics/',
        AcademicTestAnalyticsView.as_view(),
        name='academic-test-analytics',
    ),

    path(
        'academic-results/',
        AcademicResultListCreateView.as_view(),
        name='academic-result-list-create',
    ),

    path(
        'academic-results/<int:pk>/',
        AcademicResultDetailView.as_view(),
        name='academic-result-detail',
    ),
    path(
        'academic/tests/<int:test_id>/sections/',
        AcademicTestSectionListCreateView.as_view(),
        name='academic-section-list-create',
    ),

    path(
        'academic/sections/<int:pk>/',
        AcademicTestSectionDetailView.as_view(),
        name='academic-section-detail',
    ),

    path(
        'academic/sections/<int:section_id>/assign-questions/',
        AssignAcademicQuestionsToSectionView.as_view(),
        name='assign-academic-questions-to-section',
    ),

    # =========================================================
    # =========================================================
    # STUDENT ACADEMIC CALENDAR
    # =========================================================
    # =========================================================

    path(
        'student/'
        'calendar/',
        StudentAcademicCalendarView.as_view(),
        name='student-academic-calendar',
    ),

    path(
        'student/'
        'tests/'
        '<int:test_id>/',
        StudentAcademicTestDetailView.as_view(),
        name='student-academic-test-detail',
    ),

    # Applicant
    path(
        'applicant/admission-results/',
        ApplicantAdmissionResultListView.as_view(),
        name='applicant-admission-results',
    ),
]
