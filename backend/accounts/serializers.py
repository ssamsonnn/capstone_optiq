from django.urls import reverse

from rest_framework import serializers
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError

from .models import (
    User,
    Department,
    ApplicantApplication,
    ApplicantProfile,
    AdmissionRequirement,
    ApplicantRequirementSubmission,
    ActivityLog,
)

from subjects.models import (
    Subject,
    Enrollment,
)


# =========================================================
# APPLICANT PROFILE
# =========================================================

class ApplicantProfileSerializer(
    serializers.ModelSerializer
):
    sex_label = serializers.CharField(
        source='get_sex_display',
        read_only=True,
    )

    civil_status_label = serializers.CharField(
        source='get_civil_status_display',
        read_only=True,
    )

    applicant_type_label = serializers.CharField(
        source='get_applicant_type_display',
        read_only=True,
    )

    class Meta:
        model = ApplicantProfile

        fields = [
            'middle_name',
            'suffix',
            'birth_date',
            'birth_place',
            'sex',
            'sex_label',
            'civil_status',
            'civil_status_label',
            'nationality',
            'mobile_number',
            'address_line',
            'barangay',
            'city_municipality',
            'province',
            'postal_code',
            'applicant_type',
            'applicant_type_label',
            'lrn',
            'last_school_attended',
            'last_school_address',
            'year_graduated',
            'guardian_name',
            'guardian_relationship',
            'guardian_contact_number',
            'guardian_email',
            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'sex_label',
            'civil_status_label',
            'applicant_type_label',
            'created_at',
            'updated_at',
        ]


# =========================================================
# REGISTER
# =========================================================

class _PasswordPolicyMixin:
    def validate(self, attrs):
        attrs = super().validate(attrs)
        password = attrs.get('password')
        if password is not None:
            identity = {field: attrs[field] for field in
                        ('username', 'first_name', 'last_name', 'email') if field in attrs}
            if not identity.get('username') and identity.get('email'):
                identity['username'] = identity['email'].split('@')[0]
            try:
                validate_password(password, User(**identity))
            except DjangoValidationError as exc:
                raise serializers.ValidationError({'password': exc.messages})
        return attrs


class UserRegisterSerializer(
    _PasswordPolicyMixin, serializers.ModelSerializer
):
    middle_name = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        max_length=100,
    )

    suffix = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        max_length=30,
    )

    birth_date = serializers.DateField(
        write_only=True,
        required=True,
    )

    birth_place = serializers.CharField(
        write_only=True,
        required=True,
        max_length=150,
    )

    sex = serializers.ChoiceField(
        write_only=True,
        required=True,
        choices=ApplicantProfile.Sex.choices,
    )

    civil_status = serializers.ChoiceField(
        write_only=True,
        required=True,
        choices=ApplicantProfile.CivilStatus.choices,
    )

    nationality = serializers.CharField(
        write_only=True,
        required=True,
        max_length=80,
    )

    mobile_number = serializers.CharField(
        write_only=True,
        required=True,
        max_length=30,
    )

    address_line = serializers.CharField(
        write_only=True,
        required=True,
        max_length=200,
    )

    barangay = serializers.CharField(
        write_only=True,
        required=True,
        max_length=100,
    )

    city_municipality = serializers.CharField(
        write_only=True,
        required=True,
        max_length=100,
    )

    province = serializers.CharField(
        write_only=True,
        required=True,
        max_length=100,
    )

    postal_code = serializers.CharField(
        write_only=True,
        required=True,
        max_length=20,
    )

    applicant_type = serializers.ChoiceField(
        write_only=True,
        required=True,
        choices=ApplicantProfile.ApplicantType.choices,
    )

    lrn = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        max_length=30,
    )

    last_school_attended = serializers.CharField(
        write_only=True,
        required=True,
        max_length=200,
    )

    last_school_address = serializers.CharField(
        write_only=True,
        required=False,
        allow_blank=True,
        max_length=250,
    )

    year_graduated = serializers.CharField(
        write_only=True,
        required=True,
        max_length=20,
    )

    guardian_name = serializers.CharField(
        write_only=True,
        required=True,
        max_length=150,
    )

    guardian_relationship = serializers.CharField(
        write_only=True,
        required=True,
        max_length=80,
    )

    guardian_contact_number = serializers.CharField(
        write_only=True,
        required=True,
        max_length=30,
    )

    guardian_email = serializers.EmailField(
        write_only=True,
        required=False,
        allow_blank=True,
    )

    applicant_profile = serializers.SerializerMethodField()

    class Meta:
        model = User

        fields = [
            'id',
            'username',
            'first_name',
            'last_name',
            'email',
            'password',

            'middle_name',
            'suffix',
            'birth_date',
            'birth_place',
            'sex',
            'civil_status',
            'nationality',

            'mobile_number',
            'address_line',
            'barangay',
            'city_municipality',
            'province',
            'postal_code',

            'applicant_type',
            'lrn',
            'last_school_attended',
            'last_school_address',
            'year_graduated',

            'guardian_name',
            'guardian_relationship',
            'guardian_contact_number',
            'guardian_email',

            'applicant_profile',
        ]

        read_only_fields = [
            'id',
            'applicant_profile',
        ]

        extra_kwargs = {
            'password': {
                'write_only': True
            },
            'first_name': {
                'required': True,
                'allow_blank': False,
            },
            'last_name': {
                'required': True,
                'allow_blank': False,
            },
            'email': {
                'required': True,
                'allow_blank': False,
            },
        }

    def validate_email(
        self,
        value
    ):
        normalized = (
            value.strip().lower()
        )

        if User.objects.filter(
            email__iexact=normalized
        ).exists():
            raise serializers.ValidationError(
                'An account with this personal email already exists.'
            )

        return normalized

    def validate_username(
        self,
        value
    ):
        normalized = (
            value.strip()
        )

        if len(normalized) < 4:
            raise serializers.ValidationError(
                'Username must be at least 4 characters.'
            )

        return normalized

    def get_applicant_profile(
        self,
        obj
    ):
        try:
            profile = obj.applicant_profile
        except ApplicantProfile.DoesNotExist:
            return None

        return ApplicantProfileSerializer(
            profile
        ).data

    def create(
        self,
        validated_data
    ):
        profile_field_names = [
            'middle_name',
            'suffix',
            'birth_date',
            'birth_place',
            'sex',
            'civil_status',
            'nationality',
            'mobile_number',
            'address_line',
            'barangay',
            'city_municipality',
            'province',
            'postal_code',
            'applicant_type',
            'lrn',
            'last_school_attended',
            'last_school_address',
            'year_graduated',
            'guardian_name',
            'guardian_relationship',
            'guardian_contact_number',
            'guardian_email',
        ]

        profile_data = {
            field_name:
                validated_data.pop(
                    field_name,
                    ''
                )
            for field_name
            in profile_field_names
        }

        password = (
            validated_data.pop(
                'password'
            )
        )

        user = User.objects.create_user(
            password=password,
            role=User.Role.APPLICANT,
            **validated_data,
        )

        ApplicantProfile.objects.create(
            user=user,
            **profile_data,
        )

        return user


# =========================================================
# USER
# =========================================================

class UserSerializer(
    serializers.ModelSerializer
):
    has_profile_photo = serializers.SerializerMethodField()

    def get_has_profile_photo(self, obj):
        return bool(obj.profile_photo)

    department_name = (
        serializers.CharField(
            source='department.name',
            read_only=True
        )
    )

    department_code = (
        serializers.CharField(
            source='department.code',
            read_only=True
        )
    )

    applicant_profile = (
        ApplicantProfileSerializer(
            read_only=True
        )
    )

    class Meta:
        model = User

        fields = [
            'id',
            'username',
            'first_name',
            'last_name',
            'email',
            'recovery_email',
            'has_profile_photo',
            'student_number',
            'school_email',
            'role',

            'department',
            'department_name',
            'department_code',

            'applicant_profile',

            'is_active',
        ]

        read_only_fields = [
            'id',
            'student_number',
            'school_email',
            'applicant_profile',
        ]

    def validate_recovery_email(self, value):
        value = value.strip()
        if not value:
            raise serializers.ValidationError('Recovery email is required.')
        return value



# =========================================================
# ADMIN ACTIVITY LOG
# =========================================================

class ActivityLogSerializer(
    serializers.ModelSerializer
):
    actor_username = serializers.CharField(
        source='actor.username',
        read_only=True,
        allow_null=True,
    )

    actor_name = serializers.SerializerMethodField()

    action_label = serializers.CharField(
        source='get_action_type_display',
        read_only=True,
    )

    class Meta:
        model = ActivityLog

        fields = [
            'id',
            'actor',
            'actor_username',
            'actor_name',
            'action_type',
            'action_label',
            'target_type',
            'target_id',
            'target_name',
            'description',
            'metadata',
            'created_at',
        ]

        read_only_fields = fields

    def get_actor_name(
        self,
        obj
    ):
        if obj.actor is None:
            return 'System'

        first_name = (
            obj.actor.first_name or ''
        ).strip()

        last_name = (
            obj.actor.last_name or ''
        ).strip()

        full_name = (
            f'{first_name} {last_name}'
        ).strip()

        if full_name:
            return full_name

        if obj.actor.email:
            return obj.actor.email

        return obj.actor.username


# =========================================================
# ADMIN CREATE USER
# =========================================================

class AdminUserCreateSerializer(
    _PasswordPolicyMixin, serializers.ModelSerializer
):
    class Meta:
        model = User

        fields = [
            'id',
            'username',
            'first_name',
            'last_name',
            'email',
            'password',
            'role',
            'department',
            'is_active',
        ]

        extra_kwargs = {
            'password': {
                'write_only': True
            },
            'username': {
                'required': False
            },
        }

    def validate_role(
        self,
        value
    ):
        valid_roles = [
            User.Role.ADMIN,
            User.Role.OSAS,
            User.Role.DEPT_HEAD,
            User.Role.INSTRUCTOR,
            User.Role.STUDENT,
            User.Role.APPLICANT,
        ]

        if value not in valid_roles:
            raise serializers.ValidationError(
                'Invalid user role.'
            )

        return value

    def validate(
        self,
        attrs
    ):
        attrs = super().validate(attrs)
        role = attrs.get(
            'role'
        )

        department = attrs.get(
            'department'
        )

        required_roles = [
            User.Role.DEPT_HEAD,
            User.Role.INSTRUCTOR,
            User.Role.STUDENT,
        ]

        if (
            role in required_roles
            and department is None
        ):
            raise serializers.ValidationError({
                'department':
                    'A department is required '
                    'for this role.'
            })

        return attrs

    def create(
        self,
        validated_data
    ):
        if not validated_data.get(
            'username'
        ):
            email = validated_data.get(
                'email',
                ''
            )

            if email:
                validated_data[
                    'username'
                ] = email.split('@')[0]

        password = validated_data.pop(
            'password'
        )

        user = User.objects.create_user(
            password=password,
            **validated_data
        )

        return user


# =========================================================
# SUBJECT
# =========================================================

class SubjectSerializer(
    serializers.ModelSerializer
):
    instructor_username = (
        serializers.CharField(
            source='instructor.username',
            read_only=True
        )
    )

    instructor_email = (
        serializers.CharField(
            source='instructor.email',
            read_only=True
        )
    )

    instructor_name = (
        serializers.SerializerMethodField()
    )

    department_name = (
        serializers.CharField(
            source='department.name',
            read_only=True
        )
    )

    department_code = (
        serializers.CharField(
            source='department.code',
            read_only=True
        )
    )

    enrolled_students = (
        serializers.SerializerMethodField()
    )

    class Meta:
        model = Subject

        fields = [
            'id',
            'code',
            'name',

            'department',
            'department_name',
            'department_code',

            'instructor',
            'instructor_username',
            'instructor_email',
            'instructor_name',

            'schedule',
            'invitation_code',
            'is_active',

            'enrolled_students',

            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'id',
            'department',
            'department_name',
            'department_code',
            'invitation_code',
            'enrolled_students',
            'created_at',
            'updated_at',
        ]

    def get_instructor_name(
        self,
        obj
    ):
        if not obj.instructor:
            return ''

        first_name = (
            obj.instructor.first_name
            or ''
        ).strip()

        last_name = (
            obj.instructor.last_name
            or ''
        ).strip()

        full_name = (
            f'{first_name} '
            f'{last_name}'
        ).strip()

        if full_name:
            return full_name

        return obj.instructor.username

    def get_enrolled_students(
        self,
        obj
    ):
        return (
            obj.enrollments.count()
        )

    def validate_code(
        self,
        value
    ):
        return (
            value
            .strip()
            .upper()
        )

    def validate_instructor(
        self,
        value
    ):
        if value is None:
            raise serializers.ValidationError(
                'An instructor is required.'
            )

        if (
            value.role
            != User.Role.INSTRUCTOR
        ):
            raise serializers.ValidationError(
                'Selected user is not '
                'an instructor.'
            )

        if not value.is_active:
            raise serializers.ValidationError(
                'Selected instructor '
                'account is inactive.'
            )

        request = self.context.get(
            'request'
        )

        if (
            request
            and request.user.is_authenticated
            and request.user.role
            == User.Role.DEPT_HEAD
        ):
            if (
                request.user.department_id
                is None
            ):
                raise serializers.ValidationError(
                    'Your Department Head '
                    'account has no department.'
                )

            if (
                value.department_id
                !=
                request.user.department_id
            ):
                raise serializers.ValidationError(
                    'You can only assign '
                    'instructors from your '
                    'own department.'
                )

        return value


# =========================================================
# ENROLLMENT
# =========================================================

class EnrollmentSerializer(
    serializers.ModelSerializer
):
    subject = SubjectSerializer(
        read_only=True
    )

    class Meta:
        model = Enrollment

        fields = [
            'id',
            'student',
            'subject',
            'enrolled_at',
        ]

        read_only_fields = [
            'id',
            'student',
            'subject',
            'enrolled_at',
        ]


# =========================================================
# DEPARTMENT
# =========================================================

class DepartmentSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = Department

        fields = [
            'id',
            'name',
            'code',
        ]


# =========================================================
# ADMISSION REQUIREMENT
# =========================================================

class AdmissionRequirementSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = AdmissionRequirement

        fields = [
            'id',
            'name',
            'description',
            'is_required',
            'is_active',
        ]

        read_only_fields = [
            'id',
        ]


# =========================================================
# APPLICANT REQUIREMENT SUBMISSION
# =========================================================

class ApplicantRequirementSubmissionSerializer(
    serializers.ModelSerializer
):
    file = serializers.SerializerMethodField()
    file_name = serializers.SerializerMethodField()

    def get_file(self, obj):
        # The client must authenticate here before obtaining a download ticket.
        return reverse('requirement-document-link', args=[obj.pk]) if obj.file else None

    def get_file_name(self, obj):
        return obj.file.name.rsplit('/', 1)[-1] if obj.file else ''

    requirement_name = serializers.CharField(
        source='requirement.name',
        read_only=True
    )

    class Meta:
        model = ApplicantRequirementSubmission

        fields = [
            'id',
            'requirement',
            'requirement_name',
            'file',
            'file_name',
            'review_status',
            'remarks',
            'submitted_at',
            'reviewed_at',
        ]

        read_only_fields = [
            'id',
            'review_status',
            'remarks',
            'submitted_at',
            'reviewed_at',
        ]


# =========================================================
# APPLICANT APPLICATION
# =========================================================

class ApplicantApplicationSerializer(
    serializers.ModelSerializer
):
    username = serializers.CharField(
        source='applicant.username',
        read_only=True
    )

    email = serializers.CharField(
        source='applicant.email',
        read_only=True
    )

    first_name = serializers.CharField(
        source='applicant.first_name',
        read_only=True
    )

    last_name = serializers.CharField(
        source='applicant.last_name',
        read_only=True
    )

    applicant_profile = (
        ApplicantProfileSerializer(
            source='applicant.applicant_profile',
            read_only=True,
        )
    )

    intake_title = serializers.CharField(
        source='intake.title',
        read_only=True
    )

    school_year = serializers.CharField(
        source='intake.school_year',
        read_only=True
    )

    program_code = serializers.CharField(
        source='program.code',
        read_only=True,
        allow_null=True,
    )

    program_name = serializers.CharField(
        source='program.name',
        read_only=True,
        allow_null=True,
    )

    program_department_name = serializers.CharField(
        source='program.department.name',
        read_only=True,
        allow_null=True,
    )

    program_department_code = serializers.CharField(
        source='program.department.code',
        read_only=True,
        allow_null=True,
    )

    requirements = (
        ApplicantRequirementSubmissionSerializer(
            source='requirement_submissions',
            many=True,
            read_only=True
        )
    )

    class Meta:
        model = ApplicantApplication

        fields = [
            'id',

            'applicant',
            'username',
            'email',
            'first_name',
            'last_name',
            'applicant_profile',

            'intake',
            'intake_title',
            'school_year',

            'program',
            'program_code',
            'program_name',
            'program_department_name',
            'program_department_code',

            'verification_status',
            'remarks',
            'submitted_at',
            'verified_at',

            'requirements',
        ]

        read_only_fields = [
            'id',

            'applicant',
            'username',
            'email',
            'first_name',
            'last_name',
            'applicant_profile',

            'intake',
            'intake_title',
            'school_year',

            'program',
            'program_code',
            'program_name',
            'program_department_name',
            'program_department_code',

            'verification_status',
            'remarks',
            'submitted_at',
            'verified_at',

            'requirements',
        ]
