from rest_framework import (
    generics,
    permissions,
    status,
)

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated
from .throttles import LoginIPThrottle, LoginAccountThrottle
from .password_reset import RecoveryEmailThrottle

from django.utils import timezone
from django.db import transaction
from django.conf import settings
from django.core.mail import send_mail
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError

import secrets
import string
import re

from rest_framework.exceptions import (
    PermissionDenied,
    ValidationError,
    AuthenticationFailed,
)

from rest_framework_simplejwt.views import (
    TokenObtainPairView,
)

from rest_framework_simplejwt.serializers import (
    TokenObtainPairSerializer,
)


# =========================================================
# ACCOUNTS MODELS
# =========================================================

from .models import (
    User,
    Department,
    ApplicantApplication,
    AdmissionRequirement,
    ApplicantRequirementSubmission,
    ActivityLog,
)


# =========================================================
# SUBJECTS MODELS
# =========================================================

from subjects.models import (
    Subject,
    Enrollment,
)

from exams.models import (
    AdmissionIntake,
    AdmissionProgram,
)

# =========================================================
# SERIALIZERS
# =========================================================

from .serializers import (
    UserRegisterSerializer,
    UserSerializer,
    AdminUserCreateSerializer,
    SubjectSerializer,
    DepartmentSerializer,
    EnrollmentSerializer,

    AdmissionRequirementSerializer,
    ApplicantRequirementSubmissionSerializer,
    ApplicantApplicationSerializer,
    ActivityLogSerializer,
)

from .activity import (
    get_user_display_name,
    log_activity,
)


# =========================================================
# STUDENT ACCOUNT HELPERS
# =========================================================


def _normalize_student_number(value):
    return value.strip().upper() if isinstance(value, str) else ''


def _student_number_error(student_number):
    if not student_number:
        return 'Enter the official student number issued by the school.'
    # The school assigns the numeric suffix. Preserve its leading zeros and
    # length; the existing database field supports up to 20 characters total.
    if len(student_number) > 20 or not re.fullmatch(
        r'[ABCT][0-9]{2}-[0-9]+', student_number,
    ):
        return (
            'Use A, B, C, or T, followed by the two-digit entry year, '
            'a hyphen, and the school-assigned numeric ID '
            '(example: A23-36156; maximum 20 characters).'
        )
    return None


def _student_school_email(student_number):
    domain = getattr(
        settings,
        'STUDENT_EMAIL_DOMAIN',
        'student.mseuf.edu.ph',
    ).strip().lower()

    return f'{student_number}@{domain}'


def _generate_temporary_password(length=12):
    alphabet = (
        string.ascii_letters
        + string.digits
        + '!@#$%&*'
    )

    while True:
        password = ''.join(
            secrets.choice(alphabet)
            for _ in range(length)
        )

        if (
            any(c.islower() for c in password)
            and any(c.isupper() for c in password)
            and any(c.isdigit() for c in password)
            and any(c in '!@#$%&*' for c in password)
        ):
            return password


# =========================================================
# ADMIN USER DETAIL
# =========================================================

class AdminUserDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    queryset = (
        User.objects
        .select_related(
            'department'
        )
        .all()
    )

    serializer_class = (
        UserSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        if (
            self.request.user.role
            != User.Role.ADMIN
        ):
            raise PermissionDenied(
                'Only ICTD Administrators '
                'can manage user accounts.'
            )

        return super().get_queryset()

    def perform_update(
        self,
        serializer
    ):
        actor = self.request.user
        instance = serializer.instance

        before = {
            'first_name': instance.first_name,
            'last_name': instance.last_name,
            'email': instance.email,
            'role': instance.role,
            'department_id': instance.department_id,
            'is_active': instance.is_active,
        }

        validated_data = (
            serializer.validated_data
        )

        changed_fields = []

        for field in [
            'first_name',
            'last_name',
            'email',
            'role',
        ]:
            if (
                field in validated_data
                and before[field]
                != validated_data[field]
            ):
                changed_fields.append(
                    field
                )

        if 'department' in validated_data:
            new_department = (
                validated_data.get(
                    'department'
                )
            )

            new_department_id = (
                new_department.id
                if new_department
                else None
            )

            if (
                before['department_id']
                != new_department_id
            ):
                changed_fields.append(
                    'department'
                )

        status_changed = (
            'is_active' in validated_data
            and before['is_active']
            != validated_data['is_active']
        )

        old_status = (
            'Active'
            if before['is_active']
            else 'Inactive'
        )

        with transaction.atomic():
            updated_user = serializer.save()

            target_name = (
                get_user_display_name(
                    updated_user
                )
            )

            if changed_fields:
                log_activity(
                    actor=actor,
                    action_type=(
                        ActivityLog
                        .ActionType
                        .EDITED_ACCOUNT
                    ),
                    target_type='User',
                    target_id=updated_user.id,
                    target_name=target_name,
                    description=(
                        f'Edited account for '
                        f'{target_name}.'
                    ),
                    metadata={
                        'changed_fields':
                            changed_fields,
                    },
                )

            if status_changed:
                new_status = (
                    'Active'
                    if updated_user.is_active
                    else 'Inactive'
                )

                log_activity(
                    actor=actor,
                    action_type=(
                        ActivityLog
                        .ActionType
                        .CHANGED_ACCOUNT_STATUS
                    ),
                    target_type='User',
                    target_id=updated_user.id,
                    target_name=target_name,
                    description=(
                        f'Changed account status '
                        f'for {target_name} from '
                        f'{old_status} to '
                        f'{new_status}.'
                    ),
                    metadata={
                        'from': old_status,
                        'to': new_status,
                    },
                )

    def perform_destroy(
        self,
        instance
    ):
        actor = self.request.user

        target_id = instance.id
        target_name = (
            get_user_display_name(
                instance
            )
        )
        target_role = instance.role

        with transaction.atomic():
            log_activity(
                actor=actor,
                action_type=(
                    ActivityLog
                    .ActionType
                    .DELETED_ACCOUNT
                ),
                target_type='User',
                target_id=target_id,
                target_name=target_name,
                description=(
                    f'Deleted account for '
                    f'{target_name}.'
                ),
                metadata={
                    'role': target_role,
                },
            )

            instance.delete()


# =========================================================
# INSTRUCTORS
# =========================================================

class _DirectoryUserSerializer(UserSerializer):
    # Directory lists do not need birth dates, addresses or guardian details.
    class Meta(UserSerializer.Meta):
        fields = [field for field in UserSerializer.Meta.fields
                  if field not in ('applicant_profile', 'recovery_email')]
        read_only_fields = fields


class InstructorListView(
    generics.ListAPIView
):
    serializer_class = (
        _DirectoryUserSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        if self.request.user.role not in (
            User.Role.ADMIN, User.Role.DEPT_HEAD, User.Role.INSTRUCTOR,
        ):
            raise PermissionDenied('You cannot access this directory.')
        logged_user = (
            self.request.user
        )

        queryset = (
            User.objects
            .select_related(
                'department'
            )
            .filter(
                role=User.Role.INSTRUCTOR,
                is_active=True,
            )
        )

        if logged_user.role == User.Role.INSTRUCTOR:
            queryset = queryset.filter(pk=logged_user.pk)

        # Department Head:
        # same-department instructors only
        if (
            logged_user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                logged_user.department_id
                is None
            ):
                return (
                    User.objects.none()
                )

            queryset = queryset.filter(
                department_id=(
                    logged_user.department_id
                )
            )

        return queryset.order_by(
            'first_name',
            'last_name',
            'username',
        )


# =========================================================
# STUDENTS
# =========================================================

class StudentListView(
    generics.ListAPIView
):
    serializer_class = (
        _DirectoryUserSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        if self.request.user.role not in (
            User.Role.ADMIN, User.Role.DEPT_HEAD, User.Role.INSTRUCTOR,
        ):
            raise PermissionDenied('You cannot access this directory.')
        logged_user = (
            self.request.user
        )

        queryset = (
            User.objects
            .select_related(
                'department'
            )
            .filter(
                role=User.Role.STUDENT,
                is_active=True,
            )
        )

        if logged_user.role == User.Role.INSTRUCTOR:
            queryset = queryset.filter(
                subject_enrollments__subject__instructor=logged_user,
            ).distinct()

        # Department Head:
        # same-department students only
        if (
            logged_user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                logged_user.department_id
                is None
            ):
                return (
                    User.objects.none()
                )

            queryset = queryset.filter(
                department_id=(
                    logged_user.department_id
                )
            )

        return queryset.order_by(
            'first_name',
            'last_name',
            'username',
        )

# =========================================================
# APPLICANTS
# =========================================================

class ApplicantListView(
    generics.ListAPIView
):
    serializer_class = _DirectoryUserSerializer

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        if self.request.user.role not in (User.Role.ADMIN, User.Role.OSAS):
            raise PermissionDenied('Only admission staff can list applicants.')
        return (
            User.objects
            .filter(
                role=User.Role.APPLICANT,
                is_active=True,
            )
            .order_by(
                'first_name',
                'last_name',
                'username',
            )
        )
# =========================================================
# ADMIN USER MANAGEMENT
# =========================================================

class AdminUserListCreateView(
    generics.ListCreateAPIView
):
    queryset = (
        User.objects
        .select_related(
            'department'
        )
        .all()
        .order_by('-id')
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        if (
            self.request.user.role
            != User.Role.ADMIN
        ):
            raise PermissionDenied(
                'Only ICTD Administrators '
                'can manage user accounts.'
            )

        return super().get_queryset()

    def get_serializer_class(
        self
    ):
        if (
            self.request.method
            == 'POST'
        ):
            return (
                AdminUserCreateSerializer
            )

        return UserSerializer

    def perform_create(
        self,
        serializer
    ):
        if (
            self.request.user.role
            != User.Role.ADMIN
        ):
            raise PermissionDenied(
                'Only ICTD Administrators '
                'can create user accounts.'
            )

        with transaction.atomic():
            created_user = serializer.save()

            target_name = (
                get_user_display_name(
                    created_user
                )
            )

            log_activity(
                actor=self.request.user,
                action_type=(
                    ActivityLog
                    .ActionType
                    .CREATED_ACCOUNT
                ),
                target_type='User',
                target_id=created_user.id,
                target_name=target_name,
                description=(
                    f'Created account for '
                    f'{target_name}.'
                ),
                metadata={
                    'role': created_user.role,
                    'is_active':
                        created_user.is_active,
                },
            )


# =========================================================
# ADMIN ACTIVITY LOGS
# =========================================================

class AdminActivityLogListView(
    generics.ListAPIView
):
    serializer_class = (
        ActivityLogSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        if (
            self.request.user.role
            != User.Role.ADMIN
        ):
            raise PermissionDenied(
                'Only ICTD Administrators '
                'can view activity logs.'
            )

        queryset = (
            ActivityLog.objects
            .select_related(
                'actor'
            )
            .all()
        )

        action_type = (
            self.request.query_params
            .get(
                'action_type'
            )
        )

        if action_type:
            queryset = queryset.filter(
                action_type=action_type
            )

        try:
            limit = int(
                self.request.query_params
                .get(
                    'limit',
                    20
                )
            )
        except (
            TypeError,
            ValueError,
        ):
            limit = 20

        limit = max(
            1,
            min(
                limit,
                100
            )
        )

        return queryset[:limit]


# =========================================================
# REGISTER
# =========================================================

class RegisterView(
    generics.CreateAPIView
):
    queryset = (
        User.objects.all()
    )

    serializer_class = (
        UserRegisterSerializer
    )

    permission_classes = [
        permissions.AllowAny
    ]


# =========================================================
# LOGIN
# =========================================================

# =========================================================
# ADMIN - APPLICANT TO STUDENT
# =========================================================

class AdminConvertApplicantToStudentView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        if request.user.role != User.Role.ADMIN:
            raise PermissionDenied(
                'Only ICTD Administrators can create student accounts.'
            )

        try:
            user = User.objects.select_related('department').get(pk=pk)
        except User.DoesNotExist:
            return Response(
                {'error': 'User not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        if user.role != User.Role.APPLICANT:
            return Response(
                {'error': 'Only applicant accounts can be converted to students.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        student_number = _normalize_student_number(
            request.data.get('student_number')
        )

        student_number_error = _student_number_error(student_number)
        if student_number_error:
            return Response(
                {'error': student_number_error},
                status=status.HTTP_400_BAD_REQUEST,
            )

        department_id = request.data.get('department')
        try:
            department_id = int(department_id)
        except (TypeError, ValueError):
            return Response(
                {'error': 'Department is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            department = Department.objects.get(pk=department_id)
        except Department.DoesNotExist:
            return Response(
                {'error': 'Department not found.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        school_email = _student_school_email(student_number)

        if User.objects.exclude(pk=user.pk).filter(
            student_number__iexact=student_number
        ).exists():
            return Response(
                {'error': 'That student number is already assigned.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if User.objects.exclude(pk=user.pk).filter(
            school_email__iexact=school_email
        ).exists():
            return Response(
                {'error': 'That student school login already exists.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        with transaction.atomic():
            user.student_number = student_number
            user.school_email = school_email
            user.department = department
            user.role = User.Role.STUDENT
            user.is_active = True
            user.save(
                update_fields=[
                    'student_number',
                    'school_email',
                    'department',
                    'role',
                    'is_active',
                ]
            )

            log_activity(
                actor=request.user,
                action_type=ActivityLog.ActionType.EDITED_ACCOUNT,
                target_type='User',
                target_id=user.id,
                target_name=get_user_display_name(user),
                description=(
                    f'Converted applicant {get_user_display_name(user)} '
                    f'to student {student_number}.'
                ),
                metadata={
                    'student_number': student_number,
                    'school_email': school_email,
                    'department_id': department.id,
                },
            )

        return Response(
            {
                'message': 'Student account created successfully.',
                'student': UserSerializer(user).data,
            },
            status=status.HTTP_200_OK,
        )


class AdminSendStudentAccountView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, pk):
        if request.user.role != User.Role.ADMIN:
            raise PermissionDenied(
                'Only ICTD Administrators can send student accounts.'
            )

        try:
            user = User.objects.select_related('department').get(pk=pk)
        except User.DoesNotExist:
            return Response(
                {'error': 'User not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        if user.role != User.Role.STUDENT:
            return Response(
                {'error': 'Selected account is not a student account.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not user.student_number or not user.school_email:
            return Response(
                {
                    'error': (
                        'Assign a student number and school login before '
                        'sending credentials.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        personal_email = (user.email or '').strip()
        if not personal_email:
            return Response(
                {'error': 'The applicant has no registered personal email.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        temporary_password = _generate_temporary_password()
        full_name = get_user_display_name(user)

        message = (
            f'Hello {full_name},\n\n'
            'Your EvalSmart student account is ready.\n\n'
            f'Name: {full_name}\n'
            f'Student Number: {user.student_number}\n'
            f'Student Portal Login: {user.school_email}\n'
            f'Temporary Password: {temporary_password}\n\n'
            'Use the student portal login above to access EvalSmart. '
            'Please change your password after your first login.\n'
        )

        try:
            with transaction.atomic():
                user.set_password(temporary_password)
                user.save(update_fields=['password'])

                sent = send_mail(
                    subject='Your EvalSmart Student Account',
                    message=message,
                    from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', None),
                    recipient_list=[personal_email],
                    fail_silently=False,
                )

                if sent < 1:
                    raise RuntimeError(
                        'Email service did not accept the message.'
                    )

                log_activity(
                    actor=request.user,
                    action_type=ActivityLog.ActionType.UPDATED_RECORD,
                    target_type='User',
                    target_id=user.id,
                    target_name=full_name,
                    description=(
                        f'Sent student portal credentials for {full_name} '
                        f'to the registered personal email.'
                    ),
                    metadata={
                        'student_number': user.student_number,
                        'school_email': user.school_email,
                        'recipient': personal_email,
                    },
                )
        except Exception as exc:
            return Response(
                {
                    'error': (
                        'Unable to send the student credentials email. '
                        f'{exc}'
                    )
                },
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        backend_name = getattr(settings, 'EMAIL_BACKEND', '')
        delivery_mode = (
            'console'
            if backend_name.endswith('console.EmailBackend')
            else 'email'
        )

        return Response(
            {
                'message': (
                    'Student credentials prepared successfully.'
                    if delivery_mode == 'console'
                    else 'Student credentials sent successfully.'
                ),
                'recipient': personal_email,
                'school_email': user.school_email,
                'student_number': user.student_number,
                'delivery_mode': delivery_mode,
            },
            status=status.HTTP_200_OK,
        )


class CustomTokenObtainPairSerializer(
    TokenObtainPairSerializer
):
    def validate(
        self,
        attrs
    ):
        login_value = (
            attrs.get(
                self.username_field
            )
            or ''
        ).strip()

        if login_value:
            student = (
                User.objects
                .filter(
                    school_email__iexact=login_value
                )
                .only('username')
                .first()
            )

            if student is not None:
                attrs[
                    self.username_field
                ] = student.username

        data = (
            super().validate(
                attrs
            )
        )

        if (
            self.user.role == User.Role.STUDENT
            and self.user.school_email
            and login_value.casefold()
            != self.user.school_email.casefold()
        ):
            raise AuthenticationFailed(
                'Use your student portal email to sign in.'
            )

        data['role'] = (
            self.user.role
        )

        data['username'] = (
            self.user.username
        )

        data['user_id'] = (
            self.user.id
        )

        data['first_name'] = (
            self.user.first_name
        )

        data['last_name'] = (
            self.user.last_name
        )

        data['student_number'] = (
            self.user.student_number
        )

        data['school_email'] = (
            self.user.school_email
        )

        display_name = (
            f'{self.user.first_name} '
            f'{self.user.last_name}'
        ).strip()

        data['display_name'] = (
            display_name
            or self.user.username
        )

        data['department'] = (
            self.user.department_id
        )

        if self.user.department:
            data[
                'department_name'
            ] = (
                self.user
                .department
                .name
            )

            data[
                'department_code'
            ] = (
                self.user
                .department
                .code
            )

        else:
            data[
                'department_name'
            ] = None

            data[
                'department_code'
            ] = None

        return data


class CustomTokenObtainPairView(
    TokenObtainPairView
):
    throttle_classes = [LoginIPThrottle, LoginAccountThrottle]

    serializer_class = (
        CustomTokenObtainPairSerializer
    )


# =========================================================
# PROFILE
# =========================================================

class ProfileView(APIView):
    permission_classes = [
        IsAuthenticated
    ]

    def get_throttles(self):
        if self.request.method == 'PATCH':
            return [RecoveryEmailThrottle()]
        return super().get_throttles()

    def get(
        self,
        request
    ):
        serializer = (
            UserSerializer(
                request.user
            )
        )

        return Response(
            serializer.data
        )

    def patch(
        self,
        request
    ):
        allowed_fields = {
            'recovery_email',
        }

        if set(request.data) - allowed_fields:
            return Response(
                {'error': 'Account identity is read-only. Only recovery_email can be updated here.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if request.user.role == User.Role.APPLICANT:
            return Response(
                {'error': 'Applicants use their registered application email for password recovery.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not isinstance(request.data.get('recovery_email'), str) or not request.data['recovery_email'].strip():
            return Response(
                {'recovery_email': ['Enter your recovery email.']},
                status=status.HTTP_400_BAD_REQUEST,
            )

        serializer = (
            UserSerializer(
                request.user,
                data=request.data,
                partial=True
            )
        )

        if serializer.is_valid():
            serializer.save()

            response = Response({
                'message': 'Recovery email saved successfully.',
                'user': serializer.data,
            })
            response['Cache-Control'] = 'no-store'
            return response

        return Response(
            serializer.errors,
            status=(
                status
                .HTTP_400_BAD_REQUEST
            )
        )


# =========================================================
# ME
# =========================================================

class MeView(APIView):
    permission_classes = [
        IsAuthenticated
    ]

    def get(
        self,
        request
    ):
        serializer = (
            UserSerializer(
                request.user
            )
        )

        return Response(
            serializer.data
        )


# =========================================================
# USER LIST
# =========================================================

class UserListView(
    generics.ListAPIView
):
    queryset = (
        User.objects
        .select_related(
            'department'
        )
        .all()
    )

    serializer_class = (
        UserSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]


# =========================================================
# CHANGE PASSWORD
# =========================================================

class ChangePasswordView(APIView):
    permission_classes = [
        IsAuthenticated
    ]

    def post(
        self,
        request
    ):
        current_password = (
            request.data.get(
                'current_password',
                '',
            )
        )

        new_password = (
            request.data.get(
                'new_password',
                '',
            )
        )

        if not isinstance(current_password, str) or not isinstance(new_password, str):
            return Response(
                {'error': 'Passwords must be text.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not (
            request.user
            .check_password(
                current_password
            )
        ):
            return Response(
                {
                    'error':
                        'Current password '
                        'is incorrect.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        try:
            validate_password(new_password, request.user)
        except DjangoValidationError as exc:
            return Response(
                {'error': ' '.join(exc.messages)},
                status=status.HTTP_400_BAD_REQUEST,
            )

        request.user.set_password(
            new_password
        )

        request.user.save(
            update_fields=[
                'password'
            ]
        )

        return Response({
            'message':
                'Password changed '
                'successfully.'
        })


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
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        logged_user = (
            self.request.user
        )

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
        # subjects in own department only
        if (
            logged_user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                logged_user.department_id
                is None
            ):
                return (
                    Subject.objects.none()
                )

            queryset = queryset.filter(
                department_id=(
                    logged_user.department_id
                )
            )

        return (
            queryset
            .order_by('code')
        )

    def perform_create(
        self,
        serializer
    ):
        logged_user = (
            self.request.user
        )

        if (
            logged_user.role
            != User.Role.DEPT_HEAD
        ):
            raise PermissionDenied(
                'Only Department Heads '
                'can create subjects.'
            )

        if (
            logged_user.department_id
            is None
        ):
            raise ValidationError({
                'department':
                    'Your Department Head '
                    'account does not have '
                    'a department assigned.'
            })

        instructor = (
            serializer
            .validated_data
            .get(
                'instructor'
            )
        )

        if instructor is None:
            raise ValidationError({
                'instructor':
                    'Instructor is required.'
            })

        if (
            instructor.role
            != User.Role.INSTRUCTOR
        ):
            raise ValidationError({
                'instructor':
                    'Selected account '
                    'is not an instructor.'
            })

        if not instructor.is_active:
            raise ValidationError({
                'instructor':
                    'Selected instructor '
                    'is inactive.'
            })

        if (
            instructor.department_id
            !=
            logged_user.department_id
        ):
            raise ValidationError({
                'instructor':
                    'The selected instructor '
                    'does not belong to your '
                    'department.'
            })

        serializer.save(
            department=(
                logged_user.department
            ),
            created_by=(
                logged_user
            ),
        )


# =========================================================
# SUBJECT DETAIL / EDIT / DELETE
# =========================================================

class SubjectDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        SubjectSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        logged_user = (
            self.request.user
        )

        queryset = (
            Subject.objects
            .select_related(
                'department',
                'instructor',
                'created_by',
            )
            .all()
        )

        # Department Head cannot access
        # another department's subject
        if (
            logged_user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                logged_user.department_id
                is None
            ):
                return (
                    Subject.objects.none()
                )

            queryset = queryset.filter(
                department_id=(
                    logged_user.department_id
                )
            )

        return queryset


# =========================================================
# STUDENT ENROLL SUBJECT
# =========================================================

class StudentEnrollSubjectView(
    APIView
):
    permission_classes = [
        IsAuthenticated
    ]

    def post(
        self,
        request
    ):
        student = (
            request.user
        )

        # Only STUDENT accounts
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
                ''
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

        # Find active subject using
        # generated invitation code
        try:
            subject = (
                Subject.objects
                .select_related(
                    'department',
                    'instructor',
                )
                .get(
                    invitation_code=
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
                        'does not have a '
                        'department assigned.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        # Prevent students from joining
        # another department's subject
        if (
            subject.department_id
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

        enrollment, created = (
            Enrollment.objects
            .get_or_create(
                student=student,
                subject=subject,
            )
        )

        # Prevent duplicate enrollment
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
# STUDENT MY SUBJECTS
# =========================================================

class MySubjectsView(
    generics.ListAPIView
):
    serializer_class = (
        EnrollmentSerializer
    )

    permission_classes = [
        IsAuthenticated
    ]

    def get_queryset(self):
        student = (
            self.request.user
        )

        if (
            student.role
            != User.Role.STUDENT
        ):
            return (
                Enrollment.objects.none()
            )

        return (
            Enrollment.objects
            .filter(
                student=student
            )
            .select_related(
                'subject',
                'subject__department',
                'subject__instructor',
            )
            .order_by(
                '-enrolled_at'
            )
        )


# =========================================================
# STUDENT UNENROLL SUBJECT
# =========================================================

class StudentUnenrollSubjectView(
    APIView
):
    permission_classes = [
        IsAuthenticated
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
            )
        )


# =========================================================
# DEPARTMENTS
# =========================================================

class DepartmentListView(
    generics.ListAPIView
):
    queryset = (
        Department.objects
        .all()
        .order_by('name')
    )

    serializer_class = (
        DepartmentSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

# =========================================================
# APPLICANT - AVAILABLE ADMISSION INTAKES
# =========================================================

class ApplicantAdmissionIntakeListView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get(
        self,
        request
    ):
        user = request.user

        if (
            user.role
            != User.Role.APPLICANT
        ):
            return Response(
                {
                    'error':
                        'Only applicants can '
                        'view admission intakes.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        now = timezone.now()

        intakes = (
            AdmissionIntake.objects
            .filter(
                is_active=True,
                is_published=True,
            )
            .prefetch_related(
                'requirements'
            )
            .order_by(
                '-created_at'
            )
        )

        available_intakes = []

        for intake in intakes:
            is_open = True

            if (
                intake.application_start
                and now < intake.application_start
            ):
                is_open = False

            if (
                intake.application_end
                and now > intake.application_end
            ):
                is_open = False

            existing_application = (
                ApplicantApplication.objects
                .select_related(
                    'program',
                    'program__department',
                )
                .filter(
                    applicant=user,
                    intake=intake,
                )
                .first()
            )

            available_intakes.append({
                'id': intake.id,
                'title': intake.title,
                'school_year': intake.school_year,
                'description': intake.description,
                'application_start': intake.application_start,
                'application_end': intake.application_end,
                'is_open': is_open,
                'has_applied': (
                    existing_application is not None
                ),
                'application_id': (
                    existing_application.id
                    if existing_application
                    else None
                ),
                'verification_status': (
                    existing_application.verification_status
                    if existing_application
                    else None
                ),
                'program_id': (
                    existing_application.program_id
                    if existing_application
                    else None
                ),
                'program_code': (
                    existing_application.program.code
                    if existing_application
                    and existing_application.program
                    else None
                ),
                'program_name': (
                    existing_application.program.name
                    if existing_application
                    and existing_application.program
                    else None
                ),
                'program_department_name': (
                    existing_application.program.department.name
                    if existing_application
                    and existing_application.program
                    and existing_application.program.department
                    else None
                ),
                'program_department_code': (
                    existing_application.program.department.code
                    if existing_application
                    and existing_application.program
                    and existing_application.program.department
                    else None
                ),
                'requirements': [
                    {
                        'id': requirement.id,
                        'name': requirement.name,
                        'description': requirement.description,
                        'is_required': requirement.is_required,
                    }
                    for requirement
                    in intake.requirements.filter(
                        is_active=True
                    )
                ],
            })

        return Response(
            available_intakes
        )


# =========================================================
# APPLICANT - APPLY TO ADMISSION INTAKE
# =========================================================

class ApplicantApplyAdmissionIntakeView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def post(
        self,
        request,
        intake_id,
    ):
        user = request.user

        if (
            user.role
            != User.Role.APPLICANT
        ):
            return Response(
                {
                    'error':
                        'Only applicants can '
                        'apply for admission.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            intake = (
                AdmissionIntake.objects
                .prefetch_related(
                    'requirements'
                )
                .get(
                    id=intake_id,
                    is_active=True,
                    is_published=True,
                )
            )

        except AdmissionIntake.DoesNotExist:
            return Response(
                {
                    'error':
                        'Admission intake '
                        'not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        now = timezone.now()

        if (
            intake.application_start
            and now < intake.application_start
        ):
            return Response(
                {
                    'error':
                        'Applications for this '
                        'admission intake have '
                        'not started yet.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        if (
            intake.application_end
            and now > intake.application_end
        ):
            return Response(
                {
                    'error':
                        'Applications for this '
                        'admission intake are '
                        'already closed.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        program_id = request.data.get(
            'program'
        )

        if not program_id:
            return Response(
                {
                    'error':
                        'Please select the program '
                        'you are applying for.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        try:
            program = (
                AdmissionProgram.objects
                .select_related(
                    'department'
                )
                .get(
                    id=program_id,
                    is_active=True,
                )
            )

        except (
            AdmissionProgram.DoesNotExist,
            ValueError,
            TypeError,
        ):
            return Response(
                {
                    'error':
                        'Selected admission program '
                        'is not available.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        application = (
            ApplicantApplication.objects
            .select_related(
                'program',
                'program__department',
            )
            .filter(
                applicant=user,
                intake=intake,
            )
            .first()
        )

        if application is not None:
            locked_statuses = [
                ApplicantApplication
                .VerificationStatus
                .FOR_VERIFICATION,
                ApplicantApplication
                .VerificationStatus
                .VERIFIED,
            ]

            if (
                application.verification_status
                in locked_statuses
            ):
                if (
                    application.program_id
                    != program.id
                ):
                    return Response(
                        {
                            'error':
                                'Your selected program can no longer '
                                'be changed while the application is '
                                'for verification or already verified.'
                        },
                        status=(
                            status
                            .HTTP_400_BAD_REQUEST
                        ),
                    )

                serializer = (
                    ApplicantApplicationSerializer(
                        application
                    )
                )

                return Response(
                    {
                        'message':
                            'You already applied '
                            'to this admission intake.',
                        'application':
                            serializer.data,
                    },
                    status=(
                        status.HTTP_200_OK
                    ),
                )

            program_changed = (
                application.program_id
                != program.id
            )

            if program_changed:
                application.program = program
                application.save(
                    update_fields=[
                        'program',
                        'updated_at',
                    ]
                )

            serializer = (
                ApplicantApplicationSerializer(
                    application
                )
            )

            return Response(
                {
                    'message': (
                        'Selected program updated successfully.'
                        if program_changed
                        else 'You already applied to this admission intake.'
                    ),
                    'application':
                        serializer.data,
                },
                status=(
                    status.HTTP_200_OK
                ),
            )

        application = (
            ApplicantApplication.objects
            .create(
                applicant=user,
                intake=intake,
                program=program,
            )
        )

        serializer = (
            ApplicantApplicationSerializer(
                application
            )
        )

        return Response(
            {
                'message':
                    'Admission application '
                    'created successfully.',
                'application':
                    serializer.data,
            },
            status=(
                status.HTTP_201_CREATED
            ),
        )


# =========================================================
# APPLICANT ADMISSION REQUIREMENTS
# =========================================================

class AdmissionRequirementListView(
    generics.ListAPIView
):
    serializer_class = (
        AdmissionRequirementSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        user = self.request.user

        if (
            user.role
            != User.Role.APPLICANT
        ):
            return (
                AdmissionRequirement.objects.none()
            )

        intake_id = (
            self.request.query_params.get(
                'intake_id'
            )
        )

        if not intake_id:
            return (
                AdmissionRequirement.objects.none()
            )

        application_exists = (
            ApplicantApplication.objects
            .filter(
                applicant=user,
                intake_id=intake_id,
            )
            .exists()
        )

        if not application_exists:
            return (
                AdmissionRequirement.objects.none()
            )

        return (
            AdmissionRequirement.objects
            .filter(
                admission_intakes__id=intake_id,
                is_active=True,
            )
            .distinct()
            .order_by('id')
        )

# =========================================================
# APPLICANT APPLICATION STATUS
# =========================================================

class MyApplicantApplicationView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get(
        self,
        request
    ):
        user = request.user

        if (
            user.role
            != User.Role.APPLICANT
        ):
            return Response(
                {
                    'error':
                        'Only applicants can '
                        'access this page.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        intake_id = (
            request.query_params.get(
                'intake_id'
            )
        )

        queryset = (
            ApplicantApplication.objects
            .filter(
                applicant=user
            )
            .select_related(
                'intake',
                'program',
                'program__department',
                'verified_by',
            )
            .prefetch_related(
                'requirement_submissions',
                'requirement_submissions__requirement',
            )
        )

        if intake_id:
            queryset = queryset.filter(
                intake_id=intake_id
            )

        application = (
            queryset
            .order_by('-created_at')
            .first()
        )

        if application is None:
            return Response(
                {
                    'application': None
                },
                status=(
                    status.HTTP_200_OK
                ),
            )

        serializer = (
            ApplicantApplicationSerializer(
                application
            )
        )

        return Response(
            serializer.data
        )

# =========================================================
# APPLICANT UPLOAD REQUIREMENT
# =========================================================

class ApplicantRequirementUploadView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def post(
        self,
        request
    ):
        user = request.user

        if (
            user.role
            != User.Role.APPLICANT
        ):
            return Response(
                {
                    'error':
                        'Only applicants can '
                        'upload requirements.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        intake_id = request.data.get('intake_id')
        requirement_id = request.data.get('requirement')
        uploaded_file = request.FILES.get('file')

        if not intake_id:
            return Response(
                {'error': 'Admission intake is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not requirement_id:
            return Response(
                {'error': 'Requirement is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if uploaded_file is None:
            return Response(
                {'error': 'File is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            application = (
                ApplicantApplication.objects
                .select_related('intake')
                .get(
                    applicant=user,
                    intake_id=intake_id,
                )
            )
        except ApplicantApplication.DoesNotExist:
            return Response(
                {
                    'error':
                        'You must apply to this '
                        'admission intake first.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        if (
            application.verification_status
            == ApplicantApplication.VerificationStatus.FOR_VERIFICATION
        ):
            return Response(
                {
                    'error':
                        'Your application is '
                        'currently for verification.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if (
            application.verification_status
            == ApplicantApplication.VerificationStatus.VERIFIED
        ):
            return Response(
                {
                    'error':
                        'Your application has '
                        'already been verified.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            requirement = (
                application.intake.requirements.get(
                    id=requirement_id,
                    is_active=True,
                )
            )
        except AdmissionRequirement.DoesNotExist:
            return Response(
                {
                    'error':
                        'This requirement does not belong '
                        'to the selected admission intake.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        allowed_extensions = [
            '.pdf',
            '.jpg',
            '.jpeg',
            '.png',
        ]

        file_name = uploaded_file.name.lower()

        if not any(
            file_name.endswith(extension)
            for extension in allowed_extensions
        ):
            return Response(
                {
                    'error':
                        'Only PDF, JPG, JPEG, '
                        'and PNG files are allowed.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        max_size = 5 * 1024 * 1024

        if uploaded_file.size > max_size:
            return Response(
                {
                    'error':
                        'File must not exceed 5 MB.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        submission, created = (
            ApplicantRequirementSubmission.objects
            .update_or_create(
                application=application,
                requirement=requirement,
                defaults={
                    'file': uploaded_file,
                    'review_status': (
                        ApplicantRequirementSubmission
                        .ReviewStatus.PENDING
                    ),
                    'remarks': '',
                    'reviewed_by': None,
                    'reviewed_at': None,
                },
            )
        )

        if (
            application.verification_status
            == ApplicantApplication.VerificationStatus.INCOMPLETE
        ):
            application.verification_status = (
                ApplicantApplication.VerificationStatus.NOT_SUBMITTED
            )
            application.remarks = ''
            application.save(
                update_fields=[
                    'verification_status',
                    'remarks',
                    'updated_at',
                ]
            )

        serializer = (
            ApplicantRequirementSubmissionSerializer(
                submission
            )
        )

        return Response(
            {
                'message':
                    'Requirement uploaded successfully.',
                'submission': serializer.data,
            },
            status=(
                status.HTTP_200_OK
                if not created
                else status.HTTP_201_CREATED
            ),
        )

# =========================================================
# APPLICANT SUBMIT REQUIREMENTS FOR VERIFICATION
# =========================================================

class ApplicantSubmitRequirementsView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def post(
        self,
        request
    ):
        user = request.user

        if (
            user.role
            != User.Role.APPLICANT
        ):
            return Response(
                {
                    'error':
                        'Only applicants can '
                        'submit requirements.'
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        intake_id = request.data.get('intake_id')

        if not intake_id:
            return Response(
                {'error': 'Admission intake is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            application = (
                ApplicantApplication.objects
                .select_related('intake')
                .get(
                    applicant=user,
                    intake_id=intake_id,
                )
            )
        except ApplicantApplication.DoesNotExist:
            return Response(
                {
                    'error':
                        'You must apply to this '
                        'admission intake first.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        if (
            application.verification_status
            == ApplicantApplication.VerificationStatus.FOR_VERIFICATION
        ):
            return Response(
                {
                    'error':
                        'Your requirements are '
                        'already for verification.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if (
            application.verification_status
            == ApplicantApplication.VerificationStatus.VERIFIED
        ):
            return Response(
                {'error': 'Your application is already verified.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if application.intake is None:
            return Response(
                {
                    'error':
                        'This application is not linked '
                        'to an admission intake.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        required_requirements = (
            application.intake.requirements
            .filter(
                is_active=True,
                is_required=True,
            )
        )

        missing_requirements = []

        for requirement in required_requirements:
            has_submission = (
                ApplicantRequirementSubmission.objects
                .filter(
                    application=application,
                    requirement=requirement,
                )
                .exclude(file='')
                .exists()
            )

            if not has_submission:
                missing_requirements.append(
                    requirement.name
                )

        if missing_requirements:
            return Response(
                {
                    'error':
                        'Please upload all required documents '
                        'before submitting.',
                    'missing_requirements': missing_requirements,
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        application.verification_status = (
            ApplicantApplication.VerificationStatus.FOR_VERIFICATION
        )
        application.submitted_at = timezone.now()
        application.remarks = ''
        application.save(
            update_fields=[
                'verification_status',
                'submitted_at',
                'remarks',
                'updated_at',
            ]
        )

        serializer = (
            ApplicantApplicationSerializer(
                application
            )
        )

        return Response(
            {
                'message':
                    'Requirements submitted successfully '
                    'and are now for verification.',
                'application': serializer.data,
            },
            status=status.HTTP_200_OK,
        )

# =========================================================
# OSAS / ADMIN - ADMISSION REQUIREMENT MANAGEMENT
# =========================================================

class AdmissionRequirementManageListView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionRequirementSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        user = self.request.user

        if user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            return (
                AdmissionRequirement.objects.none()
            )

        return (
            AdmissionRequirement.objects
            .all()
            .order_by('id')
        )

    def perform_create(
        self,
        serializer
    ):
        if self.request.user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            raise PermissionDenied(
                'Only Admin or OSAS can '
                'create admission requirements.'
            )

        serializer.save()


class AdmissionRequirementManageDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionRequirementSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        user = self.request.user

        if user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            return (
                AdmissionRequirement.objects.none()
            )

        return (
            AdmissionRequirement.objects
            .all()
        )

    def perform_update(
        self,
        serializer
    ):
        if self.request.user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            raise PermissionDenied(
                'Only Admin or OSAS can '
                'update admission requirements.'
            )

        serializer.save()

    def perform_destroy(
        self,
        instance
    ):
        if self.request.user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            raise PermissionDenied(
                'Only Admin or OSAS can '
                'delete admission requirements.'
            )

        instance.delete()

# =========================================================
# OSAS / ADMIN - APPLICANT VERIFICATION LIST
# =========================================================

class ApplicantVerificationListView(
    generics.ListAPIView
):
    serializer_class = (
        ApplicantApplicationSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated
    ]

    def get_queryset(self):
        user = self.request.user

        if user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            return (
                ApplicantApplication.objects.none()
            )

        queryset = (
            ApplicantApplication.objects
            .select_related(
                'applicant',
                'verified_by',
                'intake',
            )
            .prefetch_related(
                'requirement_submissions',
                'requirement_submissions__requirement',
            )
            .all()
        )

        intake_id = (
            self.request.query_params.get(
                'intake_id'
            )
        )

        if intake_id:
            queryset = queryset.filter(
                intake_id=intake_id
            )

        return queryset.order_by(
            '-submitted_at',
            '-created_at',
        )

# =========================================================
# OSAS / ADMIN - REVIEW SINGLE REQUIREMENT
# =========================================================

class ApplicantRequirementReviewView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def patch(
        self,
        request,
        submission_id,
    ):
        user = request.user

        if user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            return Response(
                {
                    'error':
                        'Only Admin or OSAS can '
                        'review requirements.'
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        try:
            submission = (
                ApplicantRequirementSubmission.objects
                .select_related(
                    'application',
                    'application__intake',
                    'requirement',
                )
                .get(id=submission_id)
            )
        except ApplicantRequirementSubmission.DoesNotExist:
            return Response(
                {
                    'error':
                        'Requirement submission not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        review_status = request.data.get('review_status')
        remarks = request.data.get('remarks', '')

        allowed_statuses = [
            ApplicantRequirementSubmission.ReviewStatus.VALID,
            ApplicantRequirementSubmission.ReviewStatus.INVALID,
        ]

        if review_status not in allowed_statuses:
            return Response(
                {
                    'error':
                        'review_status must be VALID or INVALID.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        submission.review_status = review_status
        submission.remarks = remarks
        submission.reviewed_by = user
        submission.reviewed_at = timezone.now()
        submission.save(
            update_fields=[
                'review_status',
                'remarks',
                'reviewed_by',
                'reviewed_at',
            ]
        )

        serializer = (
            ApplicantRequirementSubmissionSerializer(
                submission
            )
        )

        return Response(
            {
                'message':
                    'Requirement reviewed successfully.',
                'submission': serializer.data,
            }
        )

# =========================================================
# OSAS / ADMIN - FINAL APPLICATION VERIFICATION
# =========================================================

class ApplicantApplicationVerifyView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def patch(
        self,
        request,
        application_id,
    ):
        user = request.user

        if user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            return Response(
                {
                    'error':
                        'Only Admin or OSAS can '
                        'verify applicants.'
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        try:
            application = (
                ApplicantApplication.objects
                .select_related(
                    'applicant',
                    'intake',
                )
                .get(id=application_id)
            )
        except ApplicantApplication.DoesNotExist:
            return Response(
                {
                    'error':
                        'Applicant application not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        if application.intake is None:
            return Response(
                {
                    'error':
                        'This application is not linked '
                        'to an admission intake.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if (
            application.verification_status
            != ApplicantApplication.VerificationStatus.FOR_VERIFICATION
        ):
            return Response(
                {
                    'error':
                        'This application is not currently '
                        'for verification.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        required_requirements = (
            application.intake.requirements
            .filter(
                is_active=True,
                is_required=True,
            )
        )

        for requirement in required_requirements:
            try:
                submission = (
                    ApplicantRequirementSubmission.objects
                    .get(
                        application=application,
                        requirement=requirement,
                    )
                )
            except ApplicantRequirementSubmission.DoesNotExist:
                return Response(
                    {
                        'error':
                            'Applicant has missing '
                            'required documents.'
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            if (
                submission.review_status
                != ApplicantRequirementSubmission.ReviewStatus.VALID
            ):
                return Response(
                    {
                        'error':
                            'All required documents must be '
                            'marked VALID before verification.'
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

        application.verification_status = (
            ApplicantApplication.VerificationStatus.VERIFIED
        )
        application.verified_by = user
        application.verified_at = timezone.now()
        application.remarks = request.data.get('remarks', '')
        application.save(
            update_fields=[
                'verification_status',
                'verified_by',
                'verified_at',
                'remarks',
                'updated_at',
            ]
        )

        serializer = (
            ApplicantApplicationSerializer(
                application
            )
        )

        return Response(
            {
                'message':
                    'Applicant verified successfully.',
                'application': serializer.data,
            }
        )

# =========================================================
# OSAS / ADMIN - MARK APPLICATION INCOMPLETE
# =========================================================

class ApplicantApplicationIncompleteView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated
    ]

    def patch(
        self,
        request,
        application_id,
    ):
        user = request.user

        if user.role not in [
            User.Role.ADMIN,
            User.Role.OSAS,
        ]:
            return Response(
                {
                    'error':
                        'Only Admin or OSAS can '
                        'update applicant status.'
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        try:
            application = (
                ApplicantApplication.objects
                .select_related('intake')
                .get(id=application_id)
            )
        except ApplicantApplication.DoesNotExist:
            return Response(
                {
                    'error':
                        'Applicant application not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        application.verification_status = (
            ApplicantApplication.VerificationStatus.INCOMPLETE
        )
        application.remarks = request.data.get('remarks', '')
        application.verified_by = None
        application.verified_at = None
        application.save(
            update_fields=[
                'verification_status',
                'remarks',
                'verified_by',
                'verified_at',
                'updated_at',
            ]
        )

        serializer = (
            ApplicantApplicationSerializer(
                application
            )
        )

        return Response(
            {
                'message':
                    'Application marked as incomplete.',
                'application': serializer.data,
            }
        )
