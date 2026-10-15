import uuid
from datetime import timedelta

from django.conf import settings
from django.db import models
from django.utils import timezone


# =========================================================
# SUBJECT
# =========================================================

class Subject(models.Model):
    code = models.CharField(
        max_length=50
    )

    name = models.CharField(
        max_length=255
    )

    department = models.ForeignKey(
        'accounts.Department',
        on_delete=models.CASCADE,
        related_name='subjects',
        null=True,
        blank=True,
    )

    instructor = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='subjects_taught',
        limit_choices_to={
            'role': 'INSTRUCTOR',
        },
    )

    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='subjects_created',
    )

    # Legacy/display schedule text.
    # Kept so existing subjects and older screens continue to work.
    schedule = models.CharField(
        max_length=255,
        blank=True,
        default=''
    )

    # Structured recurring weekly schedule.
    # These fields drive the Instructor Dashboard weekly schedule.
    schedule_days = models.JSONField(
        default=list,
        blank=True,
    )

    schedule_start_time = models.TimeField(
        null=True,
        blank=True,
    )

    schedule_end_time = models.TimeField(
        null=True,
        blank=True,
    )

    # Invitation code is NO LONGER
    # generated automatically when
    # Instructor creates subject.
    invitation_code = models.CharField(
        max_length=6,
        unique=True,
        editable=False,
        null=True,
        blank=True,
    )

    # Stores when the current code expires.
    invitation_code_expires_at = models.DateTimeField(
        null=True,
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
            'code'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'department',
                    'code',
                ],
                name=(
                    'unique_subject_'
                    'code_per_department'
                ),
            )
        ]

    # =====================================================
    # CREATE RANDOM 6-CHARACTER CODE
    # =====================================================

    def create_random_invitation_code(self):
        while True:
            code = (
                uuid.uuid4()
                .hex[:6]
                .upper()
            )

            if not Subject.objects.filter(
                invitation_code=code
            ).exclude(
                pk=self.pk
            ).exists():
                return code

    # =====================================================
    # GENERATE / REGENERATE INVITATION CODE
    # =====================================================

    def generate_invitation_code(self):
        self.invitation_code = (
            self.create_random_invitation_code()
        )

        self.invitation_code_expires_at = (
            timezone.now()
            + timedelta(hours=12)
        )

        self.save(
            update_fields=[
                'invitation_code',
                'invitation_code_expires_at',
                'updated_at',
            ]
        )

        return self.invitation_code

    # =====================================================
    # CHECK IF CODE IS VALID
    # =====================================================

    @property
    def invitation_code_is_valid(self):
        if not self.invitation_code:
            return False

        if not self.invitation_code_expires_at:
            return False

        return (
            timezone.now()
            <
            self.invitation_code_expires_at
        )

    # =====================================================
    # CHECK IF CODE IS EXPIRED
    # =====================================================

    @property
    def invitation_code_is_expired(self):
        if not self.invitation_code:
            return False

        if not self.invitation_code_expires_at:
            return True

        return (
            timezone.now()
            >=
            self.invitation_code_expires_at
        )

    # =====================================================
    # CLEAR INVITATION CODE
    # =====================================================

    def clear_invitation_code(self):
        self.invitation_code = None
        self.invitation_code_expires_at = None

        self.save(
            update_fields=[
                'invitation_code',
                'invitation_code_expires_at',
                'updated_at',
            ]
        )

    # =====================================================
    # WEEKLY SCHEDULE HELPERS
    # =====================================================

    SCHEDULE_DAY_ORDER = [
        'MON',
        'TUE',
        'WED',
        'THU',
        'FRI',
        'SAT',
        'SUN',
    ]

    SCHEDULE_DAY_LABELS = {
        'MON': 'Mon',
        'TUE': 'Tue',
        'WED': 'Wed',
        'THU': 'Thu',
        'FRI': 'Fri',
        'SAT': 'Sat',
        'SUN': 'Sun',
    }

    @staticmethod
    def _friendly_schedule_time(value):
        if value is None:
            return ''

        display_hour = value.hour % 12

        if display_hour == 0:
            display_hour = 12

        period = (
            'AM'
            if value.hour < 12
            else 'PM'
        )

        return (
            f'{display_hour}:'
            f'{value.minute:02d} '
            f'{period}'
        )

    def build_schedule_summary(self):
        if (
            not self.schedule_days
            or self.schedule_start_time is None
            or self.schedule_end_time is None
        ):
            return self.schedule or ''

        selected_days = {
            str(day).strip().upper()
            for day in self.schedule_days
        }

        normalized_days = [
            day
            for day in self.SCHEDULE_DAY_ORDER
            if day in selected_days
        ]

        day_text = ', '.join(
            self.SCHEDULE_DAY_LABELS.get(
                day,
                day,
            )
            for day in normalized_days
        )

        start_text = (
            self._friendly_schedule_time(
                self.schedule_start_time
            )
        )

        end_text = (
            self._friendly_schedule_time(
                self.schedule_end_time
            )
        )

        return (
            f'{day_text} • '
            f'{start_text} - {end_text}'
        )

    # =====================================================
    # SAVE
    # =====================================================

    def save(
        self,
        *args,
        **kwargs
    ):
        self.code = (
            self.code
            .strip()
            .upper()
        )

        if isinstance(
            self.schedule_days,
            list,
        ):
            selected_days = {
                str(day).strip().upper()
                for day in self.schedule_days
            }

            self.schedule_days = [
                day
                for day in self.SCHEDULE_DAY_ORDER
                if day in selected_days
            ]

        if (
            self.schedule_days
            and self.schedule_start_time is not None
            and self.schedule_end_time is not None
        ):
            self.schedule = (
                self.build_schedule_summary()
            )

        # IMPORTANT:
        # We DO NOT automatically generate
        # an invitation code here anymore.

        super().save(
            *args,
            **kwargs
        )

    def __str__(self):
        return (
            f'{self.code} - '
            f'{self.name}'
        )


# =========================================================
# ENROLLMENT
# =========================================================

class Enrollment(models.Model):
    student = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='subject_enrollments',
        limit_choices_to={
            'role': 'STUDENT',
        },
    )

    subject = models.ForeignKey(
        Subject,
        on_delete=models.CASCADE,
        related_name='enrollments',
    )

    enrolled_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        ordering = [
            '-enrolled_at'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'student',
                    'subject',
                ],
                name='unique_student_subject',
            )
        ]

    def __str__(self):
        return (
            f'{self.student.username} - '
            f'{self.subject.code}'
        )


# =========================================================
# SUBJECT INVITATION
# =========================================================

class SubjectInvitation(models.Model):

    # =====================================================
    # INVITATION STATUS
    # =====================================================

    class Status(models.TextChoices):
        PENDING = (
            'PENDING',
            'Pending'
        )

        ACCEPTED = (
            'ACCEPTED',
            'Accepted'
        )

        REJECTED = (
            'REJECTED',
            'Rejected'
        )

    # =====================================================
    # SUBJECT
    # =====================================================

    subject = models.ForeignKey(
        Subject,
        on_delete=models.CASCADE,
        related_name='student_invitations',
    )

    # =====================================================
    # STUDENT RECEIVING THE INVITATION
    # =====================================================

    student = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='subject_invitations',
        limit_choices_to={
            'role': 'STUDENT',
        },
    )

    # =====================================================
    # PROFESSOR WHO SENT THE INVITATION
    # =====================================================

    invited_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='sent_subject_invitations',
        limit_choices_to={
            'role': 'INSTRUCTOR',
        },
    )

    # =====================================================
    # STATUS
    # =====================================================

    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.PENDING,
    )

    # =====================================================
    # DATES
    # =====================================================

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    responded_at = models.DateTimeField(
        null=True,
        blank=True,
    )

    class Meta:
        ordering = [
            '-created_at'
        ]

        constraints = [
            models.UniqueConstraint(
                fields=[
                    'subject',
                    'student',
                ],
                condition=models.Q(
                    status='PENDING'
                ),
                name=(
                    'unique_pending_'
                    'subject_invitation'
                ),
            )
        ]

    # =====================================================
    # ACCEPT INVITATION
    # =====================================================

    def accept(self):
        if (
            self.status
            != self.Status.PENDING
        ):
            return False

        Enrollment.objects.get_or_create(
            student=self.student,
            subject=self.subject,
        )

        self.status = (
            self.Status.ACCEPTED
        )

        self.responded_at = (
            timezone.now()
        )

        self.save(
            update_fields=[
                'status',
                'responded_at',
            ]
        )

        return True

    # =====================================================
    # REJECT INVITATION
    # =====================================================

    def reject(self):
        if (
            self.status
            != self.Status.PENDING
        ):
            return False

        self.status = (
            self.Status.REJECTED
        )

        self.responded_at = (
            timezone.now()
        )

        self.save(
            update_fields=[
                'status',
                'responded_at',
            ]
        )

        return True

    def __str__(self):
        return (
            f'{self.student.username} - '
            f'{self.subject.code} - '
            f'{self.status}'
        )