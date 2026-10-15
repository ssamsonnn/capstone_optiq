from django.urls import path

from .views import (
    SubjectListCreateView,
    SubjectDetailView,

    InstructorMySubjectsView,
    GenerateInvitationCodeView,
    InstructorAvailableStudentsView,
    InstructorInviteStudentsView,
    InstructorEnrolledStudentsView,

    StudentEnrollSubjectView,
    MySubjectsView,
    StudentUnenrollSubjectView,

    StudentNotificationListView,
    StudentAcceptInvitationView,
    StudentRejectInvitationView,
)


urlpatterns = [
    # =====================================================
    # GENERAL SUBJECTS
    # =====================================================

    path(
        '',
        SubjectListCreateView.as_view(),
        name='subject-list-create',
    ),

    path(
        '<int:pk>/',
        SubjectDetailView.as_view(),
        name='subject-detail',
    ),

    # =====================================================
    # INSTRUCTOR
    # =====================================================

    path(
        'instructor/my-subjects/',
        InstructorMySubjectsView.as_view(),
        name='instructor-my-subjects',
    ),

    path(
        'instructor/'
        '<int:subject_id>/'
        'generate-code/',
        GenerateInvitationCodeView.as_view(),
        name='generate-invitation-code',
    ),

    path(
        'instructor/'
        '<int:subject_id>/'
        'available-students/',
        InstructorAvailableStudentsView.as_view(),
        name='instructor-available-students',
    ),

    path(
        'instructor/'
        '<int:subject_id>/'
        'invite-students/',
        InstructorInviteStudentsView.as_view(),
        name='instructor-invite-students',
    ),

    path(
        'instructor/'
        '<int:subject_id>/'
        'enrolled-students/',
        InstructorEnrolledStudentsView.as_view(),
        name='instructor-enrolled-students',
    ),

    # =====================================================
    # STUDENT ENROLLMENT
    # =====================================================

    path(
        'enroll/',
        StudentEnrollSubjectView.as_view(),
        name='student-enroll-subject',
    ),

    path(
        'my-subjects/',
        MySubjectsView.as_view(),
        name='my-subjects',
    ),

    path(
        '<int:subject_id>/'
        'unenroll/',
        StudentUnenrollSubjectView.as_view(),
        name='student-unenroll-subject',
    ),

    # =====================================================
    # STUDENT NOTIFICATIONS
    # =====================================================

    path(
        'notifications/',
        StudentNotificationListView.as_view(),
        name='student-notifications',
    ),

    path(
        'notifications/'
        '<int:invitation_id>/'
        'accept/',
        StudentAcceptInvitationView.as_view(),
        name='student-accept-invitation',
    ),

    path(
        'notifications/'
        '<int:invitation_id>/'
        'reject/',
        StudentRejectInvitationView.as_view(),
        name='student-reject-invitation',
    ),
]