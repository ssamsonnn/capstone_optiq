from .password_reset import RequestPasswordResetView, ConfirmPasswordResetView, PasswordResetCompleteView
from .profile_photos import ProfilePhotoView, UserProfilePhotoView

from .document_views import RequirementDocumentLinkView, RequirementDocumentDownloadView

from django.urls import path

from rest_framework_simplejwt.views import (
    TokenRefreshView,
)

from .views import (
    RegisterView,
    CustomTokenObtainPairView,
    ProfileView,

    ApplicantAdmissionIntakeListView,
    ApplicantApplyAdmissionIntakeView,

    AdminUserListCreateView,
    AdminUserDetailView,
    AdminConvertApplicantToStudentView,
    AdminSendStudentAccountView,
    AdminActivityLogListView,

    ChangePasswordView,

    InstructorListView,
    StudentListView,

    SubjectListCreateView,
    SubjectDetailView,

    StudentEnrollSubjectView,
    MySubjectsView,
    StudentUnenrollSubjectView,

    DepartmentListView,

    ApplicantListView,

    AdmissionRequirementListView,
    MyApplicantApplicationView,
    ApplicantRequirementUploadView,
    ApplicantSubmitRequirementsView,

    AdmissionRequirementManageListView,
    AdmissionRequirementManageDetailView,

    ApplicantVerificationListView,
    ApplicantRequirementReviewView,
    ApplicantApplicationVerifyView,
    ApplicantApplicationIncompleteView,
)


urlpatterns = [
    path('profile/photo/', ProfilePhotoView.as_view(), name='profile-photo'),
    path('users/<int:pk>/photo/', UserProfilePhotoView.as_view(), name='user-profile-photo'),
    path('password-reset/', RequestPasswordResetView.as_view(), name='password-reset-request'),
    path('password-reset/done/', PasswordResetCompleteView.as_view(), name='password-reset-complete'),
    path('password-reset/<uidb64>/<token>/', ConfirmPasswordResetView.as_view(), name='password-reset-confirm'),
    path('requirements/<int:pk>/document-link/', RequirementDocumentLinkView.as_view(),
         name='requirement-document-link'),
    path('requirements/<int:pk>/download/<str:ticket>/', RequirementDocumentDownloadView.as_view(),
         name='requirement-document-download'),
    # ==========================================
    # AUTH
    # ==========================================

    path(
        'register/',
        RegisterView.as_view(),
        name='register',
    ),

    path(
        'login/',
        CustomTokenObtainPairView.as_view(),
        name='login',
    ),

    path(
        'login/refresh/',
        TokenRefreshView.as_view(),
        name='login-refresh',
    ),

    # ==========================================
    # PROFILE
    # ==========================================

    path(
        'profile/',
        ProfileView.as_view(),
        name='profile',
    ),

    path(
        'change-password/',
        ChangePasswordView.as_view(),
        name='change-password',
    ),

    # ==========================================
    # USERS
    # ==========================================

    path(
        'users/',
        AdminUserListCreateView.as_view(),
        name='users',
    ),

    path(
        'users/<int:pk>/',
        AdminUserDetailView.as_view(),
        name='user-detail',
    ),

    path(
        'users/<int:pk>/convert-to-student/',
        AdminConvertApplicantToStudentView.as_view(),
        name='convert-applicant-to-student',
    ),

    path(
        'users/<int:pk>/send-student-account/',
        AdminSendStudentAccountView.as_view(),
        name='send-student-account',
    ),

    # ==========================================
    # ADMIN ACTIVITY LOGS
    # ==========================================

    path(
        'activity-logs/',
        AdminActivityLogListView.as_view(),
        name='admin-activity-logs',
    ),

    # ==========================================
    # DEPARTMENTS
    # ==========================================

    path(
        'departments/',
        DepartmentListView.as_view(),
        name='departments',
    ),

    # ==========================================
    # INSTRUCTORS
    # ==========================================

    path(
        'instructors/',
        InstructorListView.as_view(),
        name='instructors',
    ),

    # ==========================================
    # STUDENTS
    # ==========================================

    path(
        'students/',
        StudentListView.as_view(),
        name='students',
    ),

    path(
        'applicants/',
        ApplicantListView.as_view(),
        name='applicant-list',
    ),

    # ==========================================
    # SUBJECTS
    # ==========================================

    path(
        'subjects/',
        SubjectListCreateView.as_view(),
        name='subjects',
    ),

    path(
        'subjects/<int:pk>/',
        SubjectDetailView.as_view(),
        name='subject-detail',
    ),

    # ==========================================
    # STUDENT ENROLLMENT
    # ==========================================

    path(
        'enroll-subject/',
        StudentEnrollSubjectView.as_view(),
        name='enroll-subject',
    ),

    path(
        'my-subjects/',
        MySubjectsView.as_view(),
        name='my-subjects',
    ),

    path(
        'my-subjects/'
        '<int:subject_id>/'
        'unenroll/',
        StudentUnenrollSubjectView.as_view(),
        name='unenroll-subject',
    ),

    # ==========================================
    # APPLICANT ADMISSION REQUIREMENTS
    # ==========================================

    path(
        'admission-requirements/',
        AdmissionRequirementListView.as_view(),
        name='admission-requirements',
    ),

    path(
        'applicant/application/',
        MyApplicantApplicationView.as_view(),
        name='applicant-application',
    ),

    path(
        'applicant/requirements/upload/',
        ApplicantRequirementUploadView.as_view(),
        name='applicant-requirement-upload',
    ),

    path(
        'applicant/requirements/submit/',
        ApplicantSubmitRequirementsView.as_view(),
        name='applicant-requirements-submit',
    ),

    # ==========================================
    # OSAS / ADMIN REQUIREMENT MANAGEMENT
    # ==========================================

    path(
        'admission-intakes/',
        ApplicantAdmissionIntakeListView.as_view(),
        name='applicant-admission-intakes',
    ),

    path(
        'admission-intakes/<int:intake_id>/apply/',
        ApplicantApplyAdmissionIntakeView.as_view(),
        name='applicant-apply-admission-intake',
    ),

    path(
        'admission-requirements/manage/',
        AdmissionRequirementManageListView.as_view(),
        name='admission-requirements-manage',
    ),

    path(
        'admission-requirements/manage/<int:pk>/',
        AdmissionRequirementManageDetailView.as_view(),
        name='admission-requirement-manage-detail',
    ),

    # ==========================================
    # OSAS / ADMIN APPLICANT VERIFICATION
    # ==========================================

    path(
        'applicant-verification/',
        ApplicantVerificationListView.as_view(),
        name='applicant-verification-list',
    ),

    path(
        'applicant-verification/requirements/'
        '<int:submission_id>/',
        ApplicantRequirementReviewView.as_view(),
        name='applicant-requirement-review',
    ),

    path(
        'applicant-verification/'
        '<int:application_id>/verify/',
        ApplicantApplicationVerifyView.as_view(),
        name='applicant-application-verify',
    ),

    path(
        'applicant-verification/'
        '<int:application_id>/incomplete/',
        ApplicantApplicationIncompleteView.as_view(),
        name='applicant-application-incomplete',
    ),
]
