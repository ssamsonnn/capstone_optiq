from io import BytesIO

from accounts.permissions import IsOSASOrAdmin, IsApplicant, IsDepartmentHead, IsInstructor

from django.db import models
from django.db.models import Count
from django.db import transaction
from django.http import HttpResponse
from django.utils import timezone

from rest_framework import (
    generics,
    permissions,
    status,
)

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.exceptions import PermissionDenied
from rest_framework.parsers import MultiPartParser, FormParser, JSONParser

from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas
from reportlab.platypus import (
    SimpleDocTemplate,
    Paragraph,
    Spacer,
    PageBreak,
    KeepTogether,
    Image as PlatypusImage,
    HRFlowable,
)

from xml.sax.saxutils import escape

import math

from accounts.models import User, ApplicantApplication

from subjects.models import (
    Subject,
    Enrollment,
)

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
    AcademicOMRPaper,
    AcademicResult,
    AcademicTestSection,
)

from .serializers import (
    # Admission
    SchoolBrandingSerializer,
    AdmissionIntakeSerializer,
    AdmissionExamSerializer,
    AdmissionExamScheduleSerializer,
    AdmissionExamBookingSerializer,
    QuestionSerializer,
    AdmissionResultSerializer,
    ApplicantAdmissionResultSerializer,
    AdmissionExamSectionSerializer,
    AdmissionProgramMasterSerializer,
    AdmissionProgramSerializer,
    AdmissionProgramQualificationCriterionSerializer,

    # Academic
    AcademicTestSerializer,
    AcademicBloomBlueprintSerializer,
    AcademicQuestionBankItemSerializer,
    AcademicQuestionSerializer,
    AcademicTestScheduleSerializer,
    AcademicTestParticipantSerializer,
    AcademicResultSerializer,
    AcademicResultDetailSerializer,
    AcademicTestSectionSerializer,
)

from .bloom_classifier import CLASSIFIER_VERSION, classify_bloom_question

from .omr import draw_admission_omr_pages
from .academic_omr import draw_academic_omr_pages
from .answer_key_parser import (
    STANDARDIZED_ADMISSION_PROFILE,
    parse_flexible_answer_key,
)



from .standardized_scoring import (
    StandardizedScoringError,
    score_standardized_pages,
    validate_standardized_scan_context,
    attach_percentile_and_stanine,
    STANDARDIZED_SECTION_TITLES,
)


def _ensure_standardized_admission_sections(exam):
    """Create the built-in standardized section map when an exam has none.

    The purchased standardized answer document already defines its sections, so
    OSAS should not manually encode them in the normal admission workflow.
    Existing custom sections are left untouched for the backup/custom OMR flow.
    """
    existing = list(exam.sections.all().order_by('order'))
    if existing:
        return existing

    AdmissionExamSection.objects.bulk_create([
        AdmissionExamSection(
            exam=exam,
            title=item['title'],
            instructions='',
            order=item['order'],
        )
        for item in STANDARDIZED_ADMISSION_PROFILE
    ])

    return list(exam.sections.all().order_by('order'))


# =========================================================
# =========================================================
# GENERAL HELPERS
# =========================================================
# =========================================================


def _get_full_name(user):
    if user is None:
        return ''

    first_name = (
        user.first_name or ''
    ).strip()

    last_name = (
        user.last_name or ''
    ).strip()

    full_name = (
        f'{first_name} '
        f'{last_name}'
    ).strip()

    if full_name:
        return full_name

    return user.username


def _normalize_text_file(content):
    return (
        content
        .replace('\r\n', '\n')
        .replace('\r', '\n')
    )


# =========================================================
# QUESTION TXT PARSER
# =========================================================

def _parse_question_blocks(content):
    """
    Expected format:

    1. What is HTML?
    A. Choice A
    B. Choice B
    C. Choice C
    D. Choice D
    ANSWER: A

    Bloom's Taxonomy is detected automatically for academic
    questions. Older BLOOM: lines are accepted but ignored.

    2. Next question?
    A. Choice A
    B. Choice B
    C. Choice C
    D. Choice D
    ANSWER: B
    """

    content = (
        _normalize_text_file(
            content
        )
    )

    blocks = []

    current_block = []

    for line in content.split('\n'):
        stripped = line.strip()

        if not stripped:
            if current_block:
                blocks.append(
                    current_block
                )

                current_block = []

            continue

        current_block.append(
            stripped
        )

    if current_block:
        blocks.append(
            current_block
        )

    parsed_questions = []

    for block in blocks:
        if len(block) < 6:
            continue

        question_line = (
            block[0]
        )

        if (
            '.' in question_line
            and
            question_line
            .split('.', 1)[0]
            .strip()
            .isdigit()
        ):
            question_text = (
                question_line
                .split('.', 1)[1]
                .strip()
            )

        else:
            question_text = (
                question_line
                .strip()
            )

        choice_map = {
            'A': '',
            'B': '',
            'C': '',
            'D': '',
        }

        correct_answer = ''

        for line in block[1:]:
            upper_line = (
                line.upper()
            )

            if (
                upper_line
                .startswith('A.')
            ):
                choice_map['A'] = (
                    line[2:]
                    .strip()
                )

            elif (
                upper_line
                .startswith('B.')
            ):
                choice_map['B'] = (
                    line[2:]
                    .strip()
                )

            elif (
                upper_line
                .startswith('C.')
            ):
                choice_map['C'] = (
                    line[2:]
                    .strip()
                )

            elif (
                upper_line
                .startswith('D.')
            ):
                choice_map['D'] = (
                    line[2:]
                    .strip()
                )

            elif (
                upper_line
                .startswith('ANSWER:')
            ):
                correct_answer = (
                    line
                    .split(':', 1)[1]
                    .strip()
                    .upper()
                )

            # BLOOM: lines from older TXT files are intentionally
            # ignored. EvalSmart now classifies Bloom automatically.

        if not question_text:
            continue

        if not all(
            choice_map.values()
        ):
            continue

        if correct_answer not in [
            'A',
            'B',
            'C',
            'D',
        ]:
            continue

        parsed_questions.append({
            'question_text':
                question_text,

            'choice_a':
                choice_map['A'],

            'choice_b':
                choice_map['B'],

            'choice_c':
                choice_map['C'],

            'choice_d':
                choice_map['D'],

            'correct_answer':
                correct_answer,
        })

    return parsed_questions


# =========================================================
# UPLOADED TXT READER
# =========================================================

def _read_uploaded_txt(
    uploaded_file
):
    if uploaded_file is None:
        return (
            None,
            'No file uploaded.'
        )

    if not (
        uploaded_file
        .name
        .lower()
        .endswith('.txt')
    ):
        return (
            None,
            'Only .txt files are allowed.'
        )

    try:
        content = (
            uploaded_file
            .read()
            .decode(
                'utf-8'
            )
        )

    except UnicodeDecodeError:
        return (
            None,
            'The text file must use '
            'UTF-8 encoding.'
        )

    parsed = (
        _parse_question_blocks(
            content
        )
    )

    if not parsed:
        return (
            None,
            'No valid questions were '
            'found in the file.'
        )

    return (
        parsed,
        None
    )


# =========================================================
# =========================================================
# PDF HELPERS
# =========================================================
# =========================================================


def _draw_registration_marks(
    pdf,
    width,
    height,
):
    mark_size = 10

    pdf.rect(
        30,
        height - 30,
        mark_size,
        mark_size,
        fill=1,
    )

    pdf.rect(
        width - 40,
        height - 30,
        mark_size,
        mark_size,
        fill=1,
    )

    pdf.rect(
        30,
        30,
        mark_size,
        mark_size,
        fill=1,
    )

    pdf.rect(
        width - 40,
        30,
        mark_size,
        mark_size,
        fill=1,
    )


def _draw_answer_sheet(
    pdf,
    questions,
    width,
    height,
    start_y,
):
    y = start_y

    bubble_radius = 7

    x_number = 70

    x_a = 145
    x_b = 220
    x_c = 295
    x_d = 370

    def draw_headers(
        current_y
    ):
        pdf.setFont(
            'Helvetica-Bold',
            9,
        )

        pdf.drawString(
            x_a - 4,
            current_y + 18,
            'A',
        )

        pdf.drawString(
            x_b - 4,
            current_y + 18,
            'B',
        )

        pdf.drawString(
            x_c - 4,
            current_y + 18,
            'C',
        )

        pdf.drawString(
            x_d - 4,
            current_y + 18,
            'D',
        )

    draw_headers(y)

    for question in questions:
        if y < 70:
            pdf.showPage()

            _draw_registration_marks(
                pdf,
                width,
                height,
            )

            y = (
                height - 70
            )

            draw_headers(y)

        pdf.setFont(
            'Helvetica',
            9,
        )

        pdf.drawString(
            x_number,
            y - 3,
            f'{question.order}.',
        )

        for x, label in [
            (x_a, 'A'),
            (x_b, 'B'),
            (x_c, 'C'),
            (x_d, 'D'),
        ]:
            pdf.circle(
                x,
                y,
                bubble_radius,
                stroke=1,
                fill=0,
            )

            pdf.setFont(
                'Helvetica',
                7,
            )

            pdf.drawCentredString(
                x,
                y - 2.5,
                label,
            )

        y -= 24


# =========================================================
# =========================================================
# ADMISSION EXAM
# =========================================================
# =========================================================



# =========================================================
# SCHOOL / INSTITUTION BRANDING
# =========================================================

def _get_school_branding():
    return SchoolBranding.get_solo()


def _branding_logo_path(branding):
    if not branding.logo:
        return None

    try:
        return branding.logo.path
    except Exception:
        return None


class SchoolBrandingView(APIView):
    permission_classes = [IsOSASOrAdmin]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def get_object(self):
        return _get_school_branding()

    def get(self, request):
        branding = self.get_object()
        serializer = SchoolBrandingSerializer(
            branding,
            context={'request': request},
        )
        return Response(serializer.data)

    def patch(self, request):
        branding = self.get_object()
        serializer = SchoolBrandingSerializer(
            branding,
            data=request.data,
            partial=True,
            context={'request': request},
        )
        serializer.is_valid(raise_exception=True)
        branding = serializer.save(updated_by=request.user)

        remove_logo = str(
            request.data.get('remove_logo', '')
        ).strip().lower() in {'1', 'true', 'yes', 'on'}

        if remove_logo and branding.logo:
            branding.logo.delete(save=False)
            branding.logo = None
            branding.save(update_fields=['logo', 'updated_at'])

        return Response(
            SchoolBrandingSerializer(
                branding,
                context={'request': request},
            ).data
        )

    def put(self, request):
        return self.patch(request)

    def post(self, request):
        return self.patch(request)


# =========================================================
# ADMISSION INTAKE LIST / CREATE
# =========================================================

class AdmissionIntakeListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = AdmissionIntakeSerializer

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        return (
            AdmissionIntake.objects
            .select_related(
                'created_by'
            )
            .prefetch_related(
                'requirements'
            )
            .all()
            .order_by(
                '-created_at'
            )
        )

    def perform_create(
        self,
        serializer,
    ):
        serializer.save(
            created_by=self.request.user
        )


# =========================================================
# ADMISSION INTAKE DETAIL / EDIT / DELETE
# =========================================================

class AdmissionIntakeDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = AdmissionIntakeSerializer

    permission_classes = [
        IsOSASOrAdmin,
    ]

    queryset = (
        AdmissionIntake.objects
        .select_related(
            'created_by'
        )
        .prefetch_related(
            'requirements'
        )
        .all()
    )

# =========================================================
# ADMISSION PROGRAM MASTER LIST / CREATE
# =========================================================

class AdmissionProgramMasterListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionProgramMasterSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        queryset = (
            AdmissionProgramMaster.objects
            .select_related(
                'department'
            )
            .all()
        )

        department_id = (
            self.request
            .query_params
            .get(
                'department'
            )
        )

        is_active = (
            self.request
            .query_params
            .get(
                'is_active'
            )
        )

        available_only = (
            self.request
            .query_params
            .get(
                'available_only'
            )
        )

        if department_id:
            queryset = queryset.filter(
                department_id=department_id
            )

        if is_active is not None:
            normalized = (
                str(is_active)
                .strip()
                .lower()
            )

            if normalized in [
                'true',
                '1',
                'yes',
            ]:
                queryset = queryset.filter(
                    is_active=True
                )

            elif normalized in [
                'false',
                '0',
                'no',
            ]:
                queryset = queryset.filter(
                    is_active=False
                )

        if available_only is not None:
            normalized_available = (
                str(available_only)
                .strip()
                .lower()
            )

            if normalized_available in [
                'true',
                '1',
                'yes',
            ]:
                queryset = queryset.exclude(
                    admission_programs__isnull=False
                )

        return queryset.order_by(
            'department__code',
            'name',
        )


# =========================================================
# ADMISSION PROGRAM MASTER DETAIL / EDIT / DELETE
# =========================================================

class AdmissionProgramMasterDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionProgramMasterSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    queryset = (
        AdmissionProgramMaster.objects
        .select_related(
            'department'
        )
        .all()
    )


# =========================================================
# ADMISSION PROGRAM LIST / CREATE
# =========================================================

class AdmissionProgramListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionProgramSerializer
    )

    def get_permissions(self):
        if self.request.method == 'POST':
            permission_classes = [
                IsOSASOrAdmin,
            ]
        else:
            permission_classes = [
                permissions.IsAuthenticated,
            ]

        return [
            permission()
            for permission in permission_classes
        ]

    def get_queryset(self):
        queryset = (
            AdmissionProgram.objects
            .select_related(
                'master_program',
                'department'
            )
            .prefetch_related(
                'qualification_criteria',
                'qualification_criteria__section',
                'qualification_criteria__section__exam',
            )
            .all()
        )

        department_id = (
            self.request
            .query_params
            .get(
                'department'
            )
        )

        is_active = (
            self.request
            .query_params
            .get(
                'is_active'
            )
        )

        if department_id:
            queryset = queryset.filter(
                department_id=department_id
            )

        user = self.request.user

        if (
            getattr(user, 'role', None)
            == User.Role.APPLICANT
        ):
            # Applicants may only see programs that
            # OSAS/Admin has made active for admission.
            queryset = queryset.filter(
                is_active=True
            )

        elif is_active is not None:
            normalized = (
                str(is_active)
                .strip()
                .lower()
            )

            if normalized in [
                'true',
                '1',
                'yes',
            ]:
                queryset = queryset.filter(
                    is_active=True
                )

            elif normalized in [
                'false',
                '0',
                'no',
            ]:
                queryset = queryset.filter(
                    is_active=False
                )

        return queryset.order_by(
            'department__code',
            'code',
        )


# =========================================================
# ADMISSION PROGRAM DETAIL / EDIT / DELETE
# =========================================================

class AdmissionProgramDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionProgramSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    queryset = (
        AdmissionProgram.objects
        .select_related(
            'master_program',
            'department'
        )
        .prefetch_related(
            'qualification_criteria',
            'qualification_criteria__section',
            'qualification_criteria__section__exam',
        )
        .all()
    )


# =========================================================
# ADMISSION PROGRAM QUALIFICATION CRITERIA LIST / CREATE
# =========================================================

class AdmissionProgramQualificationCriterionListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionProgramQualificationCriterionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        queryset = (
            AdmissionProgramQualificationCriterion.objects
            .select_related(
                'program',
                'program__department',
                'section',
                'section__exam',
            )
            .all()
        )

        program_id = (
            self.request
            .query_params
            .get(
                'program'
            )
        )

        exam_id = (
            self.request
            .query_params
            .get(
                'exam'
            )
        )

        if program_id:
            queryset = queryset.filter(
                program_id=program_id
            )

        if exam_id:
            queryset = queryset.filter(
                section__exam_id=exam_id
            )

        return queryset.order_by(
            'program__code',
            'section__exam__title',
            'section__order',
            'section__title',
        )


# =========================================================
# ADMISSION PROGRAM QUALIFICATION CRITERION DETAIL
# =========================================================

class AdmissionProgramQualificationCriterionDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionProgramQualificationCriterionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    queryset = (
        AdmissionProgramQualificationCriterion.objects
        .select_related(
            'program',
            'program__department',
            'section',
            'section__exam',
        )
        .all()
    )



# =========================================================
# DEPARTMENT HEAD - PROGRAM REQUIRED STANINE
# =========================================================

class DepartmentProgramStanineListView(APIView):
    permission_classes = [IsDepartmentHead]

    def get(self, request):
        if request.user.department_id is None:
            return Response(
                {'error': 'Department Head account has no department assigned.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        programs = (
            AdmissionProgram.objects
            .filter(
                department_id=request.user.department_id,
                is_active=True,
            )
            .select_related('department')
            .order_by('code', 'name')
        )

        return Response([
            {
                'id': program.id,
                'code': program.code,
                'name': program.name,
                'department_id': program.department_id,
                'department_code': program.department.code,
                'department_name': program.department.name,
                'required_stanine': program.required_stanine,
                'required_sections': program.required_standardized_sections or [],
                'available_sections': STANDARDIZED_SECTION_TITLES,
            }
            for program in programs
        ])


class DepartmentProgramStanineDetailView(APIView):
    permission_classes = [IsDepartmentHead]

    def patch(self, request, program_id):
        if request.user.department_id is None:
            return Response(
                {'error': 'Department Head account has no department assigned.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            program = AdmissionProgram.objects.select_related('department').get(
                id=program_id,
                department_id=request.user.department_id,
            )
        except AdmissionProgram.DoesNotExist:
            return Response(
                {'error': 'Program not found in your department.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        if 'required_sections' in request.data:
            raw_sections = request.data.get('required_sections')
            if not isinstance(raw_sections, list):
                return Response(
                    {'error': 'Required sections must be a list.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            normalized_allowed = {
                ' '.join(title.upper().split()): title
                for title in STANDARDIZED_SECTION_TITLES
            }
            cleaned_sections = []
            invalid_sections = []
            for value in raw_sections:
                normalized = ' '.join(str(value or '').upper().split())
                canonical = normalized_allowed.get(normalized)
                if canonical is None:
                    invalid_sections.append(str(value))
                elif canonical not in cleaned_sections:
                    cleaned_sections.append(canonical)

            if invalid_sections:
                return Response(
                    {
                        'error': (
                            'Unknown standardized section(s): ' +
                            ', '.join(invalid_sections)
                        )
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            program.required_standardized_sections = cleaned_sections

        if 'required_stanine' in request.data:
            raw_value = request.data.get('required_stanine')

            if raw_value in (None, ''):
                program.required_stanine = None
            else:
                try:
                    required_stanine = int(str(raw_value).strip())
                except (TypeError, ValueError):
                    return Response(
                        {'error': 'Required stanine must be a whole number from 1 to 9.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                if required_stanine < 1 or required_stanine > 9:
                    return Response(
                        {'error': 'Required stanine must be from 1 to 9.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                program.required_stanine = required_stanine

        program.save(
            update_fields=[
                'required_stanine',
                'required_standardized_sections',
            ]
        )

        return Response({
            'id': program.id,
            'code': program.code,
            'name': program.name,
            'department_id': program.department_id,
            'department_code': program.department.code,
            'department_name': program.department.name,
            'required_stanine': program.required_stanine,
            'required_sections': program.required_standardized_sections or [],
            'available_sections': STANDARDIZED_SECTION_TITLES,
        })


# =========================================================
# ADMISSION EXAM LIST / CREATE
# =========================================================

class AdmissionExamListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionExamSerializer
    )

    def get_permissions(self):
        if self.request.method == 'POST':
            permission_classes = [
                IsOSASOrAdmin,
            ]
        else:
            permission_classes = [
                permissions.IsAuthenticated,
            ]

        return [
            permission()
            for permission in permission_classes
        ]

    def get_queryset(self):
        return (
            AdmissionExam.objects
            .select_related(
                'created_by'
            )
            .all()
            .order_by(
                '-created_at'
            )
        )

    def perform_create(
        self,
        serializer,
    ):
        exam = serializer.save(
            created_by=
                self.request.user
        )

        # Standardized admission sheets already have a fixed section layout.
        # Create it automatically; OSAS does not need to encode sections.
        _ensure_standardized_admission_sections(exam)


# =========================================================
# ADMISSION EXAM DETAIL
# =========================================================

class AdmissionExamDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionExamSerializer
    )

    def get_permissions(self):
        if self.request.method in [
            'PUT',
            'PATCH',
            'DELETE',
        ]:
            permission_classes = [
                IsOSASOrAdmin,
            ]
        else:
            permission_classes = [
                permissions.IsAuthenticated,
            ]

        return [
            permission()
            for permission in permission_classes
        ]

    queryset = (
        AdmissionExam.objects
        .select_related(
            'created_by'
        )
        .all()
    )


# =========================================================
# ADMISSION UPLOAD / REPLACE QUESTIONS
# =========================================================

class UploadQuestionsView(
    APIView
):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    def post(
        self,
        request,
        exam_id,
    ):
        try:
            exam = (
                AdmissionExam.objects
                .get(
                    id=exam_id
                )
            )

        except AdmissionExam.DoesNotExist:
            return Response(
                {
                    'error':
                        'Exam not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        uploaded_file = (
            request.FILES.get(
                'file'
            )
        )

        parsed, error = (
            _read_uploaded_txt(
                uploaded_file
            )
        )

        if error:
            return Response(
                {
                    'error': error
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        questions = []

        for index, item in enumerate(
            parsed,
            start=1,
        ):
            questions.append(
                Question(
                    exam=exam,

                    question_text=
                        item[
                            'question_text'
                        ],

                    choice_a=
                        item[
                            'choice_a'
                        ],

                    choice_b=
                        item[
                            'choice_b'
                        ],

                    choice_c=
                        item[
                            'choice_c'
                        ],

                    choice_d=
                        item[
                            'choice_d'
                        ],

                    correct_answer=
                        item[
                            'correct_answer'
                        ],

                    order=index,
                )
            )

        # Only replace after the file
        # has passed validation.
        exam.questions.all().delete()

        Question.objects.bulk_create(
            questions
        )

        saved_questions = (
            Question.objects
            .filter(
                exam=exam
            )
            .order_by(
                'order'
            )
        )

        serializer = (
            QuestionSerializer(
                saved_questions,
                many=True,
            )
        )

        return Response(
            serializer.data,
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# ADMISSION FLEXIBLE ANSWER KEY
# =========================================================


def _admission_answer_key_payload(exam):
    data = exam.answer_key or {}

    return {
        'exam_id': exam.id,
        'exam_title': exam.title,
        'has_answer_key': bool(data.get('total_answers')),
        'source_name': exam.answer_key_source_name or '',
        'updated_at': (
            exam.answer_key_updated_at.isoformat()
            if exam.answer_key_updated_at
            else None
        ),
        'total_answers': int(data.get('total_answers') or 0),
        'sections': data.get('sections') or [],
        'warnings': data.get('warnings') or [],
    }


class AdmissionAnswerKeyView(APIView):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get(self, request, exam_id):
        try:
            exam = AdmissionExam.objects.get(id=exam_id)
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        return Response(
            _admission_answer_key_payload(exam),
            status=status.HTTP_200_OK,
        )

    def delete(self, request, exam_id):
        try:
            exam = AdmissionExam.objects.get(id=exam_id)
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        exam.answer_key = {}
        exam.answer_key_source_name = ''
        exam.answer_key_updated_at = None
        exam.save(
            update_fields=[
                'answer_key',
                'answer_key_source_name',
                'answer_key_updated_at',
            ]
        )

        return Response(status=status.HTTP_204_NO_CONTENT)


class AdmissionAnswerKeyUploadView(APIView):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    parser_classes = [
        MultiPartParser,
        FormParser,
    ]

    def post(self, request, exam_id):
        try:
            exam = (
                AdmissionExam.objects
                .prefetch_related('sections')
                .get(id=exam_id)
            )
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        uploaded_file = request.FILES.get('file')

        if uploaded_file is None:
            return Response(
                {'error': 'Please attach a TXT answer key file.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        file_name = uploaded_file.name or 'answer_key.txt'

        if not file_name.lower().endswith('.txt'):
            return Response(
                {'error': 'Answer key file must be a .txt file.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        raw_bytes = uploaded_file.read()

        try:
            content = raw_bytes.decode('utf-8-sig')
        except UnicodeDecodeError:
            try:
                content = raw_bytes.decode('latin-1')
            except UnicodeDecodeError:
                return Response(
                    {'error': 'The TXT file encoding could not be read.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        sections = _ensure_standardized_admission_sections(exam)

        configured_sections = [
            {
                'id': section.id,
                'title': section.title,
                'order': section.order,
            }
            for section in sections
        ]

        parsed = parse_flexible_answer_key(
            content,
            configured_sections,
        )

        commit_value = str(
            request.data.get('commit', 'false')
        ).strip().lower()

        should_commit = commit_value in {
            '1',
            'true',
            'yes',
            'save',
            'commit',
        }

        response_data = {
            'exam_id': exam.id,
            'exam_title': exam.title,
            'source_name': file_name,
            **parsed,
        }

        if not should_commit:
            return Response(
                response_data,
                status=status.HTTP_200_OK,
            )

        if not parsed.get('can_save'):
            return Response(
                response_data,
                status=status.HTTP_400_BAD_REQUEST,
            )

        exam.answer_key = {
            'version': 1,
            'total_answers': parsed['total_answers'],
            'sections': parsed['sections'],
            'warnings': parsed.get('warnings') or [],
        }
        exam.answer_key_source_name = file_name
        exam.answer_key_updated_at = timezone.now()
        exam.save(
            update_fields=[
                'answer_key',
                'answer_key_source_name',
                'answer_key_updated_at',
            ]
        )

        return Response(
            _admission_answer_key_payload(exam),
            status=status.HTTP_201_CREATED,
        )


class AdmissionExamSectionListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionExamSectionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):

        return (
            AdmissionExamSection.objects
            .filter(
                exam_id=self.kwargs['exam_id']
            )
            .order_by('order')
        )

    def perform_create(
        self,
        serializer,
    ):

        exam = AdmissionExam.objects.get(
            id=self.kwargs['exam_id']
        )

        serializer.save(
            exam=exam
        )

class AdmissionExamSectionDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionExamSectionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):

        return AdmissionExamSection.objects.all()

    def perform_update(
        self,
        serializer,
    ):

        serializer.save()

    def perform_destroy(
        self,
        instance,
    ):

        instance.delete()
# =========================================================
# ADMISSION QUESTION LIST
# =========================================================

class QuestionListView(
    generics.ListAPIView
):
    serializer_class = (
        QuestionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        return (
            Question.objects
            .filter(
                exam_id=
                    self.kwargs[
                        'exam_id'
                    ]
            )
            .order_by(
                'order'
            )
        )


# =========================================================
# ADMISSION QUESTION CREATE
# =========================================================

class QuestionCreateView(
    generics.CreateAPIView
):
    queryset = (
        Question.objects.all()
    )

    serializer_class = (
        QuestionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]


# =========================================================
# ADMISSION QUESTION DETAIL
# =========================================================

class QuestionDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    queryset = (
        Question.objects.all()
    )

    serializer_class = (
        QuestionSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]


# =========================================================
# ADMISSION RESULTS
# =========================================================

class AdmissionResultListCreateView(
    generics.ListAPIView
):
    serializer_class = (
        AdmissionResultSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        queryset = (
            AdmissionResult.objects
            .select_related(
                'exam',
                'exam__intake',
                'applicant',
            )
            .prefetch_related(
                'answers',
                'answers__question',
                'answers__question__section',
                'exam__sections',
                'exam__questions',
            )
            .all()
        )

        exam_id = (
            self.request
            .query_params
            .get('exam')
        )

        if exam_id:
            queryset = queryset.filter(
                exam_id=exam_id
            )

        return queryset.order_by(
            '-processed_at'
        )

    def list(
        self,
        request,
        *args,
        **kwargs,
    ):
        queryset = list(
            self.filter_queryset(
                self.get_queryset()
            )
        )

        result_status = (
            request.query_params
            .get('status')
        )

        if result_status:
            normalized_status = (
                str(result_status)
                .strip()
                .upper()
            )

            queryset = [
                result
                for result in queryset
                if result.qualification_status
                == normalized_status
            ]

        serializer = self.get_serializer(
            queryset,
            many=True,
        )

        return Response(
            serializer.data,
            status=status.HTTP_200_OK,
        )

class AdmissionResultDetailView(
    generics.RetrieveAPIView
):
    serializer_class = (
        AdmissionResultSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        
        return (
            AdmissionResult.objects
            .select_related(
                'exam',
                'exam__intake',
                'applicant',
            )
            .prefetch_related(
                'answers',
                'answers__question',
                'answers__question__section',
                'exam__sections',
                'exam__questions',
            )
            .all()
        )

class ProcessAdmissionResultView(APIView):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    @transaction.atomic
    def post(
        self,
        request,
        exam_id,
    ):
        try:
            exam = AdmissionExam.objects.get(
                id=exam_id,
            )
        except AdmissionExam.DoesNotExist:
            return Response(
                {
                    'error': 'Admission exam not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        applicant_id = request.data.get(
            'applicant'
        )

        answers_data = request.data.get(
            'answers',
            [],
        )

        if not applicant_id:
            return Response(
                {
                    'error': 'Applicant is required.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            applicant = User.objects.get(
                id=applicant_id,
                role=User.Role.APPLICANT,
            )
        except User.DoesNotExist:
            return Response(
                {
                    'error': 'Applicant not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        schedule_id = request.data.get('schedule')
        if schedule_id:
            try:
                schedule = AdmissionExamSchedule.objects.get(
                    id=schedule_id,
                    exam=exam,
                )
            except AdmissionExamSchedule.DoesNotExist:
                return Response(
                    {'error': 'Selected exam schedule was not found.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            if not schedule.bookings.filter(
                applicant=applicant,
            ).exists():
                return Response(
                    {
                        'error': (
                            'Applicant is not booked for the selected '
                            'exam schedule.'
                        )
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

        questions = list(
            exam.questions
            .all()
            .order_by('order')
        )

        if not questions:
            return Response(
                {
                    'error':
                        'This admission exam has no questions.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        submitted_answers = {}

        for answer in answers_data:
            question_id = answer.get(
                'question'
            )

            selected_answer = answer.get(
                'selected_answer'
            )

            if selected_answer:
                selected_answer = (
                    str(selected_answer)
                    .strip()
                    .upper()
                )

                if selected_answer not in [
                    'A',
                    'B',
                    'C',
                    'D',
                ]:
                    selected_answer = None

            submitted_answers[
                str(question_id)
            ] = selected_answer

        score = 0
        answer_records = []

        result, created = (
            AdmissionResult.objects
            .update_or_create(
                exam=exam,
                applicant=applicant,
                defaults={
                    'score': 0,
                    'total_items': len(questions),
                },
            )
        )

        # Rescan = replace previous answers.
        result.answers.all().delete()

        for question in questions:
            selected_answer = (
                submitted_answers.get(
                    str(question.id)
                )
            )

            is_correct = (
                selected_answer is not None
                and selected_answer
                == question.correct_answer
            )

            if is_correct:
                score += 1

            answer_records.append(
                AdmissionResultAnswer(
                    result=result,
                    question=question,
                    selected_answer=selected_answer,
                    is_correct=is_correct,
                )
            )

        AdmissionResultAnswer.objects.bulk_create(
            answer_records
        )

        result.score = score
        result.total_items = len(
            questions
        )
        result.save()

        serializer = AdmissionResultSerializer(
            result
        )

        return Response(
            {
                'message': (
                    'Admission result processed successfully.'
                    if created
                    else
                    'Admission result rescanned and updated successfully.'
                ),
                'result': serializer.data,
            },
            status=status.HTTP_200_OK,
        )



def _standardized_program_for_applicant(exam, applicant):
    if exam.intake_id is None:
        raise StandardizedScoringError(
            'Admission exam is not linked to an admission intake.',
            code='ADMISSION_INTAKE_NOT_CONFIGURED',
        )

    application = (
        ApplicantApplication.objects
        .select_related('program')
        .filter(
            applicant=applicant,
            intake=exam.intake,
        )
        .first()
    )

    if application is None:
        raise StandardizedScoringError(
            'Applicant has no application for this admission intake.',
            code='APPLICANT_APPLICATION_NOT_FOUND',
        )

    if application.program is None:
        raise StandardizedScoringError(
            'Applicant has not selected an admission program.',
            code='APPLICANT_PROGRAM_NOT_SELECTED',
        )

    program = application.program
    required_sections = program.required_standardized_sections or []
    if not required_sections:
        raise StandardizedScoringError(
            'The Department Head has not selected the standardized sections required for this program.',
            code='PROGRAM_SECTIONS_NOT_CONFIGURED',
        )

    return program, required_sections


class AdmissionStandardizedScorePreviewView(APIView):
    permission_classes = [IsOSASOrAdmin]

    def post(self, request, exam_id):
        try:
            exam = AdmissionExam.objects.get(id=exam_id)
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Admission exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        applicant_id = request.data.get('applicant')
        schedule_id = request.data.get('schedule')
        pages = request.data.get('pages') or []

        if not applicant_id or not schedule_id:
            return Response(
                {'error': 'Applicant and exam schedule are required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            schedule = AdmissionExamSchedule.objects.get(
                id=schedule_id,
                exam=exam,
            )
        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {'error': 'Selected exam schedule was not found.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        booking = (
            schedule.bookings
            .select_related('applicant')
            .filter(applicant_id=applicant_id)
            .first()
        )
        if booking is None:
            return Response(
                {'error': 'Applicant is not booked for the selected exam schedule.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            program, required_sections = _standardized_program_for_applicant(
                exam,
                booking.applicant,
            )
            validate_standardized_scan_context(
                pages, exam_id=exam.id, schedule_id=schedule.id,
                applicant_id=booking.applicant.id,
            )
            scoring = score_standardized_pages(
                exam,
                pages,
                required_sections=required_sections,
            )
        except StandardizedScoringError as exc:
            return Response(
                {'error': exc.message, 'code': exc.code},
                status=status.HTTP_400_BAD_REQUEST,
            )

        existing = AdmissionResult.objects.filter(
            exam=exam,
            applicant=booking.applicant,
        ).first()

        existing_metrics = []
        if existing and existing.section_scores:
            current_scores = {
                row['section_title']: row for row in scoring['section_scores']
            }
            existing_metrics = [
                {
                    'section_title': item.get('section_title'),
                    'percentile': item.get('percentile'),
                    'stanine': item.get('stanine'),
                }
                for item in existing.section_scores
                if item.get('section_title') in current_scores
                and item.get('raw_score') == current_scores[item['section_title']]['raw_score']
                and item.get('total_items') == current_scores[item['section_title']]['total_items']
            ]

        scoring['applicant'] = {
            'id': booking.applicant.id,
            'username': booking.applicant.username,
            'name': _get_full_name(booking.applicant),
            'email': booking.applicant.email,
        }
        scoring['program'] = {
            'id': program.id,
            'code': program.code,
            'name': program.name,
            'required_stanine': program.required_stanine,
            'required_sections': required_sections,
        }
        scoring['is_test_key'] = (exam.answer_key_source_name or '').upper().startswith('TEST_ONLY_')
        scoring['answer_key_source'] = exam.answer_key_source_name or ''
        scoring['existing_metrics'] = existing_metrics
        return Response(scoring, status=status.HTTP_200_OK)


class AdmissionStandardizedResultSaveView(APIView):
    permission_classes = [IsOSASOrAdmin]

    @transaction.atomic
    def post(self, request, exam_id):
        try:
            exam = AdmissionExam.objects.get(id=exam_id)
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Admission exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        applicant_id = request.data.get('applicant')
        schedule_id = request.data.get('schedule')
        pages = request.data.get('pages') or []
        metrics = request.data.get('metrics') or []

        if not applicant_id or not schedule_id:
            return Response(
                {'error': 'Applicant and exam schedule are required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            schedule = AdmissionExamSchedule.objects.get(
                id=schedule_id,
                exam=exam,
            )
        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {'error': 'Selected exam schedule was not found.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        booking = (
            schedule.bookings
            .select_related('applicant')
            .filter(applicant_id=applicant_id)
            .first()
        )
        if booking is None:
            return Response(
                {'error': 'Applicant is not booked for the selected exam schedule.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            program, required_sections = _standardized_program_for_applicant(
                exam,
                booking.applicant,
            )
            validate_standardized_scan_context(
                pages, exam_id=exam.id, schedule_id=schedule.id,
                applicant_id=booking.applicant.id,
            )
            scoring = score_standardized_pages(
                exam,
                pages,
                required_sections=required_sections,
            )

            if scoring['review_count'] > 0:
                raise StandardizedScoringError(
                    'Resolve or rescan all UNCLEAR/MULTIPLE marks before saving the final result.',
                    code='STANDARDIZED_SCAN_REVIEW_REQUIRED',
                )

            completed_sections, stanine_average, overall_stanine = (
                attach_percentile_and_stanine(
                    scoring['section_scores'],
                    metrics,
                )
            )
        except StandardizedScoringError as exc:
            return Response(
                {'error': exc.message, 'code': exc.code},
                status=status.HTTP_400_BAD_REQUEST,
            )

        result, created = AdmissionResult.objects.update_or_create(
            exam=exam,
            applicant=booking.applicant,
            defaults={
                'score': scoring['score'],
                'total_items': scoring['total_items'],
                'section_scores': completed_sections,
                'stanine_average': stanine_average,
                'overall_stanine': overall_stanine,
            },
        )

        # A standardized result does not use legacy Question rows.
        result.answers.all().delete()

        serializer = AdmissionResultSerializer(result)
        return Response(
            {
                'message': (
                    'Standardized admission result saved successfully.'
                    if created
                    else 'Standardized admission result updated successfully.'
                ),
                'result': serializer.data,
            },
            status=status.HTTP_200_OK,
        )


class ApplicantAdmissionResultListView(
    generics.ListAPIView
):
    serializer_class = (
        ApplicantAdmissionResultSerializer
    )

    permission_classes = [
        IsApplicant,
    ]

    def get_queryset(self):
        return (
            AdmissionResult.objects
            .filter(
                applicant=self.request.user
            )
            .select_related(
                'exam',
                'exam__intake',
                'applicant',
            )
            .prefetch_related(
                'answers',
                'answers__question',
                'answers__question__section',
                'exam__sections',
                'exam__questions',
            )
            .order_by(
                '-processed_at'
            )
        )

class AdmissionItemAnalysisView(
    APIView
):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get(
        self,
        request,
        exam_id,
    ):
        
        try:
            exam = AdmissionExam.objects.get(
                id=exam_id,
            )
        except AdmissionExam.DoesNotExist:
            return Response(
                {
                    'error':
                        'Admission exam not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        questions = (
            Question.objects
            .filter(
                exam=exam
            )
            .order_by(
                'order'
            )
        )

        analysis = []

        for question in questions:
            answers = (
                AdmissionResultAnswer.objects
                .filter(
                    question=question
                )
            )

            total_responses = (
                answers.count()
            )

            correct_count = (
                answers.filter(
                    is_correct=True
                ).count()
            )

            blank_count = (
                answers.filter(
                    selected_answer__isnull=True
                ).count()
            )
            a_count = (
                answers.filter(
                    selected_answer='A'
                ).count()
            )

            b_count = (
                answers.filter(
                    selected_answer='B'
                ).count()
            )

            c_count = (
                answers.filter(
                    selected_answer='C'
                ).count()
            )

            d_count = (
                answers.filter(
                    selected_answer='D'
                ).count()
            )

            incorrect_count = (
                total_responses
                - correct_count
                - blank_count
            )

            if total_responses > 0:
                difficulty_percentage = (
                    correct_count
                    / total_responses
                    * 100
                )
            else:
                difficulty_percentage = 0

            if total_responses == 0:
                difficulty_level = 'NO DATA'

            elif difficulty_percentage >= 75:
                difficulty_level = 'EASY'

            elif difficulty_percentage >= 50:
                difficulty_level = 'MODERATE'

            else:
                difficulty_level = 'DIFFICULT'

            analysis.append({
                'question_id':
                    question.id,

                'question_order':
                    question.order,

                'question_text':
                    question.question_text,

                'correct_answer':
                    question.correct_answer,

                'total_responses':
                    total_responses,

                'correct_count':
                    correct_count,

                'incorrect_count':
                    incorrect_count,

                'blank_count':
                    blank_count,

                'answer_distribution': {
                    'A': a_count,
                    'B': b_count,
                    'C': c_count,
                    'D': d_count,
                },

                'difficulty_percentage':
                    round(
                        difficulty_percentage,
                        2,
                    ),

                'difficulty_level':
                    difficulty_level,
            })

        return Response(
            {
                'exam_id':
                    exam.id,

                'exam_title':
                    exam.title,

                'total_items':
                    questions.count(),

                'analysis':
                    analysis,
            },
            status=status.HTTP_200_OK,
        )
# =========================================================
# ADMISSION SCHEDULE LIST / CREATE
# =========================================================

class AdmissionExamScheduleListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AdmissionExamScheduleSerializer
    )

    def get_permissions(self):
        if self.request.method == 'POST':
            permission_classes = [
                IsOSASOrAdmin,
            ]
        else:
            permission_classes = [
                permissions.IsAuthenticated,
            ]

        return [
            permission()
            for permission in permission_classes
        ]

    def get_queryset(self):
        return (
            AdmissionExamSchedule.objects
            .filter(
                exam_id=
                    self.kwargs[
                        'exam_id'
                    ]
            )
            .annotate(
                booked_count_value=
                    Count(
                        'bookings'
                    )
            )
            .order_by(
                'schedule_date',
                'start_time',
            )
        )

    def perform_create(
        self,
        serializer,
    ):
        exam = (
            AdmissionExam.objects
            .get(
                id=
                    self.kwargs[
                        'exam_id'
                    ]
            )
        )

        serializer.save(
            exam=exam
        )


# =========================================================
# ADMISSION SCHEDULE DETAIL
# =========================================================

class AdmissionExamScheduleDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AdmissionExamScheduleSerializer
    )

    def get_permissions(self):
        if self.request.method in [
            'PUT',
            'PATCH',
            'DELETE',
        ]:
            permission_classes = [
                IsOSASOrAdmin,
            ]
        else:
            permission_classes = [
                permissions.IsAuthenticated,
            ]

        return [
            permission()
            for permission in permission_classes
        ]

    queryset = (
        AdmissionExamSchedule.objects
        .all()
    )


# =========================================================
# ADMISSION BOOKING LIST
# =========================================================

class AdmissionExamBookingListView(
    generics.ListAPIView
):
    serializer_class = (
        AdmissionExamBookingSerializer
    )

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def get_queryset(self):
        schedule_id = self.kwargs[
            'schedule_id'
        ]

        return (
            AdmissionExamBooking.objects
            .filter(
                schedule_id=schedule_id,

                # Only applicants whose application
                # for THIS exam's intake is VERIFIED.
                applicant__applicant_applications__intake=
                    models.F(
                        'schedule__exam__intake'
                    ),

                applicant__applicant_applications__verification_status=
                    ApplicantApplication
                    .VerificationStatus
                    .VERIFIED,
            )
            .select_related(
                'applicant',
                'schedule',
                'schedule__exam',
                'schedule__exam__intake',
            )
            .distinct()
            .order_by(
                'applicant__last_name',
                'applicant__first_name',
                'applicant__username',
            )
        )
# =========================================================
# APPLICANT BOOK SCHEDULE
# =========================================================

class AdmissionExamBookScheduleView(
    APIView
):
    permission_classes = [
        IsApplicant,
    ]

    def post(
        self,
        request,
        schedule_id,
    ):
        from datetime import datetime
        from django.utils import timezone

        applicant = request.user

        # =====================================================
        # GET ACTIVE SCHEDULE
        # =====================================================

        try:
            schedule = (
                AdmissionExamSchedule
                .objects
                .select_related(
                    'exam',
                    'exam__intake',
                )
                .get(
                    id=schedule_id,
                    is_active=True,
                )
            )

        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {
                    'error':
                        'Schedule not found or '
                        'is no longer active.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        exam = schedule.exam

        # =====================================================
        # CHECK ADMISSION INTAKE
        # =====================================================

        if exam.intake is None:
            return Response(
                {
                    'error':
                        'This admission exam is not '
                        'linked to an admission intake.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        # =====================================================
        # CHECK APPLICANT APPLICATION
        # =====================================================

        try:
            application = (
                ApplicantApplication
                .objects
                .get(
                    applicant=applicant,
                    intake=exam.intake,
                )
            )

        except ApplicantApplication.DoesNotExist:
            return Response(
                {
                    'error':
                        'You have not applied to the '
                        'admission intake for this exam.'
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # =====================================================
        # VERIFIED APPLICANTS ONLY
        # =====================================================

        if (
            application.verification_status
            !=
            ApplicantApplication
            .VerificationStatus
            .VERIFIED
        ):
            return Response(
                {
                    'error':
                        'Your admission requirements '
                        'must be verified before you '
                        'can book this examination.',
                    'verification_status':
                        application.verification_status,
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # =====================================================
        # CHECK BOOKING DEADLINE
        # =====================================================

        now = timezone.now()

        if schedule.booking_deadline:
            booking_closes_at = (
                schedule.booking_deadline
            )
        else:
            booking_closes_at = datetime.combine(
                schedule.schedule_date,
                schedule.start_time,
            )

            if timezone.is_naive(
                booking_closes_at
            ):
                booking_closes_at = (
                    timezone.make_aware(
                        booking_closes_at
                    )
                )

        if now >= booking_closes_at:
            return Response(
                {
                    'error':
                        'Booking for this schedule '
                        'is already closed.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        # =====================================================
        # FIND EXISTING BOOKING FOR THIS EXAM
        # =====================================================

        existing = (
            AdmissionExamBooking
            .objects
            .filter(
                applicant=applicant,
                schedule__exam=exam,
            )
            .first()
        )

        # Same schedule already selected
        if (
            existing is not None
            and
            existing.schedule_id == schedule.id
        ):
            return Response(
                AdmissionExamBookingSerializer(
                    existing
                ).data,
                status=status.HTTP_200_OK,
            )

        # =====================================================
        # CHECK NEW SCHEDULE CAPACITY
        # =====================================================

        booked_count = (
            AdmissionExamBooking
            .objects
            .filter(
                schedule=schedule
            )
            .count()
        )

        if booked_count >= schedule.capacity:
            return Response(
                {
                    'error':
                        'This schedule is full.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        # =====================================================
        # CHANGE EXISTING SCHEDULE
        # =====================================================

        if existing is not None:
            old_schedule_id = (
                existing.schedule_id
            )

            existing.schedule = schedule

            existing.save(
                update_fields=[
                    'schedule',
                ]
            )

            response_data = (
                AdmissionExamBookingSerializer(
                    existing
                ).data
            )

            response_data[
                'booking_changed'
            ] = True

            response_data[
                'previous_schedule_id'
            ] = old_schedule_id

            return Response(
                response_data,
                status=status.HTTP_200_OK,
            )

        # =====================================================
        # CREATE FIRST BOOKING
        # =====================================================

        booking = (
            AdmissionExamBooking
            .objects
            .create(
                schedule=schedule,
                applicant=applicant,
            )
        )

        response_data = (
            AdmissionExamBookingSerializer(
                booking
            ).data
        )

        response_data[
            'booking_changed'
        ] = False

        return Response(
            response_data,
            status=status.HTTP_201_CREATED,
        )

# =========================================================
# ADMISSION QUESTIONNAIRE PDF
# =========================================================


def _build_admission_questionnaire_pdf(
    *,
    exam,
    questions,
    copies,
    header,
    paper_title,
    subtitle,
    instructions,
    academic_year='',
    accent_hex='#7A0019',
    logo_path=None,
    footer_text='EvalSmart OMR-Based Examination System',
):
    """
    Build generic question booklets only.

    This output intentionally contains NO name field, NO answer key,
    NO correct-answer field, NO QR code, and NO OMR answer bubbles. It is
    separate from the OMR answer sheet so OSAS can print any number of
    questionnaire copies needed.
    """

    buffer = BytesIO()

    try:
        accent = HexColor(accent_hex or '#7A0019')
    except Exception:
        accent = HexColor('#7A0019')

    document = SimpleDocTemplate(
        buffer,
        pagesize=A4,
        rightMargin=18 * mm,
        leftMargin=18 * mm,
        topMargin=16 * mm,
        bottomMargin=16 * mm,
        title=f'{exam.title} Questionnaire',
        author='EvalSmart',
    )

    styles = getSampleStyleSheet()

    header_style = ParagraphStyle(
        'AdmissionQuestionnaireHeader',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=12,
        leading=15,
        alignment=TA_CENTER,
        spaceAfter=4,
    )

    title_style = ParagraphStyle(
        'AdmissionQuestionnaireTitle',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=14,
        leading=17,
        alignment=TA_CENTER,
        spaceAfter=4,
        textColor=accent,
    )

    subtitle_style = ParagraphStyle(
        'AdmissionQuestionnaireSubtitle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=12,
        alignment=TA_CENTER,
        spaceAfter=12,
    )

    academic_year_style = ParagraphStyle(
        'AdmissionQuestionnaireAcademicYear',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=8,
        leading=10,
        alignment=TA_CENTER,
        textColor=accent,
        spaceAfter=9,
    )

    info_style = ParagraphStyle(
        'AdmissionQuestionnaireInfo',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=12,
        spaceAfter=4,
    )

    instruction_style = ParagraphStyle(
        'AdmissionQuestionnaireInstructions',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=12,
        spaceAfter=12,
    )

    section_style = ParagraphStyle(
        'AdmissionQuestionnaireSection',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=11,
        leading=14,
        spaceBefore=10,
        spaceAfter=7,
        textColor=accent,
    )

    question_style = ParagraphStyle(
        'AdmissionQuestionnaireQuestion',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=9.5,
        leading=13,
        spaceAfter=4,
    )

    choice_style = ParagraphStyle(
        'AdmissionQuestionnaireChoice',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=12,
        leftIndent=12,
        spaceAfter=2,
    )

    story = []

    for copy_index in range(copies):
        if copy_index > 0:
            story.append(PageBreak())

        if logo_path:
            try:
                logo = PlatypusImage(
                    logo_path,
                    width=16 * mm,
                    height=16 * mm,
                )
                logo.hAlign = 'CENTER'
                story.append(logo)
                story.append(Spacer(1, 2 * mm))
            except Exception:
                pass

        story.append(Paragraph(escape(header), header_style))
        story.append(Paragraph(escape(paper_title), title_style))

        if subtitle:
            story.append(Paragraph(escape(subtitle), subtitle_style))

        if academic_year:
            story.append(
                Paragraph(escape(str(academic_year)), academic_year_style)
            )

        story.append(
            HRFlowable(
                width='100%',
                thickness=1.2,
                color=accent,
                spaceBefore=0,
                spaceAfter=8,
            )
        )

        story.append(
            Paragraph(
                f'<b>Exam:</b> {escape(str(exam.title))}',
                info_style,
            )
        )
        story.append(Spacer(1, 3 * mm))

        if instructions:
            story.append(
                Paragraph(
                    f'<b>Instructions:</b> {escape(instructions)}',
                    instruction_style,
                )
            )

        current_section_id = object()

        for question in questions:
            section = getattr(question, 'section', None)
            section_id = getattr(section, 'id', None)

            if section_id != current_section_id:
                current_section_id = section_id

                if section is not None:
                    section_title = (
                        getattr(section, 'title', '')
                        or 'Exam Section'
                    )
                    story.append(
                        Paragraph(
                            escape(str(section_title)),
                            section_style,
                        )
                    )

                    section_instructions = (
                        getattr(section, 'instructions', '')
                        or ''
                    ).strip()

                    if section_instructions:
                        story.append(
                            Paragraph(
                                escape(section_instructions),
                                instruction_style,
                            )
                        )

            question_number = getattr(question, 'order', None) or ''
            question_text = getattr(question, 'question_text', '') or ''

            question_block = [
                Paragraph(
                    f'{escape(str(question_number))}. '
                    f'{escape(str(question_text))}',
                    question_style,
                ),
                Paragraph(
                    f'A. {escape(str(getattr(question, "choice_a", "") or ""))}',
                    choice_style,
                ),
                Paragraph(
                    f'B. {escape(str(getattr(question, "choice_b", "") or ""))}',
                    choice_style,
                ),
                Paragraph(
                    f'C. {escape(str(getattr(question, "choice_c", "") or ""))}',
                    choice_style,
                ),
                Paragraph(
                    f'D. {escape(str(getattr(question, "choice_d", "") or ""))}',
                    choice_style,
                ),
                Spacer(1, 2.5 * mm),
            ]

            # Keeps short items together when possible, while ReportLab may
            # still split naturally if a very long question cannot fit.
            story.append(KeepTogether(question_block))

    def draw_footer(pdf_canvas, doc):
        pdf_canvas.saveState()
        try:
            pdf_canvas.setStrokeColor(accent)
            pdf_canvas.setLineWidth(0.7)
            pdf_canvas.line(18 * mm, 12 * mm, A4[0] - 18 * mm, 12 * mm)
            pdf_canvas.setFillColorRGB(0.25, 0.25, 0.25)
            pdf_canvas.setFont('Helvetica', 6.5)
            pdf_canvas.drawString(
                18 * mm,
                8 * mm,
                str(footer_text or 'EvalSmart'),
            )
            pdf_canvas.drawRightString(
                A4[0] - 18 * mm,
                8 * mm,
                f'Page {doc.page}',
            )
        finally:
            pdf_canvas.restoreState()

    document.build(
        story,
        onFirstPage=draw_footer,
        onLaterPages=draw_footer,
    )
    buffer.seek(0)
    return buffer.getvalue()


class GenerateAdmissionQuestionnaireView(
    APIView
):
    """
    Print any requested number of generic admission questionnaires.

    The questionnaire is intentionally separate from the OMR answer sheet.
    It includes only the questions and A-D choices; correct answers are never
    printed in this applicant/examinee copy.
    """

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def post(
        self,
        request,
        exam_id,
    ):
        try:
            exam = AdmissionExam.objects.get(
                id=exam_id,
            )
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        questions = list(
            exam.questions
            .select_related('section')
            .all()
            .order_by('order')
        )

        if not questions:
            return Response(
                {'error': 'This exam has no questions.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            copies = int(
                request.data.get(
                    'copies',
                    1,
                )
            )
        except (TypeError, ValueError):
            return Response(
                {'error': 'Number of copies must be a whole number.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if copies < 1 or copies > 500:
            return Response(
                {
                    'error':
                        'Number of copies must be between 1 and 500.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        branding = _get_school_branding()

        # Institution identity is managed centrally in School Branding.
        # Printing no longer asks OSAS to re-enter school/header details.
        header = branding.school_name
        paper_title = 'ADMISSION EXAMINATION QUESTIONNAIRE'
        subtitle = branding.campus_name
        instructions = (
            'Read each question carefully. '
            'Record all answers on the separate OMR answer sheet.'
        )

        pdf_bytes = _build_admission_questionnaire_pdf(
            exam=exam,
            questions=questions,
            copies=copies,
            header=str(header).strip(),
            paper_title=str(paper_title).strip(),
            subtitle=str(subtitle).strip(),
            instructions=str(instructions).strip(),
            academic_year=branding.academic_year,
            accent_hex=branding.accent_color,
            logo_path=_branding_logo_path(branding),
            footer_text=branding.footer_text,
        )

        response = HttpResponse(
            pdf_bytes,
            content_type='application/pdf',
        )
        response['Content-Disposition'] = (
            'attachment; '
            f'filename="admission_exam_{exam.id}_questionnaire.pdf"'
        )
        response['X-EvalSmart-Copies'] = str(copies)
        return response

class GenerateAdmissionPaperView(
    APIView
):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    def post(
        self,
        request,
        exam_id,
        applicant_id,
    ):
        try:
            exam = AdmissionExam.objects.get(
                id=exam_id,
            )
        except AdmissionExam.DoesNotExist:
            return Response(
                {'error': 'Exam not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        try:
            applicant = User.objects.get(
                id=applicant_id,
                role=User.Role.APPLICANT,
            )
        except User.DoesNotExist:
            return Response(
                {'error': 'Applicant not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        questions = list(
            exam.questions
            .select_related('section')
            .all()
            .order_by('order')
        )

        if not questions:
            return Response(
                {'error': 'This exam has no questions.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        booking = (
            AdmissionExamBooking.objects
            .select_related('schedule')
            .filter(
                applicant=applicant,
                schedule__exam=exam,
            )
            .order_by('-created_at')
            .first()
        )
        schedule = booking.schedule if booking else None

        branding = _get_school_branding()
        header = branding.school_name
        paper_title = (
            request.data.get('paper_title')
            or 'ADMISSION EXAMINATION'
        )
        subtitle = branding.campus_name
        instructions = (
            request.data.get('instructions')
            or (
                'Shade only one answer for each item. '
                'Make sure the mark is dark and completely fills the circle.'
            )
        )

        buffer = BytesIO()
        pdf = canvas.Canvas(
            buffer,
            pagesize=A4,
        )

        try:
            draw_admission_omr_pages(
                pdf,
                exam=exam,
                applicant=applicant,
                questions=questions,
                schedule=schedule,
                header=header,
                paper_title=paper_title,
                subtitle=subtitle,
                instructions=instructions,
                academic_year=branding.academic_year,
                accent_hex=branding.accent_color,
                logo_path=_branding_logo_path(branding),
                footer_text=branding.footer_text,
            )
        except ValueError as exc:
            return Response(
                {'error': str(exc)},
                status=status.HTTP_400_BAD_REQUEST,
            )

        pdf.save()
        buffer.seek(0)

        response = HttpResponse(
            buffer.getvalue(),
            content_type='application/pdf',
        )
        response['Content-Disposition'] = (
            'attachment; '
            f'filename="admission_exam_{exam.id}_{applicant.id}.pdf"'
        )
        return response

# =========================================================
# ADMISSION BATCH PAPER
# =========================================================

class GenerateAdmissionBatchPaperView(
    APIView
):
    """
    Generate generic OMR answer-sheet copies for one admission schedule.

    Sheets are not personalized. The examinee writes their name and shades
    their Applicant ID on every page. The machine form code still identifies
    the exam, schedule, and page so the mobile scanner can validate the sheet.
    """

    permission_classes = [
        IsOSASOrAdmin,
    ]

    def post(
        self,
        request,
        exam_id,
        schedule_id,
    ):
        try:
            schedule = (
                AdmissionExamSchedule.objects
                .select_related('exam')
                .get(
                    id=schedule_id,
                    exam_id=exam_id,
                )
            )
        except AdmissionExamSchedule.DoesNotExist:
            return Response(
                {'error': 'Schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        exam = schedule.exam
        questions = list(
            exam.questions
            .select_related('section')
            .all()
            .order_by('order')
        )

        if not questions:
            return Response(
                {'error': 'This exam has no questions.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        booked_count = schedule.bookings.count()
        if booked_count < 1:
            return Response(
                {'error': 'No applicants are booked in this batch.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            copies = int(request.data.get('copies', booked_count))
        except (TypeError, ValueError):
            return Response(
                {'error': 'Number of copies must be a whole number.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if copies < 1 or copies > 500:
            return Response(
                {'error': 'Number of copies must be between 1 and 500.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        branding = _get_school_branding()
        header = branding.school_name
        paper_title = 'ADMISSION EXAMINATION'
        subtitle = branding.campus_name
        instructions = (
            'Use black or blue pen only. Write your name clearly, shade your '
            'Applicant ID carefully, and shade only one answer for each item.'
        )

        buffer = BytesIO()
        pdf = canvas.Canvas(
            buffer,
            pagesize=A4,
        )

        try:
            for copy_index in range(copies):
                if copy_index > 0:
                    pdf.showPage()

                draw_admission_omr_pages(
                    pdf,
                    exam=exam,
                    applicant=None,
                    questions=questions,
                    schedule=schedule,
                    header=header,
                    paper_title=paper_title,
                    subtitle=subtitle,
                    instructions=instructions,
                    academic_year=branding.academic_year,
                    accent_hex=branding.accent_color,
                    logo_path=_branding_logo_path(branding),
                    footer_text=branding.footer_text,
                )
        except ValueError as exc:
            return Response(
                {'error': str(exc)},
                status=status.HTTP_400_BAD_REQUEST,
            )

        pdf.save()
        buffer.seek(0)

        response = HttpResponse(
            buffer.getvalue(),
            content_type='application/pdf',
        )
        response['Content-Disposition'] = (
            'attachment; '
            f'filename="admission_batch_{schedule.id}_omr.pdf"'
        )
        response['X-EvalSmart-Copies'] = str(copies)
        response['X-EvalSmart-Booked-Applicants'] = str(booked_count)
        return response

# =========================================================
# =========================================================
# ACADEMIC HELPERS
# =========================================================
# =========================================================


def _get_instructor_subject(
    user,
    subject_id,
):
    if (
        user.role
        != User.Role.INSTRUCTOR
    ):
        return None

    try:
        return (
            Subject.objects
            .select_related(
                'department',
                'instructor',
            )
            .get(
                id=subject_id,
                instructor=user,
                is_active=True,
            )
        )

    except Subject.DoesNotExist:
        return None


def _get_instructor_test(
    user,
    test_id,
):
    if (
        user.role
        != User.Role.INSTRUCTOR
    ):
        return None

    try:
        return (
            AcademicTest.objects
            .select_related(
                'subject',
                'subject__department',
                'subject__instructor',
                'created_by',
            )
            .get(
                id=test_id,
                subject__instructor=user,
            )
        )

    except AcademicTest.DoesNotExist:
        return None


def _get_instructor_schedule(
    user,
    schedule_id,
):
    if (
        user.role
        != User.Role.INSTRUCTOR
    ):
        return None

    try:
        return (
            AcademicTestSchedule
            .objects
            .select_related(
                'test',
                'test__subject',
                'test__subject__instructor',
            )
            .get(
                id=schedule_id,
                test__subject__instructor=
                    user,
            )
        )

    except (
        AcademicTestSchedule
        .DoesNotExist
    ):
        return None


def _student_is_enrolled(
    student,
    subject,
):
    return (
        Enrollment.objects
        .filter(
            student=student,
            subject=subject,
        )
        .exists()
    )


def _student_already_in_test_batch(
    student,
    test,
    exclude_schedule_id=None,
):
    queryset = (
        AcademicTestParticipant
        .objects
        .filter(
            student=student,
            schedule__test=test,
        )
    )

    if exclude_schedule_id:
        queryset = (
            queryset.exclude(
                schedule_id=
                    exclude_schedule_id
            )
        )

    return queryset.exists()


# =========================================================
# =========================================================
# ACADEMIC TEST
# =========================================================
# =========================================================


# =========================================================
# QUESTION BANK
# =========================================================

class AcademicQuestionBankListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, subject_id):
        subject = _get_instructor_subject(request.user, subject_id)
        if subject is None:
            return Response(
                {'error': 'Subject not found or not assigned to you.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        queryset = AcademicQuestionBankItem.objects.filter(
            subject=subject,
            created_by=request.user,
        ).select_related('subject')

        usage_type = str(request.query_params.get('usage_type') or '').strip().upper()
        difficulty = str(request.query_params.get('difficulty') or '').strip().upper()
        bloom_level = str(request.query_params.get('bloom_level') or '').strip().upper()
        topic = str(request.query_params.get('topic') or '').strip()
        search = str(request.query_params.get('search') or '').strip()

        if usage_type:
            queryset = queryset.filter(usage_type=usage_type)
        if difficulty:
            queryset = queryset.filter(difficulty=difficulty)
        if bloom_level:
            queryset = queryset.filter(bloom_level=bloom_level)
        if topic:
            queryset = queryset.filter(topic__icontains=topic)
        if search:
            queryset = queryset.filter(
                models.Q(question_text__icontains=search)
                | models.Q(topic__icontains=search)
                | models.Q(source_reference__icontains=search)
            )

        return Response(
            AcademicQuestionBankItemSerializer(queryset, many=True).data,
            status=status.HTTP_200_OK,
        )

    def post(self, request, subject_id):
        subject = _get_instructor_subject(request.user, subject_id)
        if subject is None:
            return Response(
                {'error': 'Subject not found or not assigned to you.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        serializer = AcademicQuestionBankItemSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        item = serializer.save(subject=subject, created_by=request.user)
        return Response(
            AcademicQuestionBankItemSerializer(item).data,
            status=status.HTTP_201_CREATED,
        )


class AcademicQuestionBankDetailView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def _get_item(self, request, item_id):
        if request.user.role != User.Role.INSTRUCTOR:
            return None
        try:
            return AcademicQuestionBankItem.objects.select_related('subject').get(
                id=item_id,
                created_by=request.user,
                subject__instructor=request.user,
            )
        except AcademicQuestionBankItem.DoesNotExist:
            return None

    def patch(self, request, item_id):
        item = self._get_item(request, item_id)
        if item is None:
            return Response({'error': 'Question bank item not found.'}, status=status.HTTP_404_NOT_FOUND)

        serializer = AcademicQuestionBankItemSerializer(
            item,
            data=request.data,
            partial=True,
        )
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
        serializer.save()
        return Response(serializer.data, status=status.HTTP_200_OK)

    def delete(self, request, item_id):
        item = self._get_item(request, item_id)
        if item is None:
            return Response({'error': 'Question bank item not found.'}, status=status.HTTP_404_NOT_FOUND)
        item.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class AcademicQuestionBankAddToTestView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, test_id):
        test = _get_instructor_test(request.user, test_id)
        if test is None:
            return Response({'error': 'Test not found.'}, status=status.HTTP_404_NOT_FOUND)

        raw_ids = request.data.get('question_bank_ids', [])
        if not isinstance(raw_ids, list) or not raw_ids:
            return Response(
                {'error': 'Select at least one question from the Question Bank.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            item_ids = [int(value) for value in raw_ids]
        except (TypeError, ValueError):
            return Response({'error': 'Invalid question selection.'}, status=status.HTTP_400_BAD_REQUEST)

        allowed_usage = (
            [AcademicQuestionBankItem.UsageType.BOARD_PRACTICE, AcademicQuestionBankItem.UsageType.BOTH]
            if test.exam_mode == AcademicTest.ExamMode.BOARD_PRACTICE
            else [AcademicQuestionBankItem.UsageType.REGULAR, AcademicQuestionBankItem.UsageType.BOTH]
        )

        items = list(
            AcademicQuestionBankItem.objects.filter(
                id__in=item_ids,
                subject=test.subject,
                created_by=request.user,
                is_active=True,
                usage_type__in=allowed_usage,
            )
        )

        if len(items) != len(set(item_ids)):
            return Response(
                {'error': 'One or more selected questions are unavailable for this exam type.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        existing_bank_ids = set(
            test.questions.exclude(source_bank_item=None).values_list('source_bank_item_id', flat=True)
        )
        items = [item for item in items if item.id not in existing_bank_ids]

        if not items:
            return Response(
                {'error': 'The selected questions are already in this test.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Question Bank items may be connected directly to one of the exam
        # sections. This keeps Question Bank -> Test -> Section -> printed OMR
        # paper in one workflow instead of requiring a second manual assignment.
        target_section = None
        raw_section_id = request.data.get('section_id')
        if raw_section_id not in (None, '', 0, '0'):
            try:
                section_id = int(raw_section_id)
            except (TypeError, ValueError):
                return Response(
                    {'error': 'Invalid exam section.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            target_section = (
                AcademicTestSection.objects
                .filter(id=section_id, test=test)
                .first()
            )
            if target_section is None:
                return Response(
                    {'error': 'The selected section does not belong to this test.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        last_order = test.questions.order_by('-order').values_list('order', flat=True).first() or 0
        new_questions = []
        for offset, item in enumerate(items, start=1):
            new_questions.append(
                AcademicQuestion(
                    test=test,
                    source_bank_item=item,
                    section=target_section,
                    question_text=item.question_text,
                    choice_a=item.choice_a,
                    choice_b=item.choice_b,
                    choice_c=item.choice_c,
                    choice_d=item.choice_d,
                    correct_answer=item.correct_answer,
                    bloom_level=item.bloom_level,
                    bloom_confidence=item.bloom_confidence,
                    order=last_order + offset,
                )
            )

        AcademicQuestion.objects.bulk_create(new_questions)
        questions = test.questions.all().order_by('order')

        return Response(
            {
                'added_count': len(new_questions),
                'section_id': target_section.id if target_section is not None else None,
                'section_title': target_section.title if target_section is not None else '',
                'questions': AcademicQuestionSerializer(questions, many=True).data,
            },
            status=status.HTTP_201_CREATED,
        )


# =========================================================
# TEST LIST / CREATE
# =========================================================

class AcademicTestListCreateView(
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
        subject = (
            _get_instructor_subject(
                request.user,
                subject_id,
            )
        )

        if subject is None:
            return Response(
                {
                    'error':
                        'Subject not found '
                        'or not assigned '
                        'to you.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        tests = (
            AcademicTest.objects
            .filter(
                subject=subject
            )
            .select_related(
                'subject',
                'subject__department',
                'created_by',
            )
            .annotate(
                question_count_value=
                    Count(
                        'questions',
                        distinct=True,
                    ),

                schedule_count_value=
                    Count(
                        'schedules',
                        distinct=True,
                    ),
            )
            .order_by(
                '-created_at'
            )
        )

        return Response(
            AcademicTestSerializer(
                tests,
                many=True,
            ).data,
            status=(
                status.HTTP_200_OK
            ),
        )

    def post(
        self,
        request,
        subject_id,
    ):
        subject = (
            _get_instructor_subject(
                request.user,
                subject_id,
            )
        )

        if subject is None:
            return Response(
                {
                    'error':
                        'Subject not found '
                        'or not assigned '
                        'to you.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        serializer = (
            AcademicTestSerializer(
                data=request.data
            )
        )

        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        test = (
            serializer.save(
                subject=subject,
                created_by=
                    request.user,
            )
        )

        return Response(
            AcademicTestSerializer(
                test
            ).data,
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# TEST DETAIL / EDIT / DELETE
# =========================================================

class AcademicTestDetailView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        return Response(
            AcademicTestSerializer(
                test
            ).data
        )

    def patch(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        serializer = (
            AcademicTestSerializer(
                test,
                data=request.data,
                partial=True,
            )
        )

        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        serializer.save()

        return Response(
            serializer.data
        )

    def delete(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        test.delete()

        return Response(
            status=(
                status
                .HTTP_204_NO_CONTENT
            )
        )


# =========================================================
# UPLOAD / REPLACE ACADEMIC QUESTIONNAIRE
# =========================================================

class AcademicUploadQuestionsView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        uploaded_file = (
            request.FILES.get(
                'file'
            )
        )

        parsed, error = (
            _read_uploaded_txt(
                uploaded_file
            )
        )

        if error:
            return Response(
                {
                    'error': error
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        new_questions = []

        for index, item in enumerate(
            parsed,
            start=1,
        ):
            classification = (
                classify_bloom_question(
                    item[
                        'question_text'
                    ]
                )
            )

            new_questions.append(
                AcademicQuestion(
                    test=test,

                    question_text=
                        item[
                            'question_text'
                        ],

                    choice_a=
                        item[
                            'choice_a'
                        ],

                    choice_b=
                        item[
                            'choice_b'
                        ],

                    choice_c=
                        item[
                            'choice_c'
                        ],

                    choice_d=
                        item[
                            'choice_d'
                        ],

                    correct_answer=
                        item[
                            'correct_answer'
                        ],

                    bloom_level=
                        classification[
                            'level'
                        ],

                    bloom_confidence=
                        classification[
                            'confidence'
                        ],

                    order=index,
                )
            )

        # Same behavior as admission:
        # new questionnaire replaces
        # existing questionnaire.
        test.questions.all().delete()

        AcademicQuestion.objects.bulk_create(
            new_questions
        )

        questions = (
            test.questions
            .all()
            .order_by(
                'order'
            )
        )

        return Response(
            AcademicQuestionSerializer(
                questions,
                many=True,
            ).data,
            status=(
                status
                .HTTP_201_CREATED
            ),
        )

def _parse_academic_section_range(data, *, required):
    start_present = 'start_item' in data
    end_present = 'end_item' in data
    if not start_present and not end_present and not required:
        return None, None, None
    if not start_present or not end_present:
        return None, None, 'Both start item and end item are required.'

    values = []
    for label, raw_value in (
        ('Start item', data.get('start_item')),
        ('End item', data.get('end_item')),
    ):
        if isinstance(raw_value, (bool, float)):
            return None, None, f'{label} must be a whole number.'
        text = str(raw_value or '').strip()
        if not text.isdigit():
            return None, None, f'{label} must be a whole number.'
        value = int(text)
        if value <= 0 or value > 2147483647:
            return None, None, f'{label} must be between 1 and 2147483647.'
        values.append(value)

    start_item, end_item = values
    if end_item < start_item:
        return None, None, 'End item must be equal to or greater than start item.'
    return start_item, end_item, None


def _academic_section_range_questions(test, start_item, end_item, *, current_section=None):
    # Lock every item in the exam so two range edits cannot silently overlap.
    all_questions = list(
        AcademicQuestion.objects.select_for_update()
        .filter(test=test)
        .order_by('order', 'id')
    )
    selected = [
        question for question in all_questions
        if start_item <= question.order <= end_item
    ]
    expected = list(range(start_item, end_item + 1))
    orders = [question.order for question in selected]

    missing = [item for item in expected if item not in orders]
    duplicate = sorted({item for item in orders if orders.count(item) > 1})
    if missing or duplicate or len(orders) != len(expected):
        details = []
        if missing:
            details.append('missing ' + ', '.join(f'Q{item}' for item in missing[:12]))
        if duplicate:
            details.append('duplicate ' + ', '.join(f'Q{item}' for item in duplicate[:12]))
        return None, (
            f'Items {start_item}-{end_item} are not a complete question range'
            + (f" ({'; '.join(details)})" if details else '')
            + '. Fix the question numbering first.'
        )

    current_id = getattr(current_section, 'id', None)
    conflicts = [
        question for question in selected
        if question.section_id is not None and question.section_id != current_id
    ]
    if conflicts:
        items = ', '.join(f'Q{question.order}' for question in conflicts[:12])
        return None, (
            f'{items} already belong to another section. '
            'Edit that section range first; questions were not moved.'
        )

    return selected, None


def _assign_academic_section_questions(section, questions):
    AcademicQuestion.objects.filter(section=section).update(section=None)
    AcademicQuestion.objects.filter(
        pk__in=[question.pk for question in questions]
    ).update(section=section)


class AcademicTestSectionListCreateView(generics.ListCreateAPIView):
    serializer_class = AcademicTestSectionSerializer
    permission_classes = [IsInstructor]

    def get_queryset(self):
        return (
            AcademicTestSection.objects
            .filter(
                test_id=self.kwargs['test_id'],
                test__subject__instructor=self.request.user,
            )
            .prefetch_related('questions')
            .order_by('order', 'id')
        )

    def create(self, request, *args, **kwargs):
        test = _get_instructor_test(request.user, self.kwargs['test_id'])
        if test is None:
            return Response({'error': 'Test not found.'}, status=status.HTTP_404_NOT_FOUND)

        start_item, end_item, range_error = _parse_academic_section_range(
            request.data, required=True,
        )
        if range_error:
            return Response({'error': range_error}, status=status.HTTP_400_BAD_REQUEST)

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        with transaction.atomic():
            questions, range_error = _academic_section_range_questions(
                test, start_item, end_item,
            )
            if range_error:
                return Response({'error': range_error}, status=status.HTTP_400_BAD_REQUEST)
            section = serializer.save(test=test, order=start_item)
            _assign_academic_section_questions(section, questions)

        return Response(
            self.get_serializer(section).data,
            status=status.HTTP_201_CREATED,
        )


class AcademicTestSectionDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = AcademicTestSectionSerializer
    permission_classes = [IsInstructor]

    def get_queryset(self):
        return (
            AcademicTestSection.objects
            .filter(test__subject__instructor=self.request.user)
            .prefetch_related('questions')
        )

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop('partial', False)
        original = self.get_object()
        start_item, end_item, range_error = _parse_academic_section_range(
            request.data, required=False,
        )
        if range_error:
            return Response({'error': range_error}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            section = AcademicTestSection.objects.select_for_update().get(pk=original.pk)
            serializer = self.get_serializer(section, data=request.data, partial=partial)
            serializer.is_valid(raise_exception=True)

            if start_item is not None:
                questions, range_error = _academic_section_range_questions(
                    section.test, start_item, end_item, current_section=section,
                )
                if range_error:
                    return Response({'error': range_error}, status=status.HTTP_400_BAD_REQUEST)
                section = serializer.save(order=start_item)
                _assign_academic_section_questions(section, questions)
            else:
                section = serializer.save()

        return Response(self.get_serializer(section).data)


class AssignAcademicQuestionsToSectionView(APIView):
    """Backward-compatible endpoint; the new UI assigns during add/edit."""
    permission_classes = [IsInstructor]

    def post(self, request, section_id):
        try:
            original = AcademicTestSection.objects.select_related('test').get(
                id=section_id,
                test__subject__instructor=request.user,
            )
        except AcademicTestSection.DoesNotExist:
            return Response({'error': 'Section not found.'}, status=status.HTTP_404_NOT_FOUND)

        start_item, end_item, range_error = _parse_academic_section_range(
            request.data, required=True,
        )
        if range_error:
            return Response({'error': range_error}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            section = AcademicTestSection.objects.select_for_update().get(pk=original.pk)
            questions, range_error = _academic_section_range_questions(
                section.test, start_item, end_item, current_section=section,
            )
            if range_error:
                return Response({'error': range_error}, status=status.HTTP_400_BAD_REQUEST)
            section.order = start_item
            section.save(update_fields=['order'])
            _assign_academic_section_questions(section, questions)

        return Response({
            'message': 'Questions assigned successfully.',
            'section': AcademicTestSectionSerializer(section).data,
            'section_id': section.id,
            'start_item': start_item,
            'end_item': end_item,
            'question_count': len(questions),
        }, status=status.HTTP_200_OK)


# =========================================================
# BLOOM'S TAXONOMY BLUEPRINT / TRACKER
# =========================================================

class AcademicBloomBlueprintView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    @staticmethod
    def _build_tracker(
        test,
    ):
        target_rows = {
            row.bloom_level: row
            for row in (
                AcademicBloomBlueprint.objects
                .filter(test=test)
            )
        }

        actual_counts = {
            row['bloom_level']: row['total']
            for row in (
                test.questions
                .values('bloom_level')
                .annotate(total=Count('id'))
            )
        }

        levels = []

        for (
            bloom_value,
            bloom_label,
        ) in AcademicQuestion.BloomLevel.choices:
            blueprint = target_rows.get(
                bloom_value
            )

            target_count = (
                blueprint.target_count
                if blueprint is not None
                else 0
            )

            actual_count = actual_counts.get(
                bloom_value,
                0,
            )

            remaining_count = max(
                target_count - actual_count,
                0,
            )

            levels.append({
                'id': (
                    blueprint.id
                    if blueprint is not None
                    else None
                ),
                'test': test.id,
                'bloom_level': bloom_value,
                'bloom_label': bloom_label,
                'target_count': target_count,
                'actual_count': actual_count,
                'remaining_count': remaining_count,
                'is_complete': (
                    target_count > 0 and actual_count >= target_count
                ),
            })

        total_target = sum(
            item['target_count']
            for item in levels
        )

        total_actual = sum(
            item['actual_count']
            for item in levels
        )

        return {
            'test': test.id,
            'test_title': test.title,
            'total_target': total_target,
            'total_actual': total_actual,
            'remaining_total': sum(item['remaining_count'] for item in levels),
            'matched_target_count': sum(
                min(item['actual_count'], item['target_count']) for item in levels
            ),
            'has_targets': total_target > 0,
            'classifier_version': CLASSIFIER_VERSION,
            'is_complete': (
                total_target > 0
                and all(
                    item['remaining_count'] == 0
                    for item in levels
                )
            ),
            'levels': levels,
        }

    def get(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        return Response(
            self._build_tracker(test),
            status=status.HTTP_200_OK,
        )

    def put(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        targets = request.data.get(
            'targets'
        )

        if not isinstance(
            targets,
            dict,
        ):
            return Response(
                {
                    'targets':
                        'Targets must be an object '
                        'containing Bloom levels '
                        'and target counts.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        valid_levels = {
            value
            for value, _label
            in AcademicQuestion
            .BloomLevel
            .choices
        }

        cleaned_targets = {}

        for raw_level, raw_count in targets.items():
            level = str(
                raw_level
            ).strip().upper()

            if level not in valid_levels:
                return Response(
                    {
                        'targets':
                            f'Invalid Bloom level: '
                            f'{raw_level}.'
                    },
                    status=(
                        status
                        .HTTP_400_BAD_REQUEST
                    ),
                )

            if isinstance(raw_count, (bool, float)):
                return Response(
                    {
                        'targets':
                            f'Target for {level} '
                            f'must be a non-negative '
                            f'integer.'
                    },
                    status=(
                        status
                        .HTTP_400_BAD_REQUEST
                    ),
                )

            try:
                count = int(
                    raw_count
                )
            except (
                TypeError,
                ValueError,
            ):
                return Response(
                    {
                        'targets':
                            f'Target for {level} '
                            f'must be a non-negative '
                            f'integer.'
                    },
                    status=(
                        status
                        .HTTP_400_BAD_REQUEST
                    ),
                )

            if count < 0 or count > 2147483647:
                return Response(
                    {
                        'targets':
                            f'Target for {level} '
                            f'must be between 0 and 2147483647.'
                    },
                    status=(
                        status
                        .HTTP_400_BAD_REQUEST
                    ),
                )

            cleaned_targets[level] = (
                count
            )

        with transaction.atomic():
            for (
                level,
                count,
            ) in cleaned_targets.items():
                AcademicBloomBlueprint.objects.update_or_create(
                    test=test,
                    bloom_level=level,
                    defaults={
                        'target_count':
                            count,
                    },
                )

        return Response(
            self._build_tracker(test),
            status=status.HTTP_200_OK,
        )


    def post(self, request, test_id):
        """Explicit refresh: change Bloom metadata, never questions or grades."""
        test = _get_instructor_test(request.user, test_id)
        if test is None:
            return Response({'error': 'Test not found.'}, status=status.HTTP_404_NOT_FOUND)
        if request.data.get('action') != 'reclassify':
            return Response({'error': 'Choose the reclassify action.'}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            questions = list(test.questions.select_for_update().order_by('order', 'id'))
            changed = []
            for question in questions:
                suggestion = classify_bloom_question(question.question_text)
                if (question.bloom_level, question.bloom_confidence) != (
                    suggestion['level'], suggestion['confidence']
                ):
                    question.bloom_level = suggestion['level']
                    question.bloom_confidence = suggestion['confidence']
                    changed.append(question)
            if changed:
                AcademicQuestion.objects.bulk_update(changed, ['bloom_level', 'bloom_confidence'])

        return Response({
            'tracker': self._build_tracker(test),
            'questions': AcademicQuestionSerializer(questions, many=True).data,
            'updated_count': len(changed),
            'message': 'Automatic labels refreshed. Review them against your learning objectives.',
        }, status=status.HTTP_200_OK)


# =========================================================
# QUESTION LIST
# =========================================================

class AcademicQuestionListView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        questions = (
            test.questions
            .all()
            .order_by(
                'order'
            )
        )

        return Response(
            AcademicQuestionSerializer(
                questions,
                many=True,
            ).data
        )


# =========================================================
# MANUAL ADD QUESTION
# =========================================================

class AcademicQuestionCreateView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        data = (
            request.data.copy()
        )

        data['test'] = (
            test.id
        )

        if not data.get(
            'order'
        ):
            last_question = (
                test.questions
                .order_by(
                    '-order'
                )
                .first()
            )

            data['order'] = (
                (
                    last_question.order
                    if last_question
                    else 0
                )
                + 1
            )

        serializer = (
            AcademicQuestionSerializer(
                data=data
            )
        )

        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        question = (
            serializer.save(
                test=test
            )
        )

        return Response(
            AcademicQuestionSerializer(
                question
            ).data,
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# QUESTION DETAIL / EDIT / DELETE
# =========================================================

class AcademicQuestionDetailView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def _get_question(
        self,
        request,
        question_id,
    ):
        if (
            request.user.role
            != User.Role.INSTRUCTOR
        ):
            return None

        try:
            return (
                AcademicQuestion.objects
                .select_related(
                    'test',
                    'test__subject',
                    'test__subject__instructor',
                )
                .get(
                    id=question_id,
                    test__subject__instructor=
                        request.user,
                )
            )

        except (
            AcademicQuestion.DoesNotExist
        ):
            return None

    def get(
        self,
        request,
        question_id,
    ):
        question = (
            self._get_question(
                request,
                question_id,
            )
        )

        if question is None:
            return Response(
                {
                    'error':
                        'Question not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        return Response(
            AcademicQuestionSerializer(
                question
            ).data
        )

    def patch(
        self,
        request,
        question_id,
    ):
        question = (
            self._get_question(
                request,
                question_id,
            )
        )

        if question is None:
            return Response(
                {
                    'error':
                        'Question not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        serializer = (
            AcademicQuestionSerializer(
                question,
                data=request.data,
                partial=True,
            )
        )

        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        serializer.save()

        return Response(
            serializer.data
        )

    def delete(
        self,
        request,
        question_id,
    ):
        question = (
            self._get_question(
                request,
                question_id,
            )
        )

        if question is None:
            return Response(
                {
                    'error':
                        'Question not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        question.delete()

        return Response(
            status=(
                status
                .HTTP_204_NO_CONTENT
            )
        )


# =========================================================
# =========================================================
# ACADEMIC SCHEDULE / BATCH
# =========================================================
# =========================================================


# =========================================================
# SCHEDULE LIST / CREATE
# =========================================================

class AcademicTestScheduleListCreateView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        schedules = (
            AcademicTestSchedule
            .objects
            .filter(
                test=test
            )
            .select_related(
                'test',
                'test__subject',
            )
            .annotate(
                participant_count_value=
                    Count(
                        'participants',
                        distinct=True,
                    )
            )
            .order_by(
                'schedule_date',
                'start_time',
            )
        )

        return Response(
            AcademicTestScheduleSerializer(
                schedules,
                many=True,
            ).data
        )

    def post(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {
                    'error':
                        'Test not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        serializer = (
            AcademicTestScheduleSerializer(
                data=request.data
            )
        )

        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        schedule = (
            serializer.save(
                test=test
            )
        )

        return Response(
            AcademicTestScheduleSerializer(
                schedule
            ).data,
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# SCHEDULE DETAIL / EDIT / DELETE
# =========================================================

class AcademicTestScheduleDetailView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        schedule_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        return Response(
            AcademicTestScheduleSerializer(
                schedule
            ).data
        )

    def patch(
        self,
        request,
        schedule_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        serializer = (
            AcademicTestScheduleSerializer(
                schedule,
                data=request.data,
                partial=True,
            )
        )

        if not serializer.is_valid():
            return Response(
                serializer.errors,
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        serializer.save()

        return Response(
            serializer.data
        )

    def delete(
        self,
        request,
        schedule_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        schedule.delete()

        return Response(
            status=(
                status
                .HTTP_204_NO_CONTENT
            )
        )


# =========================================================
# AVAILABLE ENROLLED STUDENTS FOR A BATCH
# =========================================================

class AcademicBatchAvailableStudentsView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        schedule_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        test = (
            schedule.test
        )

        subject = (
            test.subject
        )

        enrollments = (
            Enrollment.objects
            .filter(
                subject=subject
            )
            .select_related(
                'student',
                'student__department',
            )
            .order_by(
                'student__last_name',
                'student__first_name',
                'student__username',
            )
        )

        data = []

        for enrollment in enrollments:
            student = (
                enrollment.student
            )

            existing_assignment = (
                AcademicTestParticipant
                .objects
                .filter(
                    student=student,
                    schedule__test=test,
                )
                .select_related(
                    'schedule'
                )
                .first()
            )

            data.append({
                'id':
                    student.id,

                'username':
                    student.username,

                'student_number':
                    student.student_number,

                'school_email':
                    student.school_email,

                'first_name':
                    student.first_name,

                'last_name':
                    student.last_name,

                'full_name':
                    _get_full_name(
                        student
                    ),

                'email':
                    student.email,

                'department_id':
                    student.department_id,

                'already_assigned':
                    existing_assignment
                    is not None,

                'assigned_schedule_id': (
                    existing_assignment
                    .schedule_id
                    if existing_assignment
                    else None
                ),

                'assigned_to_this_batch': (
                    existing_assignment
                    is not None
                    and
                    existing_assignment
                    .schedule_id
                    ==
                    schedule.id
                ),
            })

        return Response(
            data
        )


# =========================================================
# BATCH PARTICIPANT LIST / ADD
# =========================================================

class AcademicBatchParticipantListAddView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get(
        self,
        request,
        schedule_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        participants = (
            AcademicTestParticipant
            .objects
            .filter(
                schedule=schedule
            )
            .select_related(
                'student',
                'schedule',
                'schedule__test',
                'schedule__test__subject',
            )
            .order_by(
                'student__last_name',
                'student__first_name',
                'student__username',
            )
        )

        return Response(
            AcademicTestParticipantSerializer(
                participants,
                many=True,
            ).data
        )

    def post(
        self,
        request,
        schedule_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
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
            not student_ids
        ):
            return Response(
                {
                    'error':
                        'Select at least '
                        'one student.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        cleaned_ids = set()

        for student_id in student_ids:
            try:
                cleaned_ids.add(
                    int(student_id)
                )

            except (
                TypeError,
                ValueError,
            ):
                pass

        if not cleaned_ids:
            return Response(
                {
                    'error':
                        'No valid students '
                        'were selected.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        subject = (
            schedule
            .test
            .subject
        )

        # Only students enrolled
        # in this subject are valid.
        valid_student_ids = set(
            Enrollment.objects
            .filter(
                subject=subject,
                student_id__in=
                    cleaned_ids,
            )
            .values_list(
                'student_id',
                flat=True,
            )
        )

        invalid_ids = (
            cleaned_ids
            -
            valid_student_ids
        )

        if invalid_ids:
            return Response(
                {
                    'error':
                        'One or more selected '
                        'students are not '
                        'enrolled in this '
                        'subject.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        current_count = (
            schedule
            .participants
            .count()
        )

        already_here_ids = set(
            schedule.participants
            .filter(
                student_id__in=
                    valid_student_ids
            )
            .values_list(
                'student_id',
                flat=True,
            )
        )

        new_student_ids = (
            valid_student_ids
            -
            already_here_ids
        )

        if (
            current_count
            +
            len(new_student_ids)
            >
            schedule.capacity
        ):
            return Response(
                {
                    'error':
                        'Adding these students '
                        'would exceed the '
                        'batch capacity.'
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        # Student cannot be in two
        # batches for the SAME TEST.
        conflicting_ids = set(
            AcademicTestParticipant
            .objects
            .filter(
                student_id__in=
                    new_student_ids,

                schedule__test=
                    schedule.test,
            )
            .exclude(
                schedule=schedule
            )
            .values_list(
                'student_id',
                flat=True,
            )
        )

        if conflicting_ids:
            return Response(
                {
                    'error':
                        'One or more students '
                        'are already assigned '
                        'to another batch '
                        'for this test.',

                    'student_ids':
                        list(
                            conflicting_ids
                        ),
                },
                status=(
                    status
                    .HTTP_400_BAD_REQUEST
                ),
            )

        participants = []

        for student_id in (
            new_student_ids
        ):
            participants.append(
                AcademicTestParticipant(
                    schedule=schedule,
                    student_id=
                        student_id,
                )
            )

        if participants:
            AcademicTestParticipant.objects.bulk_create(
                participants
            )

        saved = (
            AcademicTestParticipant
            .objects
            .filter(
                schedule=schedule
            )
            .select_related(
                'student',
                'schedule',
                'schedule__test',
                'schedule__test__subject',
            )
            .order_by(
                'student__last_name',
                'student__first_name',
            )
        )

        return Response(
            {
                'message':
                    'Students added to '
                    'batch successfully.',

                'participant_count':
                    saved.count(),

                'participants':
                    AcademicTestParticipantSerializer(
                        saved,
                        many=True,
                    ).data,
            },
            status=(
                status
                .HTTP_201_CREATED
            ),
        )


# =========================================================
# REMOVE STUDENT FROM BATCH
# =========================================================

class AcademicBatchParticipantRemoveView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def delete(
        self,
        request,
        schedule_id,
        student_id,
    ):
        schedule = (
            _get_instructor_schedule(
                request.user,
                schedule_id,
            )
        )

        if schedule is None:
            return Response(
                {
                    'error':
                        'Schedule not found.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        try:
            participant = (
                AcademicTestParticipant
                .objects
                .get(
                    schedule=schedule,
                    student_id=
                        student_id,
                )
            )

        except (
            AcademicTestParticipant
            .DoesNotExist
        ):
            return Response(
                {
                    'error':
                        'Student is not '
                        'in this batch.'
                },
                status=(
                    status
                    .HTTP_404_NOT_FOUND
                ),
            )

        participant.delete()

        return Response(
            status=(
                status
                .HTTP_204_NO_CONTENT
            )
        )


# =========================================================
# =========================================================
# ACADEMIC PAPER GENERATION
# =========================================================
# =========================================================


def _draw_academic_student_page(
    pdf,
    test,
    student,
    questions,
    width,
    height,
    schedule=None,
):
    subject = test.subject

    _draw_registration_marks(
        pdf,
        width,
        height,
    )

    # =====================================================
    # SCHOOL HEADER
    # =====================================================

    pdf.setFont(
        'Helvetica-Bold',
        14,
    )

    pdf.drawCentredString(
        width / 2,
        height - 45,
        (
            'MANUEL S. ENVERGA '
            'UNIVERSITY FOUNDATION'
        ),
    )

    pdf.setFont(
        'Helvetica-Bold',
        12,
    )

    exam_heading = (
        'BOARD EXAM PRACTICE'
        if test.exam_mode == AcademicTest.ExamMode.BOARD_PRACTICE
        else 'ACADEMIC EXAMINATION'
    )

    pdf.drawCentredString(
        width / 2,
        height - 65,
        exam_heading,
    )

    pdf.setFont(
        'Helvetica',
        9,
    )

    department_name = (
        subject.department.name
        if subject.department
        else ''
    )

    if department_name:
        pdf.drawCentredString(
            width / 2,
            height - 82,
            department_name,
        )

    # =====================================================
    # TEST INFORMATION
    # =====================================================

    pdf.setFont(
        'Helvetica',
        10,
    )

    pdf.drawString(
        50,
        height - 115,
        (
            f'Subject: '
            f'{subject.code} - '
            f'{subject.name}'
        ),
    )

    pdf.drawString(
        50,
        height - 133,
        (
            f'Test: '
            f'{test.title}'
        ),
    )

    # =====================================================
    # STUDENT WRITES THESE MANUALLY
    # =====================================================

    pdf.drawString(
        50,
        height - 158,
        'Name:',
    )

    pdf.line(
        90,
        height - 160,
        360,
        height - 160,
    )

    pdf.drawString(
        385,
        height - 158,
        'Date:',
    )

    pdf.line(
        420,
        height - 160,
        540,
        height - 160,
    )

    pdf.drawString(
        50,
        height - 183,
        'Section Code:',
    )

    pdf.line(
        125,
        height - 185,
        300,
        height - 185,
    )

    pdf.drawString(
        330,
        height - 183,
        'Score:',
    )

    pdf.line(
        370,
        height - 185,
        455,
        height - 185,
    )

    pdf.drawString(
        462,
        height - 183,
        f'/ {len(questions)}',
    )

    # =====================================================
    # INSTRUCTIONS
    # =====================================================

    instruction_y = (
        height - 215
    )

    pdf.setFont(
        'Helvetica-Bold',
        9,
    )

    pdf.drawString(
        50,
        instruction_y,
        'Instructions:',
    )

    pdf.setFont(
        'Helvetica',
        8,
    )

    pdf.drawString(
        50,
        instruction_y - 13,
        (
            'Shade only one answer '
            'for each item.'
        ),
    )

    # =====================================================
    # OMR ANSWERS
    # =====================================================

    answer_start = (
        instruction_y - 45
    )

    _draw_answer_sheet(
        pdf,
        questions,
        width,
        height,
        answer_start,
    )


# =========================================================
# SINGLE STUDENT ACADEMIC PAPER
# =========================================================

class GenerateAcademicPaperView(
    APIView
):
    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def post(
        self,
        request,
        test_id,
    ):
        test = (
            _get_instructor_test(
                request.user,
                test_id,
            )
        )

        if test is None:
            return Response(
                {'error': 'Test not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        if test.exam_mode == AcademicTest.ExamMode.BOARD_PRACTICE:
            blueprint_rows = list(
                AcademicBloomBlueprint.objects.filter(test=test)
            )

            total_target = sum(row.target_count for row in blueprint_rows)
            actual_counts = {
                row['bloom_level']: row['total']
                for row in (
                    test.questions
                    .values('bloom_level')
                    .annotate(total=Count('id'))
                )
            }

            incomplete_levels = [
                row.get_bloom_level_display()
                for row in blueprint_rows
                if actual_counts.get(row.bloom_level, 0) < row.target_count
            ]

            if total_target <= 0:
                return Response(
                    {
                        'error': (
                            "Set the Bloom's Taxonomy blueprint before "
                            'generating a board exam practice paper.'
                        )
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            if incomplete_levels:
                return Response(
                    {
                        'error': (
                            'Board exam practice blueprint is incomplete for: '
                            + ', '.join(incomplete_levels)
                            + '.'
                        )
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

        questions = list(
            test.questions
            .select_related('section')
            .all()
            .order_by('order')
        )

        if not questions:
            return Response(
                {'error': 'This test has no questions.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        enrollments = (
            Enrollment.objects
            .filter(
                subject=test.subject,
                student__role=User.Role.STUDENT,
            )
            .select_related('student')
            .order_by(
                'student__last_name',
                'student__first_name',
                'student__username',
            )
        )

        requested_ids = request.data.get('student_ids')
        if requested_ids is not None:
            if not isinstance(requested_ids, list):
                return Response(
                    {'error': 'student_ids must be a list.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            normalized_ids = set()
            for value in requested_ids:
                try:
                    normalized_ids.add(int(value))
                except (TypeError, ValueError):
                    return Response(
                        {'error': 'student_ids contains an invalid student ID.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

            enrolled_ids = set(
                enrollments.values_list('student_id', flat=True)
            )
            invalid_ids = normalized_ids - enrolled_ids
            if invalid_ids:
                return Response(
                    {
                        'error': (
                            'Answer sheets can only be generated for students '
                            'currently enrolled in this subject.'
                        ),
                        'invalid_student_ids': sorted(invalid_ids),
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            enrollments = enrollments.filter(student_id__in=normalized_ids)

        students = [row.student for row in enrollments]

        if not students:
            return Response(
                {
                    'error': (
                        'No enrolled students are available for this subject. '
                        'Enroll students before generating answer sheets.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        branding = _get_school_branding()
        buffer = BytesIO()
        pdf = canvas.Canvas(buffer, pagesize=A4)

        for index, student in enumerate(students):
            if index > 0:
                pdf.showPage()

            paper, _ = AcademicOMRPaper.objects.get_or_create(
                test=test,
                student=student,
                defaults={'version': 'A'},
            )

            # Printing and scanning use the same database-backed paper record.
            # If a paper was previously disabled, printing it again reactivates
            # the QR token so the academic scanner can resolve it correctly.
            if not paper.is_active:
                paper.is_active = True
                paper.save(update_fields=['is_active', 'updated_at'])

            draw_academic_omr_pages(
                pdf,
                paper=paper,
                questions=questions,
                school_name=branding.school_name,
                campus_name=branding.campus_name,
                accent_hex=branding.accent_color,
            )

        pdf.save()
        buffer.seek(0)

        response = HttpResponse(
            buffer.getvalue(),
            content_type='application/pdf',
        )
        response['Content-Disposition'] = (
            'attachment; '
            f'filename="academic_test_{test.id}_personalized_papers.pdf"'
        )
        response['X-EvalSmart-Student-Count'] = str(len(students))

        return response



# =========================================================
# =========================================================
# ACADEMIC RESULTS
# =========================================================
# =========================================================


class AcademicResultListCreateView(
    generics.ListCreateAPIView
):
    serializer_class = (
        AcademicResultSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def check_permissions(self, request):
        super().check_permissions(request)
        if (request.method not in permissions.SAFE_METHODS
                and request.user.role != User.Role.INSTRUCTOR):
            raise PermissionDenied('Only the assigned instructor can change academic results.')

    def get_queryset(self):
        user = (
            self.request.user
        )

        queryset = (
            AcademicResult.objects
            .select_related(
                'test',
                'test__subject',
                'student',
            )
            .all()
        )

        if (
            user.role
            == User.Role.INSTRUCTOR
        ):
            queryset = (
                queryset.filter(
                    test__subject__instructor=
                        user
                )
            )

        elif (
            user.role
            == User.Role.STUDENT
        ):
            queryset = (
                queryset.filter(
                    student=user
                )
            )

        else:
            return (
                AcademicResult.objects
                .none()
            )

        test_id = (
            self.request
            .query_params
            .get(
                'test'
            )
        )

        subject_id = (
            self.request
            .query_params
            .get(
                'subject'
            )
        )

        if test_id:
            queryset = (
                queryset.filter(
                    test_id=
                        test_id
                )
            )

        if subject_id:
            queryset = (
                queryset.filter(
                    test__subject_id=
                        subject_id
                )
            )

        return queryset.order_by(
            '-processed_at'
        )

    def perform_create(
        self,
        serializer,
    ):
        user = (
            self.request.user
        )

        if (
            user.role
            != User.Role.INSTRUCTOR
        ):
            raise PermissionDenied(
                'Only instructors can '
                'create academic results.'
            )

        test = serializer.validated_data['test']
        if test.subject.instructor_id != user.pk:
            raise PermissionDenied('You can only save results for your own subjects.')

        serializer.save()


class AcademicResultDetailView(
    generics.RetrieveUpdateDestroyAPIView
):
    serializer_class = (
        AcademicResultSerializer
    )

    permission_classes = [
        permissions.IsAuthenticated,
    ]

    def get_serializer_class(self):
        # Item keys are exposed only in the instructor's result detail view.
        if self.request.user.role == User.Role.INSTRUCTOR:
            return AcademicResultDetailSerializer
        return AcademicResultSerializer

    def check_permissions(self, request):
        super().check_permissions(request)
        if (request.method not in permissions.SAFE_METHODS
                and request.user.role != User.Role.INSTRUCTOR):
            raise PermissionDenied('Only the assigned instructor can change academic results.')

    def perform_update(self, serializer):
        test = serializer.validated_data.get('test', serializer.instance.test)
        if test.subject.instructor_id != self.request.user.pk:
            raise PermissionDenied('You can only save results for your own subjects.')
        serializer.save()

    def get_queryset(self):
        user = (
            self.request.user
        )

        queryset = (
            AcademicResult.objects
            .select_related(
                'test',
                'test__subject',
                'student',
            )
        )

        if (
            user.role
            == User.Role.INSTRUCTOR
        ):
            return queryset.filter(
                test__subject__instructor=
                    user
            ).prefetch_related('answers')

        if (
            user.role
            == User.Role.STUDENT
        ):
            return queryset.filter(
                student=user
            )

        return (
            AcademicResult.objects
            .none()
        )

class MyAdmissionScheduleBookingView(
    APIView
):
    permission_classes = [
        IsApplicant,
    ]

    def get(
        self,
        request,
    ):
        applicant = request.user

        bookings = (
            AdmissionExamBooking.objects
            .filter(
                applicant=applicant
            )
            .select_related(
                'schedule',
                'schedule__exam',
                'schedule__exam__intake',
            )
            .order_by(
                '-id'
            )
        )

        data = []

        for booking in bookings:
            schedule = booking.schedule
            exam = schedule.exam

            data.append({
                'id':
                    booking.id,

                'schedule_id':
                    schedule.id,

                'exam_id':
                    exam.id,

                'exam_title':
                    exam.title,

                'schedule_date':
                    schedule.schedule_date,

                'start_time':
                    schedule.start_time,

                'end_time':
                    schedule.end_time,

                'booking_deadline':
                    schedule.booking_deadline,

                'is_active':
                    schedule.is_active,
            })

        return Response(
            {
                # Keep old field so existing
                # Flutter code remains compatible.
                'booking':
                    data[0]
                    if data
                    else None,

                # New field for multiple admission exams.
                'bookings':
                    data,
            },
            status=status.HTTP_200_OK,
        )
    
class AssignQuestionsToSectionView(APIView):
    permission_classes = [
        IsOSASOrAdmin,
    ]

    def post(
        self,
        request,
        section_id,
    ):
        try:
            section = (
                AdmissionExamSection.objects
                .select_related('exam')
                .get(id=section_id)
            )
        except AdmissionExamSection.DoesNotExist:
            return Response(
                {
                    'error':
                        'Section not found.'
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        start_item = request.data.get(
            'start_item'
        )

        end_item = request.data.get(
            'end_item'
        )

        try:
            start_item = int(start_item)
            end_item = int(end_item)
        except (
            TypeError,
            ValueError,
        ):
            return Response(
                {
                    'error':
                        'Start and end item '
                        'must be valid numbers.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if (
            start_item <= 0
            or end_item <= 0
            or end_item < start_item
        ):
            return Response(
                {
                    'error':
                        'Invalid item range.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        questions = (
            Question.objects
            .filter(
                exam=section.exam,
                order__gte=start_item,
                order__lte=end_item,
            )
        )

        if not questions.exists():
            return Response(
                {
                    'error':
                        'No questions found '
                        'in the selected range.'
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Remove these questions from any previous section
        Question.objects.filter(
            section=section
        ).update(
            section=None
        )

        questions.update(
            section=section
        )
        return Response(
            {
                'message':
                    'Questions assigned successfully.',
                'section_id':
                    section.id,
                'start_item':
                    start_item,
                'end_item':
                    end_item,
                'question_count':
                    questions.count(),
            },
            status=status.HTTP_200_OK,
        )
