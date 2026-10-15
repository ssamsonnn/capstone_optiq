from django.utils import timezone

from rest_framework import (
    generics,
    permissions,
    status,
)

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.exceptions import (
    PermissionDenied,
    ValidationError,
)

from accounts.models import User

from .models import (
    Subject,
    Enrollment,
    SubjectInvitation,
)

from .serializers import (
    SubjectSerializer,
    EnrollmentSerializer,
)


# =========================================================
# HELPER FUNCTIONS
# =========================================================

def get_full_name(user):
    first_name = (
        user.first_name or ''
    ).strip()

    last_name = (
        user.last_name or ''
    ).strip()

    full_name = (
        f'{first_name} {last_name}'
    ).strip()

    if full_name:
        return full_name

    return user.username


def serialize_student(user):
    return {
        'id': user.id,
        'username': user.username,
        'first_name': user.first_name,
        'last_name': user.last_name,
        'full_name': get_full_name(user),
        'email': user.email,
        'student_number': user.student_number,
        'school_email': user.school_email,
        'department': user.department_id,
        'department_name': (
            user.department.name
            if user.department
            else None
        ),
        'department_code': (
            user.department.code
            if user.department
            else None
        ),
        'is_active': user.is_active,
    }


def serialize_invitation(invitation):
    subject = invitation.subject

    instructor = (
        subject.instructor
    )

    return {
        'id': invitation.id,

        'status':
            invitation.status,

        'created_at':
            invitation.created_at,

        'responded_at':
            invitation.responded_at,

        'subject': {
            'id':
                subject.id,

            'code':
                subject.code,

            'name':
                subject.name,

            'schedule':
                subject.schedule,

            'department':
                subject.department_id,

            'department_name': (
                subject.department.name
                if subject.department
                else None
            ),

            'department_code': (
                subject.department.code
                if subject.department
                else None
            ),

            'instructor_id': (
                instructor.id
                if instructor
                else None
            ),

            'instructor_name': (
                get_full_name(
                    instructor
                )
                if instructor
                else ''
            ),
        },

        'invited_by': {
            'id':
                invitation.invited_by.id,

            'username':
                invitation.invited_by.username,

            'name':
                get_full_name(
                    invitation.invited_by
                ),
        },
    }


# =========================================================
# SUBJECT LIST / CREATE
# =========================================================

class SubjectListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        SubjectSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get_queryset(self):
        user = self.request.user

        queryset = (
            Subject.objects
            .select_related(
                'department',
                'instructor',
                'created_by',
            )
            .all()
        )

        # Department Head:
        # only own department subjects
        if (
            user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                user.department_id
                is None
            ):
                return (
                    Subject.objects.none()
                )

            queryset = (
                queryset.filter(
                    department_id=
                        user.department_id
                )
            )

        # Instructor:
        # only assigned subjects
        elif (
            user.role
            == User.Role.INSTRUCTOR
        ):
            queryset = (
                queryset.filter(
                    instructor=user
                )
            )

        # Student should not use
        # this general subject list
        elif (
            user.role
            == User.Role.STUDENT
        ):
            return (
                Subject.objects.none()
            )

        return (
            queryset
            .order_by('code')
        )

    def perform_create(
        self,
        serializer,
    ):
        user = self.request.user

        if (
            user.role
            != User.Role.INSTRUCTOR
        ):
            raise PermissionDenied(
                'Only instructors can '
                'create subjects.'
            )

        if (
            user.department_id
            is None
        ):
            raise ValidationError({
                'department':
                    'Your instructor account '
                    'has no department assigned.'
            })

        code = (
            serializer
            .validated_data
            .get(
                'code',
                '',
            )
            .strip()
            .upper()
        )

        if (
            Subject.objects
            .filter(
                department_id=
                    user.department_id,
                code__iexact=code,
            )
            .exists()
        ):
            raise ValidationError({
                'code':
                    'A subject with this code '
                    'already exists in your '
                    'department.'
            })

        serializer.save(
            department=user.department,
            instructor=user,
            created_by=user,
        )


# =========================================================
# SUBJECT DETAIL
# =========================================================

class SubjectDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        SubjectSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get_queryset(self):
        user = self.request.user

        queryset = (
            Subject.objects
            .select_related(
                'department',
                'instructor',
                'created_by',
            )
            .all()
        )

        # Department Head:
        # view subjects under own department.
        if (
            user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                user.department_id
                is None
            ):
                return (
                    Subject.objects.none()
                )

            queryset = queryset.filter(
                department_id=
                    user.department_id
            )

        # Instructor:
        # only own subjects.
        elif (
            user.role
            == User.Role.INSTRUCTOR
        ):
            queryset = queryset.filter(
                instructor=user
            )

        elif (
            user.role
            == User.Role.STUDENT
        ):
            return (
                Subject.objects.none()
            )

        return queryset

    def perform_update(
        self,
        serializer,
    ):
        user = self.request.user
        subject = serializer.instance

        if (
            user.role
            != User.Role.INSTRUCTOR
        ):
            raise PermissionDenied(
                'Only the subject instructor '
                'can update this subject.'
            )

        if (
            subject.instructor_id
            != user.id
        ):
            raise PermissionDenied(
                'You can only update your '
                'own subjects.'
            )

        if (
            user.department_id
            is None
        ):
            raise ValidationError({
                'department':
                    'Your instructor account '
                    'has no department assigned.'
            })

        code = (
            serializer
            .validated_data
            .get(
                'code',
                subject.code,
            )
            .strip()
            .upper()
        )

        if (
            Subject.objects
            .filter(
                department_id=
                    user.department_id,
                code__iexact=code,
            )
            .exclude(
                pk=subject.pk
            )
            .exists()
        ):
            raise ValidationError({
                'code':
                    'A subject with this code '
                    'already exists in your '
                    'department.'
            })

        serializer.save(
            department=user.department,
            instructor=user,
        )

    def perform_destroy(
        self,
        instance,
    ):
        user = self.request.user

        if (
            user.role
            != User.Role.INSTRUCTOR
        ):
            raise PermissionDenied(
                'Only the subject instructor '
                'can delete this subject.'
            )

        if (
            instance.instructor_id
            != user.id
        ):
            raise PermissionDenied(
                'You can only delete your '
                'own subjects.'
            )

        instance.delete()


# =========================================================
# INSTRUCTOR - MY ASSIGNED SUBJECTS
# =========================================================

class InstructorMySubjectsView(
    generics.ListAPIView
):
    serializer_class = (
        SubjectSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get_queryset(self):
        user = self.request.user

        if (
            user.role
            != User.Role.INSTRUCTOR
        ):
            return (
                Subject.objects.none()
            )

        return (
            Subject.objects
            .select_related(
                'department',
                'instructor',
                'created_by',
            )
            .filter(
                instructor=user,
                is_active=True,
            )
            .order_by(
                'code'
            )
        )


# =========================================================
# INSTRUCTOR - GENERATE CODE
# =========================================================

class GenerateInvitationCodeView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        subject_id,
    ):
        instructor = (
            request.user
        )

        if (
            instructor.role
            != User.Role.INSTRUCTOR
        ):
            return Response(
                {
                    'error':
                        'Only instructors '
                        'can generate '
                        'subject invitation '
                        'codes.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            subject = (
                Subject.objects
                .select_related(
                    'department',
                    'instructor',
                )
                .get(
                    id=subject_id,
                    is_active=True,
                )
            )

        except Subject.DoesNotExist:
            return Response(
                {
                    'error':
                        'Subject not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        # IMPORTANT:
        # Instructor must actually
        # be assigned to this subject.
        if (
            subject.instructor_id
            != instructor.id
        ):
            return Response(
                {
                    'error':
                        'You are not assigned '
                        'to this subject.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        code = (
            subject
            .generate_invitation_code()
        )

        return Response(
            {
                'message':
                    'Invitation code '
                    'generated successfully.',

                'subject_id':
                    subject.id,

                'subject_code':
                    subject.code,

                'invitation_code':
                    code,

                'expires_at':
                    subject
                    .invitation_code_expires_at,

                'valid_for_hours':
                    12,
            },
            status=(
                status.HTTP_200_OK
            ),
        )


# =========================================================
# INSTRUCTOR - AVAILABLE STUDENTS
# =========================================================

class InstructorAvailableStudentsView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        subject_id,
    ):
        instructor = (
            request.user
        )

        if (
            instructor.role
            != User.Role.INSTRUCTOR
        ):
            return Response(
                {
                    'error':
                        'Only instructors '
                        'can view students.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            subject = (
                Subject.objects
                .select_related(
                    'department',
                    'instructor',
                )
                .get(
                    id=subject_id,
                    instructor=instructor,
                    is_active=True,
                )
            )

        except Subject.DoesNotExist:
            return Response(
                {
                    'error':
                        'Subject not found '
                        'or you are not '
                        'assigned to it.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        if (
            subject.department_id
            is None
        ):
            return Response(
                {
                    'error':
                        'This subject has '
                        'no department.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        # Students already enrolled
        enrolled_student_ids = (
            Enrollment.objects
            .filter(
                subject=subject
            )
            .values_list(
                'student_id',
                flat=True,
            )
        )

        # Students who already
        # have pending invitation
        pending_student_ids = (
            SubjectInvitation.objects
            .filter(
                subject=subject,
                status=(
                    SubjectInvitation
                    .Status
                    .PENDING
                ),
            )
            .values_list(
                'student_id',
                flat=True,
            )
        )

        # SAME DEPARTMENT ONLY
        students = (
            User.objects
            .select_related(
                'department'
            )
            .filter(
                role=User.Role.STUDENT,
                department_id=(
                    subject.department_id
                ),
                is_active=True,
            )
            .exclude(
                id__in=
                    enrolled_student_ids
            )
            .exclude(
                id__in=
                    pending_student_ids
            )
            .order_by(
                'first_name',
                'last_name',
                'username',
            )
        )

        return Response(
            [
                serialize_student(
                    student
                )
                for student
                in students
            ],
            status=(
                status.HTTP_200_OK
            ),
        )


# =========================================================
# INSTRUCTOR - INVITE STUDENTS
# =========================================================

class InstructorInviteStudentsView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        subject_id,
    ):
        instructor = (
            request.user
        )

        if (
            instructor.role
            != User.Role.INSTRUCTOR
        ):
            return Response(
                {
                    'error':
                        'Only instructors '
                        'can invite students.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            subject = (
                Subject.objects
                .select_related(
                    'department',
                    'instructor',
                )
                .get(
                    id=subject_id,
                    instructor=instructor,
                    is_active=True,
                )
            )

        except Subject.DoesNotExist:
            return Response(
                {
                    'error':
                        'Subject not found '
                        'or you are not '
                        'assigned to it.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        if (
            subject.department_id
            is None
        ):
            return Response(
                {
                    'error':
                        'Subject has no '
                        'department assigned.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        student_ids = (
            request.data.get(
                'student_ids',
                []
            )
        )

        if (
            not isinstance(
                student_ids,
                list,
            )
            or
            len(student_ids) == 0
        ):
            return Response(
                {
                    'error':
                        'Please select at '
                        'least one student.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        students = (
            User.objects
            .select_related(
                'department'
            )
            .filter(
                id__in=student_ids,
                role=User.Role.STUDENT,
                department_id=(
                    subject.department_id
                ),
                is_active=True,
            )
        )

        found_ids = {
            student.id
            for student
            in students
        }

        requested_ids = set()

        for student_id in student_ids:
            try:
                requested_ids.add(
                    int(student_id)
                )
            except (
                TypeError,
                ValueError,
            ):
                pass

        # Prevent IDs from
        # another department/role
        invalid_ids = (
            requested_ids
            - found_ids
        )

        if invalid_ids:
            return Response(
                {
                    'error':
                        'One or more selected '
                        'students do not belong '
                        'to this department.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        invited = []
        skipped = []

        for student in students:
            # Already enrolled
            if (
                Enrollment.objects.filter(
                    student=student,
                    subject=subject,
                ).exists()
            ):
                skipped.append({
                    'student_id':
                        student.id,

                    'reason':
                        'Already enrolled',
                })

                continue

            # Already has pending invitation
            if (
                SubjectInvitation
                .objects
                .filter(
                    student=student,
                    subject=subject,
                    status=(
                        SubjectInvitation
                        .Status
                        .PENDING
                    ),
                )
                .exists()
            ):
                skipped.append({
                    'student_id':
                        student.id,

                    'reason':
                        'Invitation already '
                        'pending',
                })

                continue

            invitation = (
                SubjectInvitation
                .objects
                .create(
                    student=student,
                    subject=subject,
                    invited_by=instructor,
                )
            )

            invited.append(
                serialize_invitation(
                    invitation
                )
            )

        return Response(
            {
                'message':
                    'Student invitations '
                    'processed successfully.',

                'invited_count':
                    len(invited),

                'skipped_count':
                    len(skipped),

                'invitations':
                    invited,

                'skipped':
                    skipped,
            },
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# INSTRUCTOR - ENROLLED STUDENTS
# =========================================================

class InstructorEnrolledStudentsView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        subject_id,
    ):
        instructor = (
            request.user
        )

        if (
            instructor.role
            != User.Role.INSTRUCTOR
        ):
            return Response(
                {
                    'error':
                        'Only instructors '
                        'can view enrolled '
                        'students.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            subject = (
                Subject.objects
                .get(
                    id=subject_id,
                    instructor=instructor,
                )
            )

        except Subject.DoesNotExist:
            return Response(
                {
                    'error':
                        'Subject not found '
                        'or you are not '
                        'assigned to it.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        enrollments = (
            Enrollment.objects
            .select_related(
                'student',
                'student__department',
            )
            .filter(
                subject=subject
            )
            .order_by(
                'student__first_name',
                'student__last_name',
                'student__username',
            )
        )

        data = []

        for enrollment in enrollments:
            student = (
                enrollment.student
            )

            item = (
                serialize_student(
                    student
                )
            )

            item['enrolled_at'] = (
                enrollment.enrolled_at
            )

            data.append(item)

        return Response(
            data,
            status=(
                status.HTTP_200_OK
            ),
        )


# =========================================================
# STUDENT - ENROLL USING CODE
# =========================================================

class StudentEnrollSubjectView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
    ):
        student = (
            request.user
        )

        if (
            student.role
            != User.Role.STUDENT
        ):
            return Response(
                {
                    'error':
                        'Only students can '
                        'enroll in subjects.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        invitation_code = (
            request.data
            .get(
                'invitation_code',
                '',
            )
            .strip()
            .upper()
        )

        if not invitation_code:
            return Response(
                {
                    'error':
                        'Invitation code '
                        'is required.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        try:
            subject = (
                Subject.objects
                .select_related(
                    'department',
                    'instructor',
                )
                .get(
                    invitation_code__iexact=
                        invitation_code,

                    is_active=True,
                )
            )

        except Subject.DoesNotExist:
            return Response(
                {
                    'error':
                        'Invalid invitation '
                        'code.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        # Code must have an expiry
        if (
            subject
            .invitation_code_expires_at
            is None
        ):
            return Response(
                {
                    'error':
                        'This invitation code '
                        'is no longer valid.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        # 12-hour expiry check
        if (
            timezone.now()
            >=
            subject
            .invitation_code_expires_at
        ):
            return Response(
                {
                    'error':
                        'This invitation code '
                        'has expired. Please '
                        'ask your instructor '
                        'for a new code.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        # Student must belong
        # to a department
        if (
            student.department_id
            is None
        ):
            return Response(
                {
                    'error':
                        'Your student account '
                        'has no department '
                        'assigned.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        # SAME DEPARTMENT ONLY
        if (
            student.department_id
            !=
            subject.department_id
        ):
            return Response(
                {
                    'error':
                        'This subject belongs '
                        'to another department.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        enrollment, created = (
            Enrollment.objects
            .get_or_create(
                student=student,
                subject=subject,
            )
        )

        if not created:
            return Response(
                {
                    'error':
                        'You are already '
                        'enrolled in this '
                        'subject.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        serializer = (
            EnrollmentSerializer(
                enrollment
            )
        )

        return Response(
            {
                'message':
                    'Successfully enrolled '
                    'in subject.',

                'enrollment':
                    serializer.data,
            },
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# STUDENT - MY SUBJECTS
# =========================================================

class MySubjectsView(
    generics.ListAPIView
):
    serializer_class = (
        EnrollmentSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get_queryset(self):
        user = (
            self.request.user
        )

        if (
            user.role
            != User.Role.STUDENT
        ):
            return (
                Enrollment.objects.none()
            )

        return (
            Enrollment.objects
            .filter(
                student=user,
            )
            .select_related(
                'subject',
                'subject__department',
                'subject__instructor',
            )
            .order_by(
                '-enrolled_at',
            )
        )


# =========================================================
# STUDENT - UNENROLL
# =========================================================

class StudentUnenrollSubjectView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def delete(
        self,
        request,
        subject_id,
    ):
        student = (
            request.user
        )

        if (
            student.role
            != User.Role.STUDENT
        ):
            return Response(
                {
                    'error':
                        'Only students can '
                        'unenroll.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            enrollment = (
                Enrollment.objects
                .get(
                    student=student,
                    subject_id=subject_id,
                )
            )

        except Enrollment.DoesNotExist:
            return Response(
                {
                    'error':
                        'Enrollment not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        enrollment.delete()

        return Response(
            status=(
                status
                .HTTP_204_NO_CONTENT
            ),
        )


# =========================================================
# STUDENT - NOTIFICATIONS
# =========================================================

class StudentNotificationListView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
    ):
        student = (
            request.user
        )

        if (
            student.role
            != User.Role.STUDENT
        ):
            return Response(
                {
                    'error':
                        'Only students can '
                        'view these '
                        'notifications.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        invitations = (
            SubjectInvitation.objects
            .select_related(
                'subject',
                'subject__department',
                'subject__instructor',
                'invited_by',
            )
            .filter(
                student=student,
                status=(
                    SubjectInvitation
                    .Status
                    .PENDING
                ),
            )
            .order_by(
                '-created_at'
            )
        )

        return Response(
            [
                serialize_invitation(
                    invitation
                )
                for invitation
                in invitations
            ],
            status=(
                status.HTTP_200_OK
            ),
        )


# =========================================================
# STUDENT - ACCEPT INVITATION
# =========================================================

class StudentAcceptInvitationView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        invitation_id,
    ):
        student = (
            request.user
        )

        if (
            student.role
            != User.Role.STUDENT
        ):
            return Response(
                {
                    'error':
                        'Only students can '
                        'respond to invitations.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            invitation = (
                SubjectInvitation
                .objects
                .select_related(
                    'subject',
                )
                .get(
                    id=invitation_id,
                    student=student,
                    status=(
                        SubjectInvitation
                        .Status
                        .PENDING
                    ),
                )
            )

        except (
            SubjectInvitation
            .DoesNotExist
        ):
            return Response(
                {
                    'error':
                        'Pending invitation '
                        'not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        # Safety check:
        # invitation subject must
        # still be same department
        if (
            invitation
            .subject
            .department_id
            !=
            student.department_id
        ):
            return Response(
                {
                    'error':
                        'This subject belongs '
                        'to another department.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        success = (
            invitation.accept()
        )

        if not success:
            return Response(
                {
                    'error':
                        'Invitation can no '
                        'longer be accepted.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        enrollment = (
            Enrollment.objects.get(
                student=student,
                subject=(
                    invitation.subject
                ),
            )
        )

        serializer = (
            EnrollmentSerializer(
                enrollment
            )
        )

        return Response(
            {
                'message':
                    'Invitation accepted. '
                    'You are now enrolled '
                    'in the subject.',

                'enrollment':
                    serializer.data,
            },
            status=(
                status.HTTP_200_OK
            ),
        )


# =========================================================
# STUDENT - REJECT INVITATION
# =========================================================

class StudentRejectInvitationView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        invitation_id,
    ):
        student = (
            request.user
        )

        if (
            student.role
            != User.Role.STUDENT
        ):
            return Response(
                {
                    'error':
                        'Only students can '
                        'respond to invitations.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            invitation = (
                SubjectInvitation
                .objects
                .get(
                    id=invitation_id,
                    student=student,
                    status=(
                        SubjectInvitation
                        .Status
                        .PENDING
                    ),
                )
            )

        except (
            SubjectInvitation
            .DoesNotExist
        ):
            return Response(
                {
                    'error':
                        'Pending invitation '
                        'not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        success = (
            invitation.reject()
        )

        if not success:
            return Response(
                {
                    'error':
                        'Invitation can no '
                        'longer be rejected.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        return Response(
            {
                'message':
                    'Invitation rejected.'
            },
            status=(
                status.HTTP_200_OK
            ),
        )