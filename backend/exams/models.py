import uuid

from django.db import models

from accounts.models import User


# =========================================================
# SCHOOL / INSTITUTION BRANDING
# =========================================================

class SchoolBranding(models.Model):
    """
    Singleton configuration used by generated examination documents.

    Keeping branding in the database means EvalSmart can be reused by a
    different school without changing the PDF/OMR source code.
    """

    school_name = models.CharField(
        max_length=200,
        default='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    )

    campus_name = models.CharField(
        max_length=200,
        default='Lucena City',
        blank=True,
    )

    academic_year = models.CharField(
        max_length=80,
        blank=True,
        default='',
    )

    accent_color = models.CharField(
        max_length=7,
        default='#7A0019',
        help_text='Hex color in #RRGGBB format.',
    )

    footer_text = models.CharField(
        max_length=200,
        default='EvalSmart OMR-Based Examination System',
        blank=True,
    )

    logo = models.ImageField(
        upload_to='school_branding/',
        null=True,
        blank=True,
    )

    updated_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='school_branding_updates',
    )

    updated_at = models.DateTimeField(
        auto_now=True,
    )

    class Meta:
        verbose_name = 'School Branding'
        verbose_name_plural = 'School Branding'

    def save(self, *args, **kwargs):
        # EvalSmart has one active institution branding profile.
        self.pk = 1
        super().save(*args, **kwargs)

    @classmethod
    def get_solo(cls):
        obj, _ = cls.objects.get_or_create(pk=1)
        return obj

    def __str__(self):
        return self.school_name

# =========================================================
# ADMISSION INTAKE
# =========================================================

class AdmissionIntake(models.Model):

    title = models.CharField(
        max_length=200
    )

    school_year = models.CharField(
        max_length=20
    )

    description = models.TextField(
        blank=True
    )

    application_start = models.DateTimeField(
        null=True,
        blank=True
    )

    application_end = models.DateTimeField(
        null=True,
        blank=True
    )

    requirements = models.ManyToManyField(
        'accounts.AdmissionRequirement',
        blank=True,
        related_name='admission_intakes'
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        related_name='admission_intakes_created',
        limit_choices_to={
            'role': User.Role.OSAS
        }
    )

    is_published = models.BooleanField(
        default=False
    )

    is_active = models.BooleanField(
        default=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            '-created_at'
        ]

    def __str__(self):
        return (
            f'{self.title} - '
            f'{self.school_year}'
        )
# =========================================================
# ADMISSION PROGRAM MASTER
# =========================================================

class AdmissionProgramMaster(models.Model):
    name = models.CharField(
        max_length=200
    )

    code = models.CharField(
        max_length=50,
        unique=True
    )

    department = models.ForeignKey(
        'accounts.Department',
        on_delete=models.CASCADE,
        related_name='admission_program_master_entries'
    )

    description = models.TextField(
        blank=True
    )

    is_active = models.BooleanField(
        default=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            'department__code',
            'name',
        ]

    def __str__(self):
        return (
            f'{self.name} '
            f'({self.code})'
        )


# =========================================================
# ADMISSION PROGRAM
# =========================================================

class AdmissionProgram(models.Model):
    master_program = models.ForeignKey(
        AdmissionProgramMaster,
        on_delete=models.PROTECT,
        null=True,
        blank=True,
        related_name='admission_programs'
    )

    name = models.CharField(
        max_length=200
    )

    code = models.CharField(
        max_length=50,
        unique=True
    )

    department = models.ForeignKey(
        'accounts.Department',
        on_delete=models.CASCADE,
        related_name='admission_programs'
    )

    description = models.TextField(
        blank=True
    )

    # Department Head sets the minimum overall stanine required for
    # applicants to qualify for this program. A null value means the
    # program has not been configured yet.
    required_stanine = models.PositiveSmallIntegerField(
        null=True,
        blank=True,
        choices=[(value, str(value)) for value in range(1, 10)],
    )

    # Standardized aptitude sections required for applicants to this program.
    # Department Heads configure this list because not every program answers
    # every section on the purchased standardized answer sheet.
    required_standardized_sections = models.JSONField(
        default=list,
        blank=True,
    )

    is_active = models.BooleanField(
        default=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            'department__code',
            'code',
        ]

    def save(self, *args, **kwargs):
        if self.master_program_id:
            self.name = self.master_program.name
            self.code = self.master_program.code
            self.department = self.master_program.department

            if not self.description:
                self.description = self.master_program.description

        super().save(*args, **kwargs)

    def __str__(self):
        return (
            f'{self.name} '
            f'({self.code})'
        )


# =========================================================
# ADMISSION PROGRAM QUALIFICATION CRITERION
# =========================================================

class AdmissionProgramQualificationCriterion(models.Model):
    program = models.ForeignKey(
        AdmissionProgram,
        on_delete=models.CASCADE,
        related_name='qualification_criteria'
    )

    section = models.ForeignKey(
        'AdmissionExamSection',
        on_delete=models.CASCADE,
        related_name='program_criteria'
    )

    minimum_percentage = models.DecimalField(
        max_digits=5,
        decimal_places=2
    )

    is_required = models.BooleanField(
        default=True
    )

    class Meta:
        ordering = [
            'program__code',
            'section__order',
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'program',
                    'section',
                ],
                name='unique_program_admission_section_criterion'
            ),

            models.CheckConstraint(
                condition=(
                    models.Q(
                        minimum_percentage__gte=0
                    )
                    &
                    models.Q(
                        minimum_percentage__lte=100
                    )
                ),
                name='admission_minimum_percentage_0_100'
            ),
        ]

    def __str__(self):
        return (
            f'{self.program.code} - '
            f'{self.section.title} '
            f'({self.minimum_percentage}%)'
        )
# =========================================================
# =========================================================
# ADMISSION EXAM
# =========================================================
# =========================================================

class AdmissionExam(models.Model):
    intake = models.ForeignKey(
        AdmissionIntake,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='exams'
    )
    title = models.CharField(
        max_length=200
    )

    description = models.TextField(
        blank=True
    )

    qualifying_score = models.IntegerField(
        default=50
    )

    start_date = models.DateTimeField(
        null=True,
        blank=True
    )

    end_date = models.DateTimeField(
        null=True,
        blank=True
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    is_active = models.BooleanField(
        default=True
    )

    # Flexible admission answer key. Questions are not required for standardized
    # admission exams; OSAS can upload only the official answer key.
    answer_key = models.JSONField(
        default=dict,
        blank=True,
    )

    answer_key_source_name = models.CharField(
        max_length=255,
        blank=True,
    )

    answer_key_updated_at = models.DateTimeField(
        null=True,
        blank=True,
    )

    def __str__(self):
        return self.title


# =========================================================
# ADMISSION EXAM SCHEDULE
# =========================================================

class AdmissionExamSchedule(
    models.Model
):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='schedules'
    )

    schedule_date = models.DateField()

    start_time = models.TimeField()

    end_time = models.TimeField()

    capacity = models.PositiveIntegerField(
        default=30
    )

    is_active = models.BooleanField(
        default=True
    )

    # Optional custom deadline.
    # If empty, booking automatically closes
    # when the exam schedule starts.
    booking_deadline = models.DateTimeField(
        null=True,
        blank=True
    )

    def __str__(self):
        return (
            f'{self.exam.title} - '
            f'{self.schedule_date} '
            f'{self.start_time}'
        )

# =========================================================
# ADMISSION EXAM BOOKING
# =========================================================

class AdmissionExamBooking(
    models.Model
):
    schedule = models.ForeignKey(
        AdmissionExamSchedule,
        on_delete=models.CASCADE,
        related_name='bookings'
    )

    applicant = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='admission_bookings',
        limit_choices_to={
            'role': User.Role.APPLICANT
        }
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=[
                    'schedule',
                    'applicant'
                ],
                name=(
                    'unique_'
                    'applicant_schedule'
                )
            )
        ]

    def __str__(self):
        return (
            f'{self.applicant.username} - '
            f'{self.schedule}'
        )

class AdmissionExamSection(models.Model):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='sections',
    )

    title = models.CharField(
        max_length=150
    )

    instructions = models.TextField(
        blank=True
    )

    order = models.PositiveIntegerField(
        default=1
    )

    def __str__(self):
        return (
            f'{self.exam.title} - '
            f'{self.title}'
        )

    class Meta:
        ordering = ['order']

# =========================================================
# ADMISSION QUESTION
# =========================================================

class Question(models.Model):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='questions'
    )
    section = models.ForeignKey(
        AdmissionExamSection,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='questions',
    )

    question_text = models.TextField()

    choice_a = models.CharField(
        max_length=255
    )

    choice_b = models.CharField(
        max_length=255
    )

    choice_c = models.CharField(
        max_length=255
    )

    choice_d = models.CharField(
        max_length=255
    )

    correct_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ]
    )

    order = models.IntegerField(
        default=0
    )

    class Meta:
        ordering = [
            'order'
        ]

    def __str__(self):
        return (
            f'Q{self.order}: '
            f'{self.question_text[:50]}'
        )


# =========================================================
# ADMISSION RESULT
# =========================================================

class AdmissionResult(models.Model):
    exam = models.ForeignKey(
        AdmissionExam,
        on_delete=models.CASCADE,
        related_name='results'
    )

    applicant = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='admission_results',
        limit_choices_to={
            'role':
                User.Role.APPLICANT
        }
    )

    score = models.PositiveIntegerField(
        default=0
    )

    total_items = models.PositiveIntegerField(
        default=0
    )

    # Standardized admission scoring summary. Each entry contains the
    # section raw score, total items, percentile rank, and stanine.
    section_scores = models.JSONField(
        default=list,
        blank=True,
    )

    # Average of the program-required section stanines before rounding.
    stanine_average = models.DecimalField(
        max_digits=4,
        decimal_places=2,
        null=True,
        blank=True,
    )

    # Final stanine used for program qualification. This is the average of
    # only the program-required section stanines, rounded half-up.
    overall_stanine = models.PositiveSmallIntegerField(
        null=True,
        blank=True,
        choices=[(value, str(value)) for value in range(1, 10)],
    )

    processed_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            '-processed_at'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'exam',
                    'applicant'
                ],
                name=(
                    'unique_admission_'
                    'result_per_'
                    'applicant_exam'
                )
            )
        ]

    @property
    def qualification_details(self):
        """
        Program-specific admission qualification method.

        The applicant is evaluated using the section criteria configured
        for the program selected in ApplicantApplication. The overall raw
        exam score remains available, but qualification is decided by the
        required section thresholds instead of the legacy overall
        qualifying_score.
        """
        from accounts.models import ApplicantApplication

        base = {
            'method': 'PROGRAM_SECTION_CRITERIA',
            'status': 'PENDING_CONFIGURATION',
            'reason': '',
            'program_id': None,
            'program_code': '',
            'program_name': '',
            'overall_score': self.score,
            'overall_total_items': self.total_items,
            'overall_percentage': (
                round(
                    (self.score / self.total_items) * 100,
                    2,
                )
                if self.total_items
                else 0.0
            ),
            'stanine_average': (
                float(self.stanine_average)
                if self.stanine_average is not None
                else None
            ),
            'overall_stanine': self.overall_stanine,
            'required_stanine': None,
            'required_sections': [],
            'strongest_section': None,
            'weakest_section': None,
            'unassigned_question_count': 0,
            'sections': [],
        }

        if self.exam.intake is None:
            base['reason'] = (
                'Admission exam is not linked to an admission intake.'
            )
            return base

        application = (
            ApplicantApplication.objects
            .select_related('program')
            .filter(
                applicant=self.applicant,
                intake=self.exam.intake,
            )
            .first()
        )

        if application is None:
            base['status'] = 'PENDING_APPLICATION'
            base['reason'] = (
                'Applicant has no application for this admission intake.'
            )
            return base

        program = application.program

        if program is None:
            base['status'] = 'PENDING_PROGRAM'
            base['reason'] = (
                'Applicant has not selected an admission program.'
            )
            return base

        base['program_id'] = program.id
        base['program_code'] = program.code
        base['program_name'] = program.name

        # Standardized purchased-paper workflow. Only the aptitude sections
        # selected by the Department Head for this program participate in raw
        # scoring, percentile/stanine entry, and the overall stanine average.
        if self.section_scores:
            base['method'] = 'OVERALL_STANINE'
            base['sections'] = self.section_scores
            base['required_stanine'] = program.required_stanine
            base['required_sections'] = program.required_standardized_sections or []

            if not base['required_sections']:
                base['status'] = 'PENDING_CRITERIA'
                base['reason'] = (
                    'The Department Head has not selected the standardized '
                    'sections required for this program.'
                )
                return base

            scored_sections = [
                item for item in self.section_scores
                if int(item.get('total_items') or 0) > 0
            ]

            if scored_sections:
                strongest = max(
                    scored_sections,
                    key=lambda item: float(item.get('percentage') or 0),
                )
                weakest = min(
                    scored_sections,
                    key=lambda item: float(item.get('percentage') or 0),
                )
                base['strongest_section'] = {
                    'section_id': strongest.get('section_id'),
                    'section_title': strongest.get('section_title'),
                    'percentage': strongest.get('percentage'),
                }
                base['weakest_section'] = {
                    'section_id': weakest.get('section_id'),
                    'section_title': weakest.get('section_title'),
                    'percentage': weakest.get('percentage'),
                }

            if self.overall_stanine is None:
                base['status'] = 'PENDING_STANINE'
                base['reason'] = (
                    'Percentile and stanine values have not been completed '
                    'for all program-required standardized admission sections.'
                )
                return base

            if program.required_stanine is None:
                base['status'] = 'PENDING_CRITERIA'
                base['reason'] = (
                    'The Department Head has not configured the required '
                    'stanine for this program.'
                )
                return base

            if self.overall_stanine >= program.required_stanine:
                base['status'] = 'QUALIFIED'
                base['reason'] = (
                    'Applicant met the program required overall stanine.'
                )
            else:
                base['status'] = 'NOT_QUALIFIED'
                base['reason'] = (
                    'Applicant did not meet the program required overall '
                    'stanine.'
                )

            return base

        # Legacy/custom EvalSmart paper fallback. Keep the previous
        # percentage-based section criteria for schools that use generated
        # custom exams instead of the standardized purchased paper.
        criteria = list(
            program.qualification_criteria
            .filter(
                section__exam=self.exam,
            )
            .select_related('section')
            .order_by(
                'section__order',
                'section__title',
            )
        )

        criteria_by_section = {
            criterion.section_id: criterion
            for criterion in criteria
        }

        sections = list(
            self.exam.sections
            .all()
            .order_by(
                'order',
                'title',
            )
        )

        unassigned_question_count = (
            self.exam.questions
            .filter(section__isnull=True)
            .count()
        )

        base['unassigned_question_count'] = (
            unassigned_question_count
        )

        section_results = []

        for section in sections:
            total_items = (
                self.exam.questions
                .filter(section=section)
                .count()
            )

            correct_count = (
                self.answers
                .filter(
                    question__section=section,
                    is_correct=True,
                )
                .count()
            )

            percentage = (
                round(
                    (correct_count / total_items) * 100,
                    2,
                )
                if total_items
                else 0.0
            )

            criterion = criteria_by_section.get(
                section.id
            )

            minimum_percentage = None
            is_required = False
            passed = None

            if criterion is not None:
                minimum_percentage = float(
                    criterion.minimum_percentage
                )
                is_required = criterion.is_required
                passed = (
                    total_items > 0
                    and percentage >= minimum_percentage
                )

            section_results.append({
                'section_id': section.id,
                'section_title': section.title,
                'section_order': section.order,
                'correct_count': correct_count,
                'total_items': total_items,
                'percentage': percentage,
                'criterion_configured': criterion is not None,
                'minimum_percentage': minimum_percentage,
                'is_required': is_required,
                'passed': passed,
            })

        base['sections'] = section_results

        scored_sections = [
            item
            for item in section_results
            if item['total_items'] > 0
        ]

        if scored_sections:
            strongest = max(
                scored_sections,
                key=lambda item: item['percentage'],
            )
            weakest = min(
                scored_sections,
                key=lambda item: item['percentage'],
            )

            base['strongest_section'] = {
                'section_id': strongest['section_id'],
                'section_title': strongest['section_title'],
                'percentage': strongest['percentage'],
            }

            base['weakest_section'] = {
                'section_id': weakest['section_id'],
                'section_title': weakest['section_title'],
                'percentage': weakest['percentage'],
            }

        if not criteria:
            base['status'] = 'PENDING_CRITERIA'
            base['reason'] = (
                'No qualification criteria are configured for '
                'this program and admission exam.'
            )
            return base

        if unassigned_question_count > 0:
            base['status'] = 'PENDING_CONFIGURATION'
            base['reason'] = (
                'Some admission exam questions are not assigned '
                'to an exam section.'
            )
            return base

        required_criteria = [
            criterion
            for criterion in criteria
            if criterion.is_required
        ]

        if not required_criteria:
            base['status'] = 'PENDING_CRITERIA'
            base['reason'] = (
                'This program has no required qualification criteria '
                'for the selected admission exam.'
            )
            return base

        for criterion in required_criteria:
            matching = next(
                (
                    item
                    for item in section_results
                    if item['section_id'] == criterion.section_id
                ),
                None,
            )

            if (
                matching is None
                or matching['total_items'] == 0
            ):
                base['status'] = 'PENDING_CONFIGURATION'
                base['reason'] = (
                    'A required qualification section has no exam items.'
                )
                return base

        failed_required = [
            item
            for item in section_results
            if (
                item['is_required']
                and item['passed'] is False
            )
        ]

        if failed_required:
            base['status'] = 'NOT_QUALIFIED'
            base['reason'] = (
                'Applicant did not meet all required section thresholds '
                'for the selected program.'
            )
            return base

        base['status'] = 'QUALIFIED'
        base['reason'] = (
            'Applicant met all required section thresholds '
            'for the selected program.'
        )
        return base

    @property
    def qualification_status(self):
        return self.qualification_details['status']

    def __str__(self):
        return (
            f'{self.applicant.username} - '
            f'{self.exam.title}: '
            f'{self.score}'
        )

class AdmissionResultAnswer(models.Model):
    result = models.ForeignKey(
        AdmissionResult,
        on_delete=models.CASCADE,
        related_name='answers',
    )

    question = models.ForeignKey(
        Question,
        on_delete=models.CASCADE,
        related_name='admission_result_answers',
    )

    selected_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ],
        null=True,
        blank=True,
    )

    is_correct = models.BooleanField(
        default=False,
    )

    class Meta:
        ordering = [
            'question__order',
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'result',
                    'question',
                ],
                name='unique_answer_per_result_question',
            )
        ]

    def __str__(self):
        return (
            f'{self.result.applicant.username} - '
            f'Q{self.question.order}: '
            f'{self.selected_answer or "BLANK"}'
        )
    
# =========================================================
# =========================================================
# ACADEMIC TEST
# =========================================================
# =========================================================

class AcademicTest(models.Model):
    class ExamMode(models.TextChoices):
        REGULAR = 'REGULAR', 'Regular Exam'
        BOARD_PRACTICE = 'BOARD_PRACTICE', 'Board Exam Practice'

    subject = models.ForeignKey(
        'subjects.Subject',
        on_delete=models.CASCADE,
        related_name='academic_tests'
    )

    exam_mode = models.CharField(
        max_length=30,
        choices=ExamMode.choices,
        default=ExamMode.REGULAR,
    )

    title = models.CharField(
        max_length=200
    )

    description = models.TextField(
        blank=True,
        default=''
    )

    qualifying_score = models.IntegerField(
        default=50
    )

    start_date = models.DateTimeField(
        null=True,
        blank=True
    )

    end_date = models.DateTimeField(
        null=True,
        blank=True
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='academic_tests_created',
        limit_choices_to={
            'role':
                User.Role.INSTRUCTOR
        }
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    is_active = models.BooleanField(
        default=True
    )

    class Meta:
        ordering = [
            '-created_at'
        ]

    def __str__(self):
        return (
            f'{self.subject.code} - '
            f'{self.title}'
        )

class AcademicTestSection(models.Model):
    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='sections',
    )

    title = models.CharField(
        max_length=150,
    )

    instructions = models.TextField(
        blank=True,
    )

    order = models.PositiveIntegerField(
        default=1,
    )

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'{self.title}'
        )

    class Meta:
        ordering = ['order']

# =========================================================
# ACADEMIC BLOOM BLUEPRINT / TRACKER
# =========================================================

class AcademicBloomBlueprint(models.Model):
    class BloomLevel(models.TextChoices):
        REMEMBER = 'REMEMBER', 'Remember'
        UNDERSTAND = 'UNDERSTAND', 'Understand'
        APPLY = 'APPLY', 'Apply'
        ANALYZE = 'ANALYZE', 'Analyze'
        EVALUATE = 'EVALUATE', 'Evaluate'
        CREATE = 'CREATE', 'Create'

    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='bloom_blueprints',
    )

    bloom_level = models.CharField(
        max_length=20,
        choices=BloomLevel.choices,
    )

    target_count = models.PositiveIntegerField(
        default=0,
    )

    class Meta:
        ordering = ['id']
        constraints = [
            models.UniqueConstraint(
                fields=[
                    'test',
                    'bloom_level',
                ],
                name='unique_bloom_level_per_academic_test',
            )
        ]

    @property
    def actual_count(self):
        return self.test.questions.filter(
            bloom_level=self.bloom_level,
        ).count()

    @property
    def remaining_count(self):
        return max(
            self.target_count - self.actual_count,
            0,
        )

    @property
    def is_complete(self):
        return self.actual_count >= self.target_count

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'{self.get_bloom_level_display()}: '
            f'{self.actual_count}/{self.target_count}'
        )


# =========================================================
# ACADEMIC QUESTION BANK
# =========================================================

class AcademicQuestionBankItem(models.Model):
    class BloomLevel(models.TextChoices):
        REMEMBER = 'REMEMBER', 'Remember'
        UNDERSTAND = 'UNDERSTAND', 'Understand'
        APPLY = 'APPLY', 'Apply'
        ANALYZE = 'ANALYZE', 'Analyze'
        EVALUATE = 'EVALUATE', 'Evaluate'
        CREATE = 'CREATE', 'Create'

    class Difficulty(models.TextChoices):
        EASY = 'EASY', 'Easy'
        MEDIUM = 'MEDIUM', 'Medium'
        HARD = 'HARD', 'Hard'

    class UsageType(models.TextChoices):
        REGULAR = 'REGULAR', 'Regular Exam'
        BOARD_PRACTICE = 'BOARD_PRACTICE', 'Board Exam Practice'
        BOTH = 'BOTH', 'Both'

    subject = models.ForeignKey(
        'subjects.Subject',
        on_delete=models.CASCADE,
        related_name='question_bank_items',
    )

    created_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='academic_question_bank_items',
        limit_choices_to={'role': User.Role.INSTRUCTOR},
    )

    question_text = models.TextField()
    choice_a = models.CharField(max_length=255)
    choice_b = models.CharField(max_length=255)
    choice_c = models.CharField(max_length=255)
    choice_d = models.CharField(max_length=255)
    correct_answer = models.CharField(
        max_length=1,
        choices=[('A', 'A'), ('B', 'B'), ('C', 'C'), ('D', 'D')],
    )

    topic = models.CharField(max_length=150, blank=True, default='')
    difficulty = models.CharField(
        max_length=10,
        choices=Difficulty.choices,
        default=Difficulty.MEDIUM,
    )
    usage_type = models.CharField(
        max_length=20,
        choices=UsageType.choices,
        default=UsageType.BOTH,
    )
    bloom_level = models.CharField(
        max_length=20,
        choices=BloomLevel.choices,
        default=BloomLevel.REMEMBER,
    )
    bloom_confidence = models.PositiveSmallIntegerField(default=0)
    source_reference = models.CharField(max_length=255, blank=True, default='')
    rationale = models.TextField(blank=True, default='')
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-updated_at', '-created_at']

    def __str__(self):
        return f'{self.subject.code} - {self.question_text[:60]}'


# =========================================================
# ACADEMIC QUESTION
# =========================================================

class AcademicQuestion(models.Model):
    class BloomLevel(models.TextChoices):
        REMEMBER = 'REMEMBER', 'Remember'
        UNDERSTAND = 'UNDERSTAND', 'Understand'
        APPLY = 'APPLY', 'Apply'
        ANALYZE = 'ANALYZE', 'Analyze'
        EVALUATE = 'EVALUATE', 'Evaluate'
        CREATE = 'CREATE', 'Create'

    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='questions'
    )

    source_bank_item = models.ForeignKey(
        AcademicQuestionBankItem,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='test_questions',
    )

    section = models.ForeignKey(
    AcademicTestSection,
    on_delete=models.SET_NULL,
    null=True,
    blank=True,
    related_name='questions',
)

    question_text = models.TextField()

    choice_a = models.CharField(
        max_length=255
    )

    choice_b = models.CharField(
        max_length=255
    )

    choice_c = models.CharField(
        max_length=255
    )

    choice_d = models.CharField(
        max_length=255
    )

    correct_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ]
    )

    bloom_level = models.CharField(
        max_length=20,
        choices=BloomLevel.choices,
        default=BloomLevel.REMEMBER,
    )

    bloom_confidence = models.PositiveSmallIntegerField(
        default=0,
    )

    order = models.PositiveIntegerField(
        default=1
    )

    class Meta:
        ordering = [
            'order'
        ]

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'Q{self.order}'
        )


# =========================================================
# ACADEMIC TEST SCHEDULE / BATCH
# =========================================================

class AcademicTestSchedule(
    models.Model
):
    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='schedules'
    )

    schedule_date = models.DateField()

    start_time = models.TimeField()

    end_time = models.TimeField()

    capacity = models.PositiveIntegerField(
        default=30
    )

    is_active = models.BooleanField(
        default=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        ordering = [
            'schedule_date',
            'start_time'
        ]

    def __str__(self):
        return (
            f'{self.test.title} - '
            f'{self.schedule_date} '
            f'{self.start_time}'
        )


# =========================================================
# ACADEMIC TEST PARTICIPANT
#
# IMPORTANT:
# Student must be enrolled in the SUBJECT before the API
# will allow the instructor to put them in a batch.
# =========================================================

class AcademicTestParticipant(
    models.Model
):
    schedule = models.ForeignKey(
        AcademicTestSchedule,
        on_delete=models.CASCADE,
        related_name='participants'
    )

    student = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='academic_test_batches',
        limit_choices_to={
            'role':
                User.Role.STUDENT
        }
    )

    added_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        ordering = [
            'student__last_name',
            'student__first_name'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'schedule',
                    'student'
                ],
                name=(
                    'unique_student_'
                    'academic_test_schedule'
                )
            )
        ]

    def __str__(self):
        return (
            f'{self.student.username} - '
            f'{self.schedule}'
        )


# =========================================================
# ACADEMIC OMR PAPER
# =========================================================

class AcademicOMRPaper(models.Model):
    paper_token = models.UUIDField(
        default=uuid.uuid4,
        unique=True,
        editable=False,
    )

    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='omr_papers',
    )

    student = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='academic_omr_papers',
        limit_choices_to={
            'role': User.Role.STUDENT
        },
    )

    version = models.CharField(
        max_length=12,
        default='A',
    )

    is_active = models.BooleanField(
        default=True,
    )

    created_at = models.DateTimeField(
        auto_now_add=True,
    )

    updated_at = models.DateTimeField(
        auto_now=True,
    )

    class Meta:
        ordering = ['student__last_name', 'student__first_name', 'student__username']
        constraints = [
            models.UniqueConstraint(
                fields=['test', 'student'],
                name='unique_academic_omr_paper_per_student_test',
            )
        ]

    def __str__(self):
        return f'{self.test.title} - {self.student.username}'


# =========================================================
# ACADEMIC RESULT
# =========================================================

class AcademicResult(models.Model):
    test = models.ForeignKey(
        AcademicTest,
        on_delete=models.CASCADE,
        related_name='results'
    )

    student = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='academic_results',
        limit_choices_to={
            'role':
                User.Role.STUDENT
        }
    )

    score = models.PositiveIntegerField(
        default=0
    )

    total_items = models.PositiveIntegerField(
        default=0
    )

    processed_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        ordering = [
            '-processed_at'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'test',
                    'student'
                ],
                name=(
                    'unique_academic_'
                    'result_per_'
                    'student_test'
                )
            )
        ]

    @property
    def status(self):
        if (
            self.score
            >=
            self.test.qualifying_score
        ):
            return 'PASSED'

        return 'FAILED'

    def __str__(self):
        return (
            f'{self.student.username} - '
            f'{self.test.title}: '
            f'{self.score}'
        )

# =========================================================
# ACADEMIC RESULT ANSWER
# =========================================================

class AcademicResultAnswer(models.Model):
    """Per-item answer snapshot used by Academic Results & Analytics."""

    result = models.ForeignKey(
        AcademicResult,
        on_delete=models.CASCADE,
        related_name='answers',
    )

    question = models.ForeignKey(
        AcademicQuestion,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='result_answers',
    )

    question_order = models.PositiveIntegerField()

    selected_answer = models.CharField(
        max_length=1,
        blank=True,
        default='',
    )

    correct_answer = models.CharField(
        max_length=1,
        choices=[
            ('A', 'A'),
            ('B', 'B'),
            ('C', 'C'),
            ('D', 'D'),
        ],
    )

    is_correct = models.BooleanField(default=False)

    detection_status = models.CharField(
        max_length=30,
        blank=True,
        default='OK',
    )

    confidence = models.FloatField(
        null=True,
        blank=True,
    )

    bloom_level = models.CharField(
        max_length=20,
        blank=True,
        default='',
    )

    topic = models.CharField(
        max_length=150,
        blank=True,
        default='',
    )

    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['question_order']
        constraints = [
            models.UniqueConstraint(
                fields=['result', 'question_order'],
                name='unique_academic_result_answer_order',
            )
        ]

    def __str__(self):
        selected = self.selected_answer or '-'
        return f'{self.result_id} - Q{self.question_order}: {selected}'
