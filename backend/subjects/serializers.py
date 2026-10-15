from rest_framework import serializers

from .models import (
    Subject,
    Enrollment,
    SubjectInvitation,
)


# =========================================================
# SUBJECT
# =========================================================

class SubjectSerializer(
    serializers.ModelSerializer
):
    instructor_name = (
        serializers.SerializerMethodField()
    )

    department_name = (
        serializers.CharField(
            source='department.name',
            read_only=True,
        )
    )

    department_code = (
        serializers.CharField(
            source='department.code',
            read_only=True,
        )
    )

    enrolled_students = (
        serializers.SerializerMethodField()
    )

    invitation_code_valid = (
        serializers.SerializerMethodField()
    )

    invitation_code_expired = (
        serializers.SerializerMethodField()
    )

    schedule_days = serializers.ListField(
        child=serializers.CharField(),
        required=False,
        allow_empty=True,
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
            'instructor_name',

            'created_by',

            # Legacy/display schedule string.
            'schedule',

            # Structured schedule used by the
            # Instructor weekly dashboard.
            'schedule_days',
            'schedule_start_time',
            'schedule_end_time',

            'invitation_code',
            'invitation_code_expires_at',
            'invitation_code_valid',
            'invitation_code_expired',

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

            'created_by',

            'invitation_code',
            'invitation_code_expires_at',
            'invitation_code_valid',
            'invitation_code_expired',

            'instructor_name',
            'enrolled_students',

            'created_at',
            'updated_at',
        ]


    def get_instructor_name(
        self,
        obj,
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
        obj,
    ):
        return (
            obj.enrollments.count()
        )


    def get_invitation_code_valid(
        self,
        obj,
    ):
        return (
            obj.invitation_code_is_valid
        )


    def get_invitation_code_expired(
        self,
        obj,
    ):
        return (
            obj.invitation_code_is_expired
        )


    def validate_instructor(
        self,
        value,
    ):
        if value is None:
            return value

        if value.role != 'INSTRUCTOR':
            raise serializers.ValidationError(
                'Selected account must '
                'be an instructor.'
            )

        if not value.is_active:
            raise serializers.ValidationError(
                'Selected instructor '
                'is inactive.'
            )

        request = (
            self.context.get(
                'request'
            )
        )

        if (
            request
            and
            request.user.is_authenticated
            and
            request.user.role == 'DEPT_HEAD'
        ):
            if (
                request.user.department_id
                is None
            ):
                raise serializers.ValidationError(
                    'Your Department Head '
                    'account has no '
                    'department assigned.'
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


    def validate_schedule_days(
        self,
        value,
    ):
        allowed = [
            'MON',
            'TUE',
            'WED',
            'THU',
            'FRI',
            'SAT',
            'SUN',
        ]

        selected = {
            str(day).strip().upper()
            for day in value
        }

        invalid = [
            day
            for day in selected
            if day not in allowed
        ]

        if invalid:
            raise serializers.ValidationError(
                'Invalid schedule day.'
            )

        return [
            day
            for day in allowed
            if day in selected
        ]


    def validate(
        self,
        attrs,
    ):
        instance = self.instance

        days = attrs.get(
            'schedule_days',
            (
                instance.schedule_days
                if instance is not None
                else []
            ),
        )

        start_time = attrs.get(
            'schedule_start_time',
            (
                instance.schedule_start_time
                if instance is not None
                else None
            ),
        )

        end_time = attrs.get(
            'schedule_end_time',
            (
                instance.schedule_end_time
                if instance is not None
                else None
            ),
        )

        structured_schedule_requested = (
            'schedule_days' in attrs
            or
            'schedule_start_time' in attrs
            or
            'schedule_end_time' in attrs
        )

        if structured_schedule_requested:
            if not days:
                raise serializers.ValidationError({
                    'schedule_days':
                        'Select at least one '
                        'schedule day.'
                })

            if start_time is None:
                raise serializers.ValidationError({
                    'schedule_start_time':
                        'Start time is required.'
                })

            if end_time is None:
                raise serializers.ValidationError({
                    'schedule_end_time':
                        'End time is required.'
                })

            if end_time <= start_time:
                raise serializers.ValidationError({
                    'schedule_end_time':
                        'End time must be '
                        'later than start time.'
                })

        return attrs


# =========================================================
# ENROLLMENT
# =========================================================

class EnrollmentSerializer(
    serializers.ModelSerializer
):
    subject = (
        SubjectSerializer(
            read_only=True,
        )
    )

    student_id = (
        serializers.IntegerField(
            source='student.id',
            read_only=True,
        )
    )

    student_username = (
        serializers.CharField(
            source='student.username',
            read_only=True,
        )
    )

    student_first_name = (
        serializers.CharField(
            source='student.first_name',
            read_only=True,
        )
    )

    student_last_name = (
        serializers.CharField(
            source='student.last_name',
            read_only=True,
        )
    )

    student_email = (
        serializers.CharField(
            source='student.email',
            read_only=True,
        )
    )

    student_number = (
        serializers.CharField(
            source='student.student_number',
            read_only=True,
            allow_null=True,
        )
    )

    school_email = (
        serializers.CharField(
            source='student.school_email',
            read_only=True,
            allow_null=True,
        )
    )


    class Meta:
        model = Enrollment

        fields = [
            'id',

            'student_id',
            'student_username',
            'student_first_name',
            'student_last_name',
            'student_email',
            'student_number',
            'school_email',

            'subject',

            'enrolled_at',
        ]

        read_only_fields = [
            'id',

            'student_id',
            'student_username',
            'student_first_name',
            'student_last_name',
            'student_email',
            'student_number',
            'school_email',

            'subject',

            'enrolled_at',
        ]


# =========================================================
# SUBJECT INVITATION
# =========================================================

class SubjectInvitationSerializer(
    serializers.ModelSerializer
):
    subject_code = (
        serializers.CharField(
            source='subject.code',
            read_only=True,
        )
    )

    subject_name = (
        serializers.CharField(
            source='subject.name',
            read_only=True,
        )
    )

    student_username = (
        serializers.CharField(
            source='student.username',
            read_only=True,
        )
    )

    invited_by_username = (
        serializers.CharField(
            source='invited_by.username',
            read_only=True,
        )
    )


    class Meta:
        model = SubjectInvitation

        fields = [
            'id',

            'subject',
            'subject_code',
            'subject_name',

            'student',
            'student_username',

            'invited_by',
            'invited_by_username',

            'status',

            'created_at',
            'responded_at',
        ]

        read_only_fields = [
            'id',

            'subject',
            'subject_code',
            'subject_name',

            'student',
            'student_username',

            'invited_by',
            'invited_by_username',

            'status',

            'created_at',
            'responded_at',
        ]
