from django.contrib.auth.models import AbstractUser, UserManager as DjangoUserManager
from django.conf import settings
from django.core.files.storage import FileSystemStorage
from django.db import models
from pathlib import Path
from uuid import uuid4


def profile_photo_storage():
    # Photos are served through the authenticated profile endpoint, outside
    # the existing public MEDIA_ROOT and applicant document directories.
    return FileSystemStorage(location=getattr(
        settings, 'PROFILE_PHOTO_ROOT', Path(settings.BASE_DIR) / 'private_media',
    ))


def profile_photo_upload_to(instance, filename):
    return f'profile_photos/{instance.pk}/{uuid4().hex}.jpg'


# =========================================================
# DEPARTMENT
# =========================================================

class Department(models.Model):
    name = models.CharField(
        max_length=100
    )

    code = models.CharField(
        max_length=20,
        unique=True
    )

    def __str__(self):
        return (
            f'{self.code} - '
            f'{self.name}'
        )


class UserManager(DjangoUserManager):

    def create_superuser(
        self,
        username,
        email=None,
        password=None,
        **extra_fields
    ):
        extra_fields.setdefault(
            'is_staff',
            True
        )

        extra_fields.setdefault(
            'is_superuser',
            True
        )

        extra_fields.setdefault(
            'is_active',
            True
        )

        extra_fields['role'] = 'ADMIN'

        return super().create_superuser(
            username,
            email,
            password,
            **extra_fields
        )


# =========================================================
# USER
# =========================================================

class User(AbstractUser):

    class Role(models.TextChoices):
        ADMIN = (
            'ADMIN',
            'ICTD Administrator'
        )

        OSAS = (
            'OSAS',
            'OSAS Admission Officer'
        )

        DEPT_HEAD = (
            'DEPT_HEAD',
            'Department Head'
        )

        INSTRUCTOR = (
            'INSTRUCTOR',
            'Instructor'
        )

        STUDENT = (
            'STUDENT',
            'Student'
        )

        APPLICANT = (
            'APPLICANT',
            'Applicant'
        )

    objects = UserManager()

    role = models.CharField(
        max_length=20,
        choices=Role.choices,
        default=Role.STUDENT
    )

    department = models.ForeignKey(
        Department,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='users'
    )

    student_number = models.CharField(
        max_length=20,
        unique=True,
        null=True,
        blank=True,
    )

    school_email = models.EmailField(
        unique=True,
        null=True,
        blank=True,
    )

    # Separate from both the original account email and the student login email.
    recovery_email = models.EmailField(
        max_length=254,
        blank=True,
        default='',
    )

    profile_photo = models.ImageField(
        upload_to=profile_photo_upload_to,
        storage=profile_photo_storage,
        blank=True,
        default='',
    )

    def __str__(self):
        return (
            f'{self.username} '
            f'({self.role})'
        )


# =========================================================
# ADMIN ACTIVITY LOG
# =========================================================

class ActivityLog(models.Model):

    class ActionType(models.TextChoices):
        CREATED_ACCOUNT = (
            'CREATED_ACCOUNT',
            'Created account'
        )

        EDITED_ACCOUNT = (
            'EDITED_ACCOUNT',
            'Edited account'
        )

        DELETED_ACCOUNT = (
            'DELETED_ACCOUNT',
            'Deleted account'
        )

        CHANGED_ACCOUNT_STATUS = (
            'CHANGED_ACCOUNT_STATUS',
            'Changed account status'
        )

        UPDATED_SYSTEM_SETTINGS = (
            'UPDATED_SYSTEM_SETTINGS',
            'Updated system settings'
        )

        CREATED_RECORD = (
            'CREATED_RECORD',
            'Created record'
        )

        UPDATED_RECORD = (
            'UPDATED_RECORD',
            'Updated record'
        )

        DELETED_RECORD = (
            'DELETED_RECORD',
            'Deleted record'
        )

        # Reserved for later when the scanner/report flow is finalized.
        GENERATED_REPORT = (
            'GENERATED_REPORT',
            'Generated report'
        )

    actor = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='activity_logs'
    )

    action_type = models.CharField(
        max_length=40,
        choices=ActionType.choices
    )

    target_type = models.CharField(
        max_length=100,
        blank=True
    )

    target_id = models.CharField(
        max_length=100,
        blank=True
    )

    target_name = models.CharField(
        max_length=255,
        blank=True
    )

    description = models.TextField()

    metadata = models.JSONField(
        default=dict,
        blank=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        ordering = [
            '-created_at',
            '-id',
        ]

        indexes = [
            models.Index(
                fields=['-created_at']
            ),
            models.Index(
                fields=['action_type']
            ),
        ]

    def __str__(self):
        actor_name = (
            self.actor.username
            if self.actor
            else 'System'
        )

        return (
            f'{actor_name} - '
            f'{self.get_action_type_display()}'
        )




# =========================================================
# APPLICANT PROFILE
# =========================================================

class ApplicantProfile(models.Model):

    class Sex(models.TextChoices):
        MALE = (
            'MALE',
            'Male'
        )

        FEMALE = (
            'FEMALE',
            'Female'
        )

        PREFER_NOT_TO_SAY = (
            'PREFER_NOT_TO_SAY',
            'Prefer not to say'
        )

    class CivilStatus(models.TextChoices):
        SINGLE = (
            'SINGLE',
            'Single'
        )

        MARRIED = (
            'MARRIED',
            'Married'
        )

        WIDOWED = (
            'WIDOWED',
            'Widowed'
        )

        SEPARATED = (
            'SEPARATED',
            'Separated'
        )

        OTHER = (
            'OTHER',
            'Other'
        )

    class ApplicantType(models.TextChoices):
        FRESHMAN = (
            'FRESHMAN',
            'Freshman'
        )

        TRANSFEREE = (
            'TRANSFEREE',
            'Transferee'
        )

        OTHER = (
            'OTHER',
            'Other'
        )

    user = models.OneToOneField(
        User,
        on_delete=models.CASCADE,
        related_name='applicant_profile'
    )

    middle_name = models.CharField(
        max_length=100,
        blank=True
    )

    suffix = models.CharField(
        max_length=30,
        blank=True
    )

    birth_date = models.DateField()

    birth_place = models.CharField(
        max_length=150
    )

    sex = models.CharField(
        max_length=30,
        choices=Sex.choices
    )

    civil_status = models.CharField(
        max_length=20,
        choices=CivilStatus.choices,
        default=CivilStatus.SINGLE
    )

    nationality = models.CharField(
        max_length=80,
        default='Filipino'
    )

    mobile_number = models.CharField(
        max_length=30
    )

    address_line = models.CharField(
        max_length=200
    )

    barangay = models.CharField(
        max_length=100
    )

    city_municipality = models.CharField(
        max_length=100
    )

    province = models.CharField(
        max_length=100
    )

    postal_code = models.CharField(
        max_length=20
    )

    applicant_type = models.CharField(
        max_length=20,
        choices=ApplicantType.choices,
        default=ApplicantType.FRESHMAN
    )

    lrn = models.CharField(
        max_length=30,
        blank=True
    )

    last_school_attended = models.CharField(
        max_length=200
    )

    last_school_address = models.CharField(
        max_length=250,
        blank=True
    )

    year_graduated = models.CharField(
        max_length=20
    )

    guardian_name = models.CharField(
        max_length=150
    )

    guardian_relationship = models.CharField(
        max_length=80
    )

    guardian_contact_number = models.CharField(
        max_length=30
    )

    guardian_email = models.EmailField(
        blank=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    def __str__(self):
        full_name = (
            f'{self.user.first_name} '
            f'{self.user.last_name}'
        ).strip()

        return (
            full_name
            or self.user.username
        )


# =========================================================
# APPLICANT APPLICATION
# =========================================================

class ApplicantApplication(models.Model):

    class VerificationStatus(models.TextChoices):
        NOT_SUBMITTED = (
            'NOT_SUBMITTED',
            'Not Submitted'
        )

        FOR_VERIFICATION = (
            'FOR_VERIFICATION',
            'For Verification'
        )

        INCOMPLETE = (
            'INCOMPLETE',
            'Incomplete'
        )

        VERIFIED = (
            'VERIFIED',
            'Verified'
        )

    applicant = models.ForeignKey(
        User,
        on_delete=models.CASCADE,
        related_name='applicant_applications',
        limit_choices_to={
            'role': User.Role.APPLICANT
        }
    )

    intake = models.ForeignKey(
        'exams.AdmissionIntake',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='applicant_applications'
    )

    program = models.ForeignKey(
        'exams.AdmissionProgram',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='applicant_applications'
    )

    verification_status = models.CharField(
        max_length=30,
        choices=VerificationStatus.choices,
        default=VerificationStatus.NOT_SUBMITTED
    )

    submitted_at = models.DateTimeField(
        null=True,
        blank=True
    )

    verified_at = models.DateTimeField(
        null=True,
        blank=True
    )

    verified_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='verified_applications'
    )

    remarks = models.TextField(
        blank=True
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    updated_at = models.DateTimeField(
        auto_now=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=[
                    'applicant',
                    'intake',
                ],
                name='unique_applicant_per_intake'
            )
        ]

    def __str__(self):
        intake_title = (
            self.intake.title
            if self.intake
            else 'No Intake'
        )

        return (
            f'{self.applicant.username} - '
            f'{intake_title} - '
            f'{self.verification_status}'
        )


# =========================================================
# ADMISSION REQUIREMENT
# =========================================================

class AdmissionRequirement(models.Model):

    name = models.CharField(
        max_length=150
    )

    description = models.TextField(
        blank=True
    )

    is_required = models.BooleanField(
        default=True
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

    def __str__(self):
        return self.name


# =========================================================
# APPLICANT REQUIREMENT SUBMISSION
# =========================================================

class ApplicantRequirementSubmission(models.Model):

    class ReviewStatus(models.TextChoices):
        PENDING = (
            'PENDING',
            'Pending Review'
        )

        VALID = (
            'VALID',
            'Valid'
        )

        INVALID = (
            'INVALID',
            'Invalid'
        )

    application = models.ForeignKey(
        ApplicantApplication,
        on_delete=models.CASCADE,
        related_name='requirement_submissions'
    )

    requirement = models.ForeignKey(
        AdmissionRequirement,
        on_delete=models.CASCADE,
        related_name='submissions'
    )

    file = models.FileField(
        upload_to='admission_requirements/'
    )

    review_status = models.CharField(
        max_length=20,
        choices=ReviewStatus.choices,
        default=ReviewStatus.PENDING
    )

    remarks = models.TextField(
        blank=True
    )

    reviewed_by = models.ForeignKey(
        User,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='reviewed_requirement_submissions'
    )

    submitted_at = models.DateTimeField(
        auto_now=True
    )

    reviewed_at = models.DateTimeField(
        null=True,
        blank=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=[
                    'application',
                    'requirement',
                ],
                name='unique_requirement_per_application'
            )
        ]

    def __str__(self):
        return (
            f'{self.application.applicant.username} - '
            f'{self.requirement.name}'
        )
