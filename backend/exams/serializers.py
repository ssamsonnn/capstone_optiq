from rest_framework import serializers

from subjects.models import Enrollment

from .models import (
    # Admission
    SchoolBranding,
    AdmissionIntake,
    AdmissionExam,
    AdmissionExamSchedule,
    AdmissionExamBooking,
    Question,
    AdmissionResult,
    AdmissionExamSection,
    AdmissionResultAnswer,
    AdmissionProgramMaster,
    AdmissionProgram,
    AdmissionProgramQualificationCriterion,


    # Academic
    AcademicTest,
    AcademicBloomBlueprint,
    AcademicQuestionBankItem,
    AcademicQuestion,
    AcademicTestSchedule,
    AcademicTestParticipant,
    AcademicResult,
    AcademicResultAnswer,
    AcademicTestSection,
)
from accounts.models import ApplicantApplication
from .bloom_classifier import classify_bloom_question


# =========================================================
# =========================================================
# ADMISSION
# =========================================================
# =========================================================



# =========================================================
# SCHOOL / INSTITUTION BRANDING
# =========================================================

class SchoolBrandingSerializer(serializers.ModelSerializer):
    logo_url = serializers.SerializerMethodField()

    class Meta:
        model = SchoolBranding
        fields = [
            'id',
            'school_name',
            'campus_name',
            'academic_year',
            'accent_color',
            'footer_text',
            'logo',
            'logo_url',
            'updated_at',
        ]
        read_only_fields = [
            'id',
            'logo_url',
            'updated_at',
        ]
        extra_kwargs = {
            'logo': {'write_only': True, 'required': False},
        }

    def get_logo_url(self, obj):
        if not obj.logo:
            return None

        request = self.context.get('request')
        try:
            url = obj.logo.url
        except Exception:
            return None

        if request is not None:
            return request.build_absolute_uri(url)
        return url

    def validate_school_name(self, value):
        value = str(value or '').strip()
        if not value:
            raise serializers.ValidationError('School name is required.')
        return value

    def validate_accent_color(self, value):
        value = str(value or '').strip().upper()
        if len(value) != 7 or not value.startswith('#'):
            raise serializers.ValidationError(
                'Accent color must use #RRGGBB format.'
            )

        try:
            int(value[1:], 16)
        except ValueError:
            raise serializers.ValidationError(
                'Accent color must use #RRGGBB format.'
            )

        return value

    def validate_logo(self, value):
        if value is None:
            return value

        if value.size > 2 * 1024 * 1024:
            raise serializers.ValidationError(
                'Logo must not exceed 2 MB.'
            )

        content_type = getattr(value, 'content_type', '') or ''
        allowed = {
            'image/png',
            'image/jpeg',
        }
        if content_type and content_type.lower() not in allowed:
            raise serializers.ValidationError(
                'Logo must be a PNG, JPG, or JPEG image.'
            )

        return value

# =========================================================
# ADMISSION INTAKE
# =========================================================

class AdmissionIntakeSerializer(
    serializers.ModelSerializer
):
    created_by_username = serializers.CharField(
        source='created_by.username',
        read_only=True,
    )

    requirement_names = serializers.SerializerMethodField()

    class Meta:
        model = AdmissionIntake

        fields = [
            'id',

            'title',
            'school_year',
            'description',

            'application_start',
            'application_end',

            'requirements',
            'requirement_names',

            'created_by',
            'created_by_username',

            'is_published',
            'is_active',

            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'id',
            'created_by',
            'created_by_username',
            'requirement_names',
            'created_at',
            'updated_at',
        ]

    def get_requirement_names(
        self,
        obj,
    ):
        return [
            requirement.name
            for requirement
            in obj.requirements.all()
        ]

    def validate(
        self,
        attrs,
    ):
        application_start = attrs.get(
            'application_start',
            getattr(
                self.instance,
                'application_start',
                None,
            ),
        )

        application_end = attrs.get(
            'application_end',
            getattr(
                self.instance,
                'application_end',
                None,
            ),
        )

        if (
            application_start
            and application_end
            and application_end < application_start
        ):
            raise serializers.ValidationError({
                'application_end':
                    'Application end date cannot be earlier '
                    'than application start date.'
            })

        return attrs

# =========================================================
# ADMISSION PROGRAM MASTER
# =========================================================

class AdmissionProgramMasterSerializer(
    serializers.ModelSerializer
):
    department_name = serializers.CharField(
        source='department.name',
        read_only=True,
    )

    department_code = serializers.CharField(
        source='department.code',
        read_only=True,
    )

    display_name = serializers.SerializerMethodField()

    class Meta:
        model = AdmissionProgramMaster

        fields = [
            'id',
            'name',
            'code',
            'display_name',
            'department',
            'department_name',
            'department_code',
            'description',
            'is_active',
            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'id',
            'display_name',
            'department_name',
            'department_code',
            'created_at',
            'updated_at',
        ]

    def get_display_name(
        self,
        obj,
    ):
        return (
            f'{obj.name} '
            f'({obj.code})'
        )

    def validate_code(
        self,
        value,
    ):
        value = value.strip().upper()

        queryset = AdmissionProgramMaster.objects.filter(
            code__iexact=value,
        )

        if self.instance is not None:
            queryset = queryset.exclude(
                pk=self.instance.pk,
            )

        if queryset.exists():
            raise serializers.ValidationError(
                'A master program with this code already exists.'
            )

        return value

    def validate_name(
        self,
        value,
    ):
        value = value.strip()

        if not value:
            raise serializers.ValidationError(
                'Program name is required.'
            )

        return value


# =========================================================
# ADMISSION PROGRAM
# =========================================================

class AdmissionProgramSerializer(
    serializers.ModelSerializer
):
    department_name = serializers.CharField(
        source='department.name',
        read_only=True,
    )

    department_code = serializers.CharField(
        source='department.code',
        read_only=True,
    )

    master_program_display_name = serializers.CharField(
        source='master_program.__str__',
        read_only=True,
    )

    criteria_count = serializers.SerializerMethodField()

    class Meta:
        model = AdmissionProgram

        fields = [
            'id',
            'master_program',
            'master_program_display_name',
            'name',
            'code',
            'department',
            'department_name',
            'department_code',
            'description',
            'is_active',
            'required_stanine',
            'required_standardized_sections',
            'criteria_count',
            'created_at',
            'updated_at',
        ]

        read_only_fields = [
            'id',
            'master_program_display_name',
            'name',
            'code',
            'department',
            'department_name',
            'department_code',
            'required_stanine',
            'required_standardized_sections',
            'criteria_count',
            'created_at',
            'updated_at',
        ]

    def get_criteria_count(
        self,
        obj,
    ):
        return obj.qualification_criteria.count()

    def validate_master_program(
        self,
        value,
    ):
        if not value.is_active:
            raise serializers.ValidationError(
                'Selected program is not active in the master program list.'
            )

        queryset = AdmissionProgram.objects.filter(
            master_program=value,
        )

        if self.instance is not None:
            queryset = queryset.exclude(
                pk=self.instance.pk,
            )

        if queryset.exists():
            raise serializers.ValidationError(
                'This admission program has already been added.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        master_program = attrs.get(
            'master_program',
            getattr(
                self.instance,
                'master_program',
                None,
            ),
        )

        if master_program is None:
            raise serializers.ValidationError({
                'master_program':
                    'Please select a program from the master program list.'
            })

        return attrs

    def create(
        self,
        validated_data,
    ):
        master_program = validated_data[
            'master_program'
        ]

        validated_data['name'] = master_program.name
        validated_data['code'] = master_program.code
        validated_data['department'] = (
            master_program.department
        )

        if not validated_data.get(
            'description'
        ):
            validated_data['description'] = (
                master_program.description
            )

        return super().create(
            validated_data
        )

    def update(
        self,
        instance,
        validated_data,
    ):
        master_program = validated_data.get(
            'master_program',
            instance.master_program,
        )

        validated_data['name'] = master_program.name
        validated_data['code'] = master_program.code
        validated_data['department'] = (
            master_program.department
        )

        return super().update(
            instance,
            validated_data,
        )


# =========================================================
# ADMISSION PROGRAM QUALIFICATION CRITERION
# =========================================================

class AdmissionProgramQualificationCriterionSerializer(
    serializers.ModelSerializer
):
    program_code = serializers.CharField(
        source='program.code',
        read_only=True,
    )

    program_name = serializers.CharField(
        source='program.name',
        read_only=True,
    )

    section_title = serializers.CharField(
        source='section.title',
        read_only=True,
    )

    exam_id = serializers.IntegerField(
        source='section.exam.id',
        read_only=True,
    )

    exam_title = serializers.CharField(
        source='section.exam.title',
        read_only=True,
    )

    class Meta:
        model = AdmissionProgramQualificationCriterion

        fields = [
            'id',
            'program',
            'program_code',
            'program_name',
            'section',
            'section_title',
            'exam_id',
            'exam_title',
            'minimum_percentage',
            'is_required',
        ]

        read_only_fields = [
            'id',
            'program_code',
            'program_name',
            'section_title',
            'exam_id',
            'exam_title',
        ]

    def validate_minimum_percentage(
        self,
        value,
    ):
        if value < 0 or value > 100:
            raise serializers.ValidationError(
                'Minimum percentage must be between 0 and 100.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        program = attrs.get(
            'program',
            getattr(
                self.instance,
                'program',
                None,
            ),
        )

        section = attrs.get(
            'section',
            getattr(
                self.instance,
                'section',
                None,
            ),
        )

        if (
            program is not None
            and section is not None
        ):
            duplicate = (
                AdmissionProgramQualificationCriterion.objects
                .filter(
                    program=program,
                    section=section,
                )
            )

            if self.instance is not None:
                duplicate = duplicate.exclude(
                    pk=self.instance.pk,
                )

            if duplicate.exists():
                raise serializers.ValidationError({
                    'section':
                        'This admission program already has '
                        'a qualification criterion for this section.'
                })

        return attrs


# =========================================================
# ADMISSION EXAM
# =========================================================

class AdmissionExamSerializer(
    serializers.ModelSerializer
):
    intake_title = serializers.CharField(
        source='intake.title',
        read_only=True,
    )

    created_by_username = (
        serializers.CharField(
            source='created_by.username',
            read_only=True,
        )
    )

    question_count = (
        serializers.SerializerMethodField()
    )

    answer_key_count = serializers.SerializerMethodField()
    answer_key_section_count = serializers.SerializerMethodField()
    has_answer_key = serializers.SerializerMethodField()

    class Meta:
        model = AdmissionExam

        fields = [
            'id',
            'intake',
            'intake_title',

            'title',
            'description',
            'qualifying_score',

            'start_date',
            'end_date',

            'created_by',
            'created_by_username',

            'question_count',
            'answer_key_count',
            'answer_key_section_count',
            'has_answer_key',
            'answer_key_source_name',
            'answer_key_updated_at',

            'created_at',
            'is_active',
        ]

        read_only_fields = [
            'id',
            'created_by',
            'created_by_username',
            'question_count',
            'answer_key_count',
            'answer_key_section_count',
            'has_answer_key',
            'answer_key_source_name',
            'answer_key_updated_at',
            'created_at',
        ]

    def get_question_count(
        self,
        obj,
    ):
        return obj.questions.count()

    def get_answer_key_count(self, obj):
        data = obj.answer_key or {}
        return int(data.get('total_answers') or 0)

    def get_answer_key_section_count(self, obj):
        data = obj.answer_key or {}
        sections = data.get('sections') or []
        return len([section for section in sections if section.get('answer_count', 0)])

    def get_has_answer_key(self, obj):
        return self.get_answer_key_count(obj) > 0

    def validate_qualifying_score(
        self,
        value,
    ):
        if value < 0:
            raise serializers.ValidationError(
                'Qualifying score cannot '
                'be negative.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        start_date = attrs.get(
            'start_date',
            getattr(
                self.instance,
                'start_date',
                None,
            ),
        )

        end_date = attrs.get(
            'end_date',
            getattr(
                self.instance,
                'end_date',
                None,
            ),
        )

        if (
            start_date
            and end_date
            and end_date < start_date
        ):
            raise serializers.ValidationError({
                'end_date':
                    'End date cannot be earlier '
                    'than start date.'
            })

        return attrs


# =========================================================
# ADMISSION QUESTION
# =========================================================

class QuestionSerializer(
    serializers.ModelSerializer
):
    class Meta:
        model = Question

        fields = [
            'id',

            'exam',

            'section',

            'question_text',

            'choice_a',
            'choice_b',
            'choice_c',
            'choice_d',

            'correct_answer',

            'order',
        ]

        read_only_fields = [
            'id',
        ]

    def validate_correct_answer(
        self,
        value,
    ):
        value = (
            value
            .strip()
            .upper()
        )

        if value not in [
            'A',
            'B',
            'C',
            'D',
        ]:
            raise serializers.ValidationError(
                'Correct answer must be '
                'A, B, C, or D.'
            )

        return value

class AdmissionExamSectionSerializer(
    serializers.ModelSerializer
):
    question_count = serializers.SerializerMethodField()

    class Meta:
        model = AdmissionExamSection

        fields = [
            'id',
            'exam',
            'title',
            'instructions',
            'order',
            'question_count',
        ]

        read_only_fields = [
            'id',
            'exam',
            'question_count',
        ]

    def get_question_count(
        self,
        obj
    ):
        return obj.questions.count()

# =========================================================
# ADMISSION RESULT
# =========================================================
class AdmissionResultAnswerSerializer(
    serializers.ModelSerializer
):
    question_order = serializers.IntegerField(
        source='question.order',
        read_only=True,
    )

    question_text = serializers.CharField(
        source='question.question_text',
        read_only=True,
    )

    correct_answer = serializers.CharField(
        source='question.correct_answer',
        read_only=True,
    )

    class Meta:
        model = AdmissionResultAnswer

        fields = [
            'id',
            'question',
            'question_order',
            'question_text',
            'selected_answer',
            'correct_answer',
            'is_correct',
        ]

        read_only_fields = [
            'id',
            'is_correct',
        ]

class AdmissionResultSerializer(
    serializers.ModelSerializer
):
    applicant_username = (
        serializers.CharField(
            source='applicant.username',
            read_only=True,
        )
    )

    applicant_email = (
        serializers.CharField(
            source='applicant.email',
            read_only=True,
        )
    )

    applicant_first_name = (
        serializers.CharField(
            source='applicant.first_name',
            read_only=True,
        )
    )

    applicant_last_name = (
        serializers.CharField(
            source='applicant.last_name',
            read_only=True,
        )
    )

    exam_title = (
        serializers.CharField(
            source='exam.title',
            read_only=True,
        )
    )

    qualifying_score = (
        serializers.IntegerField(
            source='exam.qualifying_score',
            read_only=True,
        )
    )

    qualification_status = (
        serializers.CharField(
            read_only=True,
        )
    )

    qualification_details = serializers.SerializerMethodField()

    answers = AdmissionResultAnswerSerializer(
        many=True,
        read_only=True,
    )

    class Meta:
        model = AdmissionResult

        fields = [
            'id',

            'exam',
            'exam_title',

            'applicant',

            'applicant_username',
            'applicant_email',
            'applicant_first_name',
            'applicant_last_name',

            'answers',
            'score',
            'total_items',
            'section_scores',
            'stanine_average',
            'overall_stanine',

            'qualifying_score',
            'qualification_status',
            'qualification_details',

            'processed_at',
        ]

        read_only_fields = [
            'id',

            'exam_title',

            'applicant_username',
            'applicant_email',
            'applicant_first_name',
            'applicant_last_name',

            'qualifying_score',
            'qualification_status',
            'qualification_details',

            'processed_at',
        ]

    def get_qualification_details(
        self,
        obj,
    ):
        return obj.qualification_details

    def validate_applicant(
        self,
        value,
    ):
        if value.role != value.Role.APPLICANT:
            raise serializers.ValidationError(
                'Selected user is not '
                'an applicant.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        score = attrs.get(
            'score',
            getattr(
                self.instance,
                'score',
                0,
            ),
        )

        total_items = attrs.get(
            'total_items',
            getattr(
                self.instance,
                'total_items',
                0,
            ),
        )

        if score < 0:
            raise serializers.ValidationError({
                'score':
                    'Score cannot be negative.'
            })

        if total_items < 0:
            raise serializers.ValidationError({
                'total_items':
                    'Total items cannot '
                    'be negative.'
            })

        if (
            total_items
            and score > total_items
        ):
            raise serializers.ValidationError({
                'score':
                    'Score cannot exceed '
                    'total items.'
            })

        return attrs

class ApplicantAdmissionResultSerializer(
    serializers.ModelSerializer
):
    exam_title = serializers.CharField(
        source='exam.title',
        read_only=True,
    )

    qualifying_score = serializers.IntegerField(
        source='exam.qualifying_score',
        read_only=True,
    )

    qualification_status = serializers.CharField(
        read_only=True,
    )

    qualification_details = serializers.SerializerMethodField()

    class Meta:
        model = AdmissionResult

        fields = [
            'id',
            'exam',
            'exam_title',
            'score',
            'total_items',
            'section_scores',
            'stanine_average',
            'overall_stanine',
            'qualifying_score',
            'qualification_status',
            'qualification_details',
            'processed_at',
        ]

        read_only_fields = fields

    def get_qualification_details(
        self,
        obj,
    ):
        return obj.qualification_details

# =========================================================
# ADMISSION SCHEDULE
# =========================================================

class AdmissionExamScheduleSerializer(
    serializers.ModelSerializer
):
    exam_title = (
        serializers.CharField(
            source='exam.title',
            read_only=True,
        )
    )

    booked_count = (
        serializers.SerializerMethodField()
    )

    available_slots = (
        serializers.SerializerMethodField()
    )

    is_booking_open = (
        serializers.SerializerMethodField()
    )

    verification_status = (
        serializers.SerializerMethodField()
    )

    can_book = (
        serializers.SerializerMethodField()
    )

    class Meta:
        model = AdmissionExamSchedule

        fields = [
            'id',

            'exam',
            'exam_title',

            'schedule_date',
            'start_time',
            'end_time',

            'capacity',
            'is_active',

            'booking_deadline',
            'is_booking_open',

            'booked_count',
            'available_slots',

            'verification_status',
            'can_book',
        ]

        read_only_fields = [
            'id',
            'exam_title',
            'booked_count',
            'available_slots',
            'is_booking_open',
            'verification_status',
            'can_book',
        ]

    def get_booked_count(
        self,
        obj,
    ):
        return obj.bookings.count()

    def get_available_slots(
        self,
        obj,
    ):
        booked_count = (
            obj.bookings.count()
        )

        return max(
            obj.capacity - booked_count,
            0,
        )

    def get_is_booking_open(
        self,
        obj,
    ):
        from datetime import datetime
        from django.utils import timezone

        if not obj.is_active:
            return False

        now = timezone.now()

        # If OSAS/Admin manually sets a deadline,
        # use that deadline.
        if obj.booking_deadline:
            return now < obj.booking_deadline

        # Otherwise automatically close when
        # the actual exam schedule starts.
        schedule_datetime = datetime.combine(
            obj.schedule_date,
            obj.start_time,
        )

        if timezone.is_naive(
            schedule_datetime
        ):
            schedule_datetime = (
                timezone.make_aware(
                    schedule_datetime
                )
            )

        return now < schedule_datetime

    def get_verification_status(
        self,
        obj,
    ):
        request = self.context.get(
            'request'
        )

        if (
            request is None
            or not request.user.is_authenticated
        ):
            return None

        user = request.user

        if getattr(
            user,
            'role',
            None,
        ) != 'APPLICANT':
            return None

        if obj.exam.intake is None:
            return 'NO_APPLICATION'

        try:
            application = (
                ApplicantApplication.objects.get(
                    applicant=user,
                    intake=obj.exam.intake,
                )
            )

            return (
                application
                .verification_status
            )

        except ApplicantApplication.DoesNotExist:
            return 'NO_APPLICATION'

    def get_can_book(
        self,
        obj,
    ):
        request = self.context.get(
            'request'
        )

        if (
            request is None
            or not request.user.is_authenticated
        ):
            return False

        user = request.user

        if getattr(
            user,
            'role',
            None,
        ) != 'APPLICANT':
            return False

        if not self.get_is_booking_open(
            obj
        ):
            return False

        if (
            obj.bookings.count()
            >= obj.capacity
        ):
            # Applicant's currently selected
            # schedule is still considered valid.
            current_booking = (
                AdmissionExamBooking.objects
                .filter(
                    applicant=user,
                    schedule=obj,
                )
                .exists()
            )

            if not current_booking:
                return False

        if obj.exam.intake is None:
            return False

        try:
            application = (
                ApplicantApplication.objects.get(
                    applicant=user,
                    intake=obj.exam.intake,
                )
            )

        except ApplicantApplication.DoesNotExist:
            return False

        return (
            application.verification_status
            ==
            ApplicantApplication
            .VerificationStatus
            .VERIFIED
        )

    def validate(
        self,
        attrs,
    ):
        start_time = attrs.get(
            'start_time',
            getattr(
                self.instance,
                'start_time',
                None,
            ),
        )

        end_time = attrs.get(
            'end_time',
            getattr(
                self.instance,
                'end_time',
                None,
            ),
        )

        capacity = attrs.get(
            'capacity',
            getattr(
                self.instance,
                'capacity',
                30,
            ),
        )

        booking_deadline = attrs.get(
            'booking_deadline',
            getattr(
                self.instance,
                'booking_deadline',
                None,
            ),
        )

        schedule_date = attrs.get(
            'schedule_date',
            getattr(
                self.instance,
                'schedule_date',
                None,
            ),
        )

        if (
            start_time
            and end_time
            and end_time <= start_time
        ):
            raise serializers.ValidationError({
                'end_time':
                    'End time must be later '
                    'than start time.'
            })

        if capacity <= 0:
            raise serializers.ValidationError({
                'capacity':
                    'Capacity must be greater '
                    'than zero.'
            })

        if (
            booking_deadline
            and schedule_date
            and start_time
        ):
            from datetime import datetime
            from django.utils import timezone

            schedule_datetime = (
                datetime.combine(
                    schedule_date,
                    start_time,
                )
            )

            if timezone.is_naive(
                schedule_datetime
            ):
                schedule_datetime = (
                    timezone.make_aware(
                        schedule_datetime
                    )
                )

            if (
                booking_deadline
                >= schedule_datetime
            ):
                raise serializers.ValidationError({
                    'booking_deadline':
                        'Booking deadline must be '
                        'before the exam schedule starts.'
                })

        return attrs

# =========================================================
# ADMISSION BOOKING
# =========================================================

class AdmissionExamBookingSerializer(
    serializers.ModelSerializer
):
    applicant_username = (
        serializers.CharField(
            source='applicant.username',
            read_only=True,
        )
    )

    applicant_first_name = (
        serializers.CharField(
            source='applicant.first_name',
            read_only=True,
        )
    )

    applicant_last_name = (
        serializers.CharField(
            source='applicant.last_name',
            read_only=True,
        )
    )

    applicant_email = (
        serializers.CharField(
            source='applicant.email',
            read_only=True,
        )
    )

    class Meta:
        model = AdmissionExamBooking

        fields = [
            'id',

            'schedule',

            'applicant',
            'applicant_username',
            'applicant_first_name',
            'applicant_last_name',
            'applicant_email',

            'created_at',
        ]

        read_only_fields = [
            'id',

            'applicant_username',
            'applicant_first_name',
            'applicant_last_name',
            'applicant_email',

            'created_at',
        ]


# =========================================================
# =========================================================
# ACADEMIC TEST
# =========================================================
# =========================================================

class AcademicTestSectionSerializer(
    serializers.ModelSerializer
):
    question_count = (
        serializers.SerializerMethodField()
    )
    start_item = serializers.SerializerMethodField()
    end_item = serializers.SerializerMethodField()

    class Meta:
        model = AcademicTestSection

        fields = [
            'id',
            'test',
            'title',
            'instructions',
            'order',
            'question_count',
            'start_item',
            'end_item',
        ]

        read_only_fields = [
            'id',
            'test',
            'question_count',
            'start_item',
            'end_item',
        ]

    def get_question_count(
        self,
        obj,
    ):
        return obj.questions.count()

    @staticmethod
    def _orders(obj):
        cached = getattr(obj, '_serialized_question_orders', None)
        if cached is None:
            cached = list(
                obj.questions.order_by('order', 'id').values_list('order', flat=True)
            )
            obj._serialized_question_orders = cached
        return cached

    def get_start_item(self, obj):
        orders = self._orders(obj)
        return orders[0] if orders else None

    def get_end_item(self, obj):
        orders = self._orders(obj)
        return orders[-1] if orders else None
    
# =========================================================
# ACADEMIC TEST
# =========================================================

class AcademicTestSerializer(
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

    department_name = (
        serializers.CharField(
            source='subject.department.name',
            read_only=True,
        )
    )

    department_code = (
        serializers.CharField(
            source='subject.department.code',
            read_only=True,
        )
    )

    instructor_username = (
        serializers.CharField(
            source='created_by.username',
            read_only=True,
        )
    )

    instructor_name = (
        serializers.SerializerMethodField()
    )

    question_count = (
        serializers.SerializerMethodField()
    )

    schedule_count = (
        serializers.SerializerMethodField()
    )

    class Meta:
        model = AcademicTest

        fields = [
            'id',

            'subject',
            'subject_code',
            'subject_name',

            'department_name',
            'department_code',

            'title',
            'description',
            'exam_mode',

            'qualifying_score',

            'start_date',
            'end_date',

            'created_by',
            'instructor_username',
            'instructor_name',

            'question_count',
            'schedule_count',

            'created_at',
            'updated_at',

            'is_active',
        ]

        read_only_fields = [
            'id',

            'subject',
            'subject_code',
            'subject_name',

            'department_name',
            'department_code',

            'created_by',
            'instructor_username',
            'instructor_name',

            'question_count',
            'schedule_count',

            'created_at',
            'updated_at',
        ]

    def get_instructor_name(
        self,
        obj,
    ):
        instructor = (
            obj.created_by
        )

        if instructor is None:
            return ''

        first_name = (
            instructor.first_name
            or ''
        ).strip()

        last_name = (
            instructor.last_name
            or ''
        ).strip()

        full_name = (
            f'{first_name} '
            f'{last_name}'
        ).strip()

        if full_name:
            return full_name

        return instructor.username

    def get_question_count(
        self,
        obj,
    ):
        annotated = getattr(
            obj,
            'question_count_value',
            None,
        )

        if annotated is not None:
            return annotated

        return obj.questions.count()

    def get_schedule_count(
        self,
        obj,
    ):
        annotated = getattr(
            obj,
            'schedule_count_value',
            None,
        )

        if annotated is not None:
            return annotated

        return obj.schedules.count()

    def validate_qualifying_score(
        self,
        value,
    ):
        if value < 0:
            raise serializers.ValidationError(
                'Qualifying score cannot '
                'be negative.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        start_date = attrs.get(
            'start_date',
            getattr(
                self.instance,
                'start_date',
                None,
            ),
        )

        end_date = attrs.get(
            'end_date',
            getattr(
                self.instance,
                'end_date',
                None,
            ),
        )

        if (
            start_date
            and end_date
            and end_date < start_date
        ):
            raise serializers.ValidationError({
                'end_date':
                    'End date cannot be earlier '
                    'than start date.'
            })

        return attrs


# =========================================================
# ACADEMIC BLOOM BLUEPRINT
# =========================================================

class AcademicBloomBlueprintSerializer(
    serializers.ModelSerializer
):
    bloom_label = serializers.CharField(
        source='get_bloom_level_display',
        read_only=True,
    )

    actual_count = serializers.IntegerField(
        read_only=True,
    )

    remaining_count = serializers.IntegerField(
        read_only=True,
    )

    is_complete = serializers.BooleanField(
        read_only=True,
    )

    class Meta:
        model = AcademicBloomBlueprint

        fields = [
            'id',
            'test',
            'bloom_level',
            'bloom_label',
            'target_count',
            'actual_count',
            'remaining_count',
            'is_complete',
        ]

        read_only_fields = [
            'id',
            'bloom_label',
            'actual_count',
            'remaining_count',
            'is_complete',
        ]


# =========================================================
# ACADEMIC QUESTION BANK
# =========================================================

class AcademicQuestionBankItemSerializer(serializers.ModelSerializer):
    subject_code = serializers.CharField(
        source='subject.code',
        read_only=True,
    )
    subject_name = serializers.CharField(
        source='subject.name',
        read_only=True,
    )
    bloom_label = serializers.CharField(
        source='get_bloom_level_display',
        read_only=True,
    )
    difficulty_label = serializers.CharField(
        source='get_difficulty_display',
        read_only=True,
    )
    usage_label = serializers.CharField(
        source='get_usage_type_display',
        read_only=True,
    )

    class Meta:
        model = AcademicQuestionBankItem
        fields = [
            'id',
            'subject',
            'subject_code',
            'subject_name',
            'question_text',
            'choice_a',
            'choice_b',
            'choice_c',
            'choice_d',
            'correct_answer',
            'topic',
            'difficulty',
            'difficulty_label',
            'usage_type',
            'usage_label',
            'bloom_level',
            'bloom_label',
            'bloom_confidence',
            'source_reference',
            'rationale',
            'is_active',
            'created_at',
            'updated_at',
        ]
        read_only_fields = [
            'id',
            'subject',
            'subject_code',
            'subject_name',
            'bloom_level',
            'bloom_label',
            'bloom_confidence',
            'difficulty_label',
            'usage_label',
            'created_at',
            'updated_at',
        ]

    def validate_correct_answer(self, value):
        value = str(value or '').strip().upper()
        if value not in {'A', 'B', 'C', 'D'}:
            raise serializers.ValidationError(
                'Correct answer must be A, B, C, or D.'
            )
        return value

    def validate(self, attrs):
        for field_name in [
            'question_text',
            'choice_a',
            'choice_b',
            'choice_c',
            'choice_d',
        ]:
            value = attrs.get(
                field_name,
                getattr(self.instance, field_name, '') if self.instance else '',
            )
            if not str(value or '').strip():
                raise serializers.ValidationError({
                    field_name: 'This field is required.'
                })
        return attrs

    def create(self, validated_data):
        classification = classify_bloom_question(
            validated_data.get('question_text', '')
        )
        validated_data['bloom_level'] = classification['level']
        validated_data['bloom_confidence'] = classification['confidence']
        return super().create(validated_data)

    def update(self, instance, validated_data):
        question_text = validated_data.get(
            'question_text',
            instance.question_text,
        )
        classification = classify_bloom_question(question_text)
        validated_data['bloom_level'] = classification['level']
        validated_data['bloom_confidence'] = classification['confidence']
        return super().update(instance, validated_data)


# =========================================================
# ACADEMIC QUESTION
# =========================================================

class AcademicQuestionSerializer(
    serializers.ModelSerializer
):
    test_title = (
        serializers.CharField(
            source='test.title',
            read_only=True,
        )
    )

    class Meta:
        model = AcademicQuestion

        fields = [
            'id',
            'section',
            'test',
            'test_title',
            'source_bank_item',

            'question_text',

            'choice_a',
            'choice_b',
            'choice_c',
            'choice_d',

            'correct_answer',

            'bloom_level',
            'bloom_confidence',

            'order',
        ]

        read_only_fields = [
            'id',
            'test_title',
            'source_bank_item',

            # Automatically assigned by EvalSmart.
            'bloom_level',
            'bloom_confidence',
        ]

    def validate_correct_answer(
        self,
        value,
    ):
        value = (
            value
            .strip()
            .upper()
        )

        if value not in [
            'A',
            'B',
            'C',
            'D',
        ]:
            raise serializers.ValidationError(
                'Correct answer must be '
                'A, B, C, or D.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        # A question belongs to its original test. Moving it through an
        # edit could inject content into another instructor's examination.
        test = attrs.get('test', getattr(self.instance, 'test', None))
        if self.instance is not None and test.pk != self.instance.test_id:
            raise serializers.ValidationError({
                'test': 'An existing question cannot be moved to another test.',
            })

        # Check the effective section on both creates and partial updates.
        section = attrs.get('section', getattr(self.instance, 'section', None))
        if section is not None and (test is None or section.test_id != test.pk):
            raise serializers.ValidationError({
                'section': "The section must belong to this question's test.",
            })

        question_text = attrs.get(
            'question_text',
            getattr(
                self.instance,
                'question_text',
                '',
            ),
        )

        choice_a = attrs.get(
            'choice_a',
            getattr(
                self.instance,
                'choice_a',
                '',
            ),
        )

        choice_b = attrs.get(
            'choice_b',
            getattr(
                self.instance,
                'choice_b',
                '',
            ),
        )

        choice_c = attrs.get(
            'choice_c',
            getattr(
                self.instance,
                'choice_c',
                '',
            ),
        )

        choice_d = attrs.get(
            'choice_d',
            getattr(
                self.instance,
                'choice_d',
                '',
            ),
        )

        if not str(
            question_text
        ).strip():
            raise serializers.ValidationError({
                'question_text':
                    'Question text is required.'
            })

        choices = {
            'choice_a': choice_a,
            'choice_b': choice_b,
            'choice_c': choice_c,
            'choice_d': choice_d,
        }

        for field, value in choices.items():
            if not str(
                value
            ).strip():
                raise serializers.ValidationError({
                    field:
                        'This choice cannot '
                        'be empty.'
                })

        return attrs

    def create(
        self,
        validated_data,
    ):
        classification = (
            classify_bloom_question(
                validated_data.get(
                    'question_text',
                    '',
                )
            )
        )

        validated_data[
            'bloom_level'
        ] = classification['level']

        validated_data[
            'bloom_confidence'
        ] = classification['confidence']

        return super().create(
            validated_data
        )

    def update(
        self,
        instance,
        validated_data,
    ):
        question_text = (
            validated_data.get(
                'question_text',
                instance.question_text,
            )
        )

        classification = (
            classify_bloom_question(
                question_text
            )
        )

        validated_data[
            'bloom_level'
        ] = classification['level']

        validated_data[
            'bloom_confidence'
        ] = classification['confidence']

        return super().update(
            instance,
            validated_data,
        )


# =========================================================
# ACADEMIC TEST SCHEDULE / BATCH
# =========================================================

class AcademicTestScheduleSerializer(
    serializers.ModelSerializer
):
    test_title = (
        serializers.CharField(
            source='test.title',
            read_only=True,
        )
    )

    subject_id = (
        serializers.IntegerField(
            source='test.subject.id',
            read_only=True,
        )
    )

    subject_code = (
        serializers.CharField(
            source='test.subject.code',
            read_only=True,
        )
    )

    subject_name = (
        serializers.CharField(
            source='test.subject.name',
            read_only=True,
        )
    )

    participant_count = (
        serializers.SerializerMethodField()
    )

    available_slots = (
        serializers.SerializerMethodField()
    )

    class Meta:
        model = AcademicTestSchedule

        fields = [
            'id',

            'test',
            'test_title',

            'subject_id',
            'subject_code',
            'subject_name',

            'schedule_date',
            'start_time',
            'end_time',

            'capacity',

            'participant_count',
            'available_slots',

            'is_active',
            'created_at',
        ]

        read_only_fields = [
            'id',

            'test',
            'test_title',

            'subject_id',
            'subject_code',
            'subject_name',

            'participant_count',
            'available_slots',

            'created_at',
        ]

    def get_participant_count(
        self,
        obj,
    ):
        annotated = getattr(
            obj,
            'participant_count_value',
            None,
        )

        if annotated is not None:
            return annotated

        return obj.participants.count()

    def get_available_slots(
        self,
        obj,
    ):
        participant_count = (
            self.get_participant_count(
                obj
            )
        )

        return max(
            obj.capacity
            - participant_count,
            0,
        )

    def validate(
        self,
        attrs,
    ):
        start_time = attrs.get(
            'start_time',
            getattr(
                self.instance,
                'start_time',
                None,
            ),
        )

        end_time = attrs.get(
            'end_time',
            getattr(
                self.instance,
                'end_time',
                None,
            ),
        )

        capacity = attrs.get(
            'capacity',
            getattr(
                self.instance,
                'capacity',
                30,
            ),
        )

        if (
            start_time
            and end_time
            and end_time <= start_time
        ):
            raise serializers.ValidationError({
                'end_time':
                    'End time must be later '
                    'than start time.'
            })

        if capacity <= 0:
            raise serializers.ValidationError({
                'capacity':
                    'Capacity must be greater '
                    'than zero.'
            })

        if self.instance is not None:
            current_participants = (
                self.instance
                .participants
                .count()
            )

            if (
                capacity
                <
                current_participants
            ):
                raise serializers.ValidationError({
                    'capacity':
                        'Capacity cannot be '
                        'lower than the current '
                        'number of students '
                        'in this batch.'
                })

        return attrs


# =========================================================
# ACADEMIC TEST PARTICIPANT
# =========================================================

class AcademicTestParticipantSerializer(
    serializers.ModelSerializer
):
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

    student_name = (
        serializers.SerializerMethodField()
    )

    schedule_date = (
        serializers.DateField(
            source='schedule.schedule_date',
            read_only=True,
        )
    )

    start_time = (
        serializers.TimeField(
            source='schedule.start_time',
            read_only=True,
        )
    )

    end_time = (
        serializers.TimeField(
            source='schedule.end_time',
            read_only=True,
        )
    )

    test_id = (
        serializers.IntegerField(
            source='schedule.test.id',
            read_only=True,
        )
    )

    test_title = (
        serializers.CharField(
            source='schedule.test.title',
            read_only=True,
        )
    )

    subject_id = (
        serializers.IntegerField(
            source='schedule.test.subject.id',
            read_only=True,
        )
    )

    subject_code = (
        serializers.CharField(
            source='schedule.test.subject.code',
            read_only=True,
        )
    )

    subject_name = (
        serializers.CharField(
            source='schedule.test.subject.name',
            read_only=True,
        )
    )

    class Meta:
        model = AcademicTestParticipant

        fields = [
            'id',

            'schedule',

            'test_id',
            'test_title',

            'subject_id',
            'subject_code',
            'subject_name',

            'schedule_date',
            'start_time',
            'end_time',

            'student',

            'student_username',
            'student_first_name',
            'student_last_name',
            'student_email',
            'student_name',

            'added_at',
        ]

        read_only_fields = [
            'id',

            'schedule',

            'test_id',
            'test_title',

            'subject_id',
            'subject_code',
            'subject_name',

            'schedule_date',
            'start_time',
            'end_time',

            'student',

            'student_username',
            'student_first_name',
            'student_last_name',
            'student_email',
            'student_name',

            'added_at',
        ]

    def get_student_name(
        self,
        obj,
    ):
        first_name = (
            obj.student.first_name
            or ''
        ).strip()

        last_name = (
            obj.student.last_name
            or ''
        ).strip()

        full_name = (
            f'{first_name} '
            f'{last_name}'
        ).strip()

        if full_name:
            return full_name

        return obj.student.username


# =========================================================
# STUDENT OPTION FOR BATCH SELECTION
# =========================================================

class AcademicBatchStudentSerializer(
    serializers.Serializer
):
    id = serializers.IntegerField()

    username = serializers.CharField()

    first_name = serializers.CharField()

    last_name = serializers.CharField()

    email = serializers.CharField()

    full_name = serializers.CharField()

    department_id = (
        serializers.IntegerField(
            allow_null=True,
        )
    )

    already_assigned = (
        serializers.BooleanField()
    )

    assigned_schedule_id = (
        serializers.IntegerField(
            allow_null=True,
        )
    )


# =========================================================
# ACADEMIC RESULT
# =========================================================

class AcademicResultSerializer(
    serializers.ModelSerializer
):
    student_username = (
        serializers.CharField(
            source='student.username',
            read_only=True,
        )
    )

    student_number = (
        serializers.SerializerMethodField()
    )

    student_email = (
        serializers.CharField(
            source='student.email',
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

    student_name = (
        serializers.SerializerMethodField()
    )

    test_title = (
        serializers.CharField(
            source='test.title',
            read_only=True,
        )
    )

    exam_mode = (
        serializers.CharField(
            source='test.exam_mode',
            read_only=True,
        )
    )

    exam_mode_display = (
        serializers.CharField(
            source='test.get_exam_mode_display',
            read_only=True,
        )
    )

    subject_id = (
        serializers.IntegerField(
            source='test.subject.id',
            read_only=True,
        )
    )

    subject_code = (
        serializers.CharField(
            source='test.subject.code',
            read_only=True,
        )
    )

    subject_name = (
        serializers.CharField(
            source='test.subject.name',
            read_only=True,
        )
    )

    qualifying_score = (
        serializers.IntegerField(
            source='test.qualifying_score',
            read_only=True,
        )
    )

    result_status = (
        serializers.CharField(
            source='status',
            read_only=True,
        )
    )

    class Meta:
        model = AcademicResult

        fields = [
            'id',

            'test',
            'test_title',
            'exam_mode',
            'exam_mode_display',

            'subject_id',
            'subject_code',
            'subject_name',

            'student',

            'student_username',
            'student_number',
            'student_email',
            'student_first_name',
            'student_last_name',
            'student_name',

            'score',
            'total_items',

            'qualifying_score',
            'result_status',

            'processed_at',
        ]

        read_only_fields = [
            'id',

            'test_title',
            'exam_mode',
            'exam_mode_display',

            'subject_id',
            'subject_code',
            'subject_name',

            'student_username',
            'student_number',
            'student_email',
            'student_first_name',
            'student_last_name',
            'student_name',

            'qualifying_score',
            'result_status',

            'processed_at',
        ]

    def get_student_number(
        self,
        obj,
    ):
        return (
            getattr(obj.student, 'student_number', '')
            or obj.student.username
        )

    def get_student_name(
        self,
        obj,
    ):
        first_name = (
            obj.student.first_name
            or ''
        ).strip()

        last_name = (
            obj.student.last_name
            or ''
        ).strip()

        full_name = (
            f'{first_name} '
            f'{last_name}'
        ).strip()

        if full_name:
            return full_name

        return obj.student.username

    def validate_student(
        self,
        value,
    ):
        if value.role != value.Role.STUDENT:
            raise serializers.ValidationError(
                'Selected user is not '
                'a student.'
            )

        return value

    def validate(
        self,
        attrs,
    ):
        test = attrs.get(
            'test',
            getattr(
                self.instance,
                'test',
                None,
            ),
        )

        student = attrs.get(
            'student',
            getattr(
                self.instance,
                'student',
                None,
            ),
        )

        score = attrs.get(
            'score',
            getattr(
                self.instance,
                'score',
                0,
            ),
        )

        total_items = attrs.get(
            'total_items',
            getattr(
                self.instance,
                'total_items',
                0,
            ),
        )

        if score < 0:
            raise serializers.ValidationError({
                'score':
                    'Score cannot be negative.'
            })

        if total_items < 0:
            raise serializers.ValidationError({
                'total_items':
                    'Total items cannot '
                    'be negative.'
            })

        if (
            total_items
            and score > total_items
        ):
            raise serializers.ValidationError({
                'score':
                    'Score cannot exceed '
                    'total items.'
            })

        # =================================================
        # STUDENT MUST BE ENROLLED IN THE TEST SUBJECT
        # =================================================

        if (
            test is not None
            and student is not None
        ):
            is_enrolled = (
                Enrollment.objects
                .filter(
                    student=student,
                    subject=test.subject,
                )
                .exists()
            )

            if not is_enrolled:
                raise serializers.ValidationError({
                    'student':
                        'Student is not '
                        'enrolled in the '
                        'subject of this test.'
                })

        return attrs


class AcademicResultAnswerSerializer(serializers.ModelSerializer):
    """The answer/key snapshot recorded when the instructor saved the scan."""

    class Meta:
        model = AcademicResultAnswer
        fields = [
            'question', 'question_order', 'selected_answer', 'correct_answer',
            'is_correct', 'detection_status', 'confidence',
        ]
        read_only_fields = fields


class AcademicResultDetailSerializer(AcademicResultSerializer):
    answers = AcademicResultAnswerSerializer(many=True, read_only=True)

    class Meta(AcademicResultSerializer.Meta):
        fields = [*AcademicResultSerializer.Meta.fields, 'answers']
        read_only_fields = [*AcademicResultSerializer.Meta.read_only_fields, 'answers']
