from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework import permissions
from rest_framework.throttling import UserRateThrottle

from accounts.permissions import IsOSASOrAdmin
from accounts.models import ApplicantApplication

from .models import AdmissionExamSchedule
from .omr import (
    OMR_ITEMS_PER_PAGE,
    OMRScanError,
    scan_admission_omr_page,
    total_omr_pages,
)

from .standardized_omr import (
    DAT_LEVEL_2_FORM_C,
    StandardizedOMRScanError,
    scan_standardized_omr_page,
)


def _uploaded_scan_is_image(image_file):
    """
    Browser/Web Flutter multipart uploads created from raw bytes may arrive as
    application/octet-stream even when the captured bytes are a JPEG. Accept
    that generic MIME type only when the filename has a supported image
    extension. The OMR decoder still validates the actual image bytes later.
    """
    content_type = (getattr(image_file, 'content_type', '') or '').lower().strip()
    filename = (getattr(image_file, 'name', '') or '').lower().strip()

    if content_type.startswith('image/'):
        return True

    if content_type in {
        'application/octet-stream',
        'binary/octet-stream',
        'application/binary',
        '',
    }:
        return filename.endswith(('.jpg', '.jpeg', '.png', '.webp'))

    return False


class CaptureCheckThrottle(UserRateThrottle):
    scope = 'camera_capture'
    rate = '90/min'


class CameraCaptureCheckView(APIView):
    """A preview check only; personalized ownership is rechecked at final scan."""
    permission_classes = [permissions.IsAuthenticated]
    throttle_classes = [CaptureCheckThrottle]

    def post(self, request):
        mode = request.data.get('mode')
        roles = {'academic': {'INSTRUCTOR'}, 'standardized': {'OSAS', 'ADMIN'}}
        if mode not in roles:
            return Response({'error': 'Invalid capture mode.'}, status=400)
        if request.user.role not in roles[mode]:
            return Response({'error': 'You cannot use this scanner.'}, status=403)
        image = request.FILES.get('image')
        if image is None or not _uploaded_scan_is_image(image):
            return Response({'error': 'A camera preview image is required.'}, status=400)
        if image.size > 3 * 1024 * 1024:
            return Response({'error': 'The preview must be 3 MB or smaller.'}, status=400)
        from .capture_readiness import check_capture
        try:
            data = check_capture(
                image.read(), mode=mode,
                page_number=request.data.get('page_number', 1),
                template_code=request.data.get('template_code', 'DAT_L2_FORM_C'),
            )
            return Response(data)
        except (ValueError, TypeError) as exc:
            return Response({'error': str(exc)}, status=400)
        except Exception:
            return Response({'ready': False, 'message': 'Show a clear, complete page.',
                             'code': 'PREVIEW_PROCESSING_FAILED'})


class AdmissionScannerContextView(APIView):
    permission_classes = [IsOSASOrAdmin]

    def get(self, request, exam_id, schedule_id):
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
                {'error': 'Admission exam schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        exam = schedule.exam
        questions = list(
            exam.questions
            .all()
            .order_by('order')
        )

        bookings = list(
            schedule.bookings
            .select_related('applicant')
            .all()
            .order_by(
                'applicant__last_name',
                'applicant__first_name',
                'applicant__username',
            )
        )

        applications_by_applicant = {}
        if exam.intake_id and bookings:
            applications = (
                ApplicantApplication.objects
                .filter(
                    intake_id=exam.intake_id,
                    applicant_id__in=[
                        booking.applicant_id
                        for booking in bookings
                    ],
                )
                .select_related('program')
            )
            applications_by_applicant = {
                application.applicant_id: application
                for application in applications
            }

        def applicant_payload(booking):
            application = applications_by_applicant.get(booking.applicant_id)
            program_payload = None

            if application is not None and application.program_id:
                program = application.program
                required_sections = list(
                    program.required_standardized_sections or []
                )
                program_payload = {
                    'id': program.id,
                    'code': program.code,
                    'name': program.name,
                    'required_stanine': program.required_stanine,
                    'required_sections': required_sections,
                    'sections_configured': bool(required_sections),
                    'qualification_configured': bool(
                        required_sections
                        and program.required_stanine is not None
                    ),
                }

            return {
                'id': booking.applicant.id,
                'username': booking.applicant.username,
                'first_name': booking.applicant.first_name,
                'last_name': booking.applicant.last_name,
                'email': booking.applicant.email,
                'program': program_payload,
            }

        total_pages = total_omr_pages(len(questions))

        return Response({
            'exam': {
                'id': exam.id,
                'title': exam.title,
                'question_count': len(questions),
            },
            'schedule': {
                'id': schedule.id,
                'schedule_date': schedule.schedule_date,
                'start_time': schedule.start_time,
                'end_time': schedule.end_time,
            },
            'items_per_page': OMR_ITEMS_PER_PAGE,
            'total_pages': total_pages,
            'booked_count': len(bookings),
            'standardized_templates': [
                {
                    'code': DAT_LEVEL_2_FORM_C['code'],
                    'name': DAT_LEVEL_2_FORM_C['name'],
                    'page_count': DAT_LEVEL_2_FORM_C['page_count'],
                },
            ],
            'applicants': [
                applicant_payload(booking)
                for booking in bookings
            ],
        })


class AdmissionOMRScanView(APIView):
    permission_classes = [IsOSASOrAdmin]

    def post(self, request, exam_id, schedule_id):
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
                {'error': 'Admission exam schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        image_file = request.FILES.get('image')
        if image_file is None:
            return Response(
                {'error': 'A scanned answer-sheet image is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not _uploaded_scan_is_image(image_file):
            return Response(
                {
                    'error': (
                        'The scanner accepts JPG, JPEG, PNG, or WEBP image '
                        'files only.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if image_file.size > 15 * 1024 * 1024:
            return Response(
                {'error': 'The scan image must be 15 MB or smaller.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        questions = list(
            schedule.exam.questions
            .all()
            .order_by('order')
        )

        try:
            scan = scan_admission_omr_page(
                image_file.read(),
                exam_id=exam_id,
                schedule_id=schedule_id,
                questions=questions,
            )
        except OMRScanError as exc:
            return Response(
                {
                    'error': exc.message,
                    'code': exc.code,
                },
                status=status.HTTP_400_BAD_REQUEST,
            )
        except Exception:
            return Response(
                {
                    'error': (
                        'The sheet could not be processed. '
                        'Retake the photo with the whole page visible.'
                    ),
                    'code': 'SCAN_PROCESSING_FAILED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        booking = (
            schedule.bookings
            .select_related('applicant')
            .filter(applicant_id=scan['applicant_id'])
            .first()
        )

        if booking is None:
            return Response(
                {
                    'error': (
                        'The detected applicant is not booked '
                        'for the selected exam batch.'
                    ),
                    'code': 'APPLICANT_NOT_IN_BATCH',
                    'detected_applicant_id': scan['applicant_id'],
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        applicant = booking.applicant
        full_name = (
            f'{(applicant.first_name or "").strip()} '
            f'{(applicant.last_name or "").strip()}'
        ).strip() or applicant.username

        scan['applicant'] = {
            'id': applicant.id,
            'username': applicant.username,
            'name': full_name,
            'email': applicant.email,
        }
        scan['exam_title'] = schedule.exam.title
        scan['can_accept_page'] = True

        return Response(scan, status=status.HTTP_200_OK)

class AdmissionStandardizedOMRScanView(APIView):
    """
    Scan the institution's approved standardized answer document without
    modifying the paper. The applicant is selected by OSAS before scanning,
    because the standardized DAT answer document has no EvalSmart applicant-ID
    bubbles or machine code.

    This endpoint intentionally does NOT save a final result yet. It returns
    detected answers for review. Final scoring/integration is the next layer.
    """

    permission_classes = [IsOSASOrAdmin]

    def post(self, request, exam_id, schedule_id):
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
                {'error': 'Admission exam schedule not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        image_file = request.FILES.get('image')
        if image_file is None:
            return Response(
                {'error': 'A standardized answer-sheet image is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not _uploaded_scan_is_image(image_file):
            return Response(
                {
                    'error': (
                        'The scanner accepts JPG, JPEG, PNG, or WEBP image '
                        'files only.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if image_file.size > 15 * 1024 * 1024:
            return Response(
                {'error': 'The scan image must be 15 MB or smaller.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        applicant_id = request.data.get('applicant')
        if not applicant_id:
            return Response(
                {
                    'error': (
                        'Select the applicant before scanning the '
                        'standardized answer sheet.'
                    )
                },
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
                {
                    'error': (
                        'The selected applicant is not booked for this '
                        'exam schedule.'
                    ),
                    'code': 'APPLICANT_NOT_IN_BATCH',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        page_number = request.data.get('page_number')
        template_code = (
            request.data.get('template_code')
            or DAT_LEVEL_2_FORM_C['code']
        )

        try:
            scan = scan_standardized_omr_page(
                image_file.read(),
                template_code=template_code,
                page_number=page_number,
            )
        except StandardizedOMRScanError as exc:
            return Response(
                {
                    'error': exc.message,
                    'code': exc.code,
                },
                status=status.HTTP_400_BAD_REQUEST,
            )
        except Exception:
            return Response(
                {
                    'error': (
                        'The standardized answer sheet could not be '
                        'processed. Keep the complete page visible and '
                        'retake the image.'
                    ),
                    'code': 'STANDARDIZED_SCAN_PROCESSING_FAILED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        applicant = booking.applicant
        full_name = (
            f'{(applicant.first_name or "").strip()} '
            f'{(applicant.last_name or "").strip()}'
        ).strip() or applicant.username

        scan['applicant'] = {
            'id': applicant.id,
            'username': applicant.username,
            'name': full_name,
            'email': applicant.email,
        }
        scan['exam'] = {
            'id': schedule.exam.id,
            'title': schedule.exam.title,
        }
        scan['schedule'] = {
            'id': schedule.id,
            'schedule_date': schedule.schedule_date,
            'start_time': schedule.start_time,
            'end_time': schedule.end_time,
        }
        scan['can_accept_page'] = True

        return Response(scan, status=status.HTTP_200_OK)



# =========================================================
# ACADEMIC OMR SCANNER + RESULTS ANALYTICS
# =========================================================

from django.db import transaction

from accounts.models import User
from subjects.models import Enrollment

from .academic_omr import (
    AcademicOMRScanError,
    decode_academic_paper_qr,
    scan_academic_omr_page,
)
from .models import (
    AcademicTest,
    AcademicOMRPaper,
    AcademicResult,
    AcademicResultAnswer,
    AcademicQuestion,
)
from .serializers import AcademicResultSerializer, AcademicResultDetailSerializer


def _academic_section_payload(test, questions):
    """Serialize the instructor-defined exam sections with their item ranges."""
    orders_by_section = {}
    for question in questions:
        if question.section_id is None:
            continue
        orders_by_section.setdefault(question.section_id, []).append(question.order)

    rows = []
    for section in test.sections.all().order_by('order', 'id'):
        orders = sorted(orders_by_section.get(section.id, []))
        rows.append({
            'id': section.id,
            'title': section.title,
            'instructions': section.instructions or '',
            'order': section.order,
            'question_count': len(orders),
            'start_item': orders[0] if orders else None,
            'end_item': orders[-1] if orders else None,
        })
    return rows


class AcademicOMRScanView(APIView):
    """Direct-camera academic OMR scan.

    The upper-right QR identifies the personalized paper, test, and student.
    No student/test dropdown is required on the scanner screen.
    """

    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        if request.user.role != User.Role.INSTRUCTOR:
            return Response(
                {'error': 'Only instructors can use the academic OMR scanner.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        image_file = request.FILES.get('image')
        if image_file is None:
            return Response(
                {'error': 'A camera-captured answer-sheet image is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not _uploaded_scan_is_image(image_file):
            return Response(
                {'error': 'The scanner accepts JPG, JPEG, PNG, or WEBP images only.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if image_file.size > 15 * 1024 * 1024:
            return Response(
                {'error': 'The scan image must be 15 MB or smaller.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        expected_test_raw = request.data.get('expected_test_id')
        expected_test_id = None
        if expected_test_raw not in (None, '', '0', 0):
            try:
                expected_test_id = int(expected_test_raw)
            except (TypeError, ValueError):
                return Response(
                    {'error': 'The selected exam is invalid.', 'code': 'INVALID_EXPECTED_EXAM'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        image_bytes = image_file.read()

        try:
            qr = decode_academic_paper_qr(image_bytes)
        except AcademicOMRScanError as exc:
            return Response(
                {'error': exc.message, 'code': exc.code},
                status=status.HTTP_400_BAD_REQUEST,
            )
        except Exception:
            return Response(
                {
                    'error': (
                        'The academic answer sheet could not be processed. '
                        'Keep the whole paper visible and retake the scan.'
                    ),
                    'code': 'SCAN_PROCESSING_FAILED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            paper = (
                AcademicOMRPaper.objects
                .select_related('test', 'test__subject', 'student')
                .get(
                    paper_token=qr['paper_token'],
                    is_active=True,
                )
            )
        except (AcademicOMRPaper.DoesNotExist, ValueError):
            return Response(
                {
                    'error': 'This QR is not linked to an active EvalSmart academic paper.',
                    'code': 'PAPER_NOT_FOUND',
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        test = paper.test
        subject = test.subject

        if expected_test_id is not None and test.id != expected_test_id:
            return Response(
                {
                    'error': (
                        f'This paper belongs to {test.title}, not the exam selected in the scanner.'
                    ),
                    'code': 'WRONG_EXAM',
                    'detected_test': {
                        'id': test.id,
                        'title': test.title,
                        'subject_code': subject.code,
                    },
                },
                status=status.HTTP_409_CONFLICT,
            )

        if subject.instructor_id != request.user.id:
            return Response(
                {
                    'error': 'This answer sheet belongs to another instructor.',
                    'code': 'WRONG_INSTRUCTOR',
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        if not Enrollment.objects.filter(
            subject=subject,
            student=paper.student,
        ).exists():
            return Response(
                {
                    'error': (
                        'The student linked to this paper is no longer enrolled '
                        'in this subject.'
                    ),
                    'code': 'STUDENT_NOT_ENROLLED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        questions = list(
            test.questions
            .select_related('source_bank_item', 'section')
            .all()
            .order_by('order')
        )

        try:
            scan = scan_academic_omr_page(
                image_bytes,
                questions=questions,
            )
        except AcademicOMRScanError as exc:
            return Response(
                {'error': exc.message, 'code': exc.code},
                status=status.HTTP_400_BAD_REQUEST,
            )
        except Exception:
            return Response(
                {
                    'error': (
                        'The academic answer sheet could not be processed. '
                        'Retake the scan with better lighting and all four '
                        'corner markers visible.'
                    ),
                    'code': 'SCAN_PROCESSING_FAILED',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if scan['paper_token'] != str(paper.paper_token):
            return Response(
                {
                    'error': 'The paper QR changed during processing. Retake the scan.',
                    'code': 'QR_MISMATCH',
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        full_name = (
            f'{(paper.student.first_name or "").strip()} '
            f'{(paper.student.last_name or "").strip()}'
        ).strip() or paper.student.username

        existing_result = (
            AcademicResult.objects
            .filter(test=test, student=paper.student)
            .first()
        )

        sections = _academic_section_payload(test, questions)
        page_section_ids = {
            answer.get('section')
            for answer in scan.get('answers', [])
            if answer.get('section') is not None
        }
        page_sections = [
            row for row in sections if row['id'] in page_section_ids
        ]

        scan.update({
            'paper_token': str(paper.paper_token),
            'paper_version': paper.version,
            'student': {
                'id': paper.student_id,
                'username': paper.student.username,
                'student_number': (
                    getattr(paper.student, 'student_number', '')
                    or paper.student.username
                ),
                'name': full_name,
                'email': paper.student.email,
            },
            'test': {
                'id': test.id,
                'title': test.title,
                'exam_mode': test.exam_mode,
                'exam_mode_display': test.get_exam_mode_display(),
                'sections': sections,
            },
            'page_sections': page_sections,
            'subject': {
                'id': subject.id,
                'code': subject.code,
                'name': subject.name,
            },
            'existing_result': (
                AcademicResultSerializer(existing_result).data
                if existing_result is not None
                else None
            ),
        })

        return Response(scan, status=status.HTTP_200_OK)


class AcademicOMRSaveResultView(APIView):
    """Validate scanned pages, save one result, and persist per-item answers."""

    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        if request.user.role != User.Role.INSTRUCTOR:
            return Response(
                {'error': 'Only instructors can save academic OMR results.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        paper_token = str(request.data.get('paper_token') or '').strip()
        pages = request.data.get('pages')
        raw_replace = request.data.get('replace_existing', False)
        replace_existing = (
            raw_replace is True
            or str(raw_replace).strip().lower() in {'1', 'true', 'yes'}
        )

        if not paper_token:
            return Response(
                {'error': 'paper_token is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not isinstance(pages, list) or not pages:
            return Response(
                {'error': 'Scanned pages are required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            paper = (
                AcademicOMRPaper.objects
                .select_related('test', 'test__subject', 'student')
                .get(
                    paper_token=paper_token,
                    is_active=True,
                )
            )
        except (AcademicOMRPaper.DoesNotExist, ValueError):
            return Response(
                {'error': 'Academic OMR paper not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        test = paper.test
        subject = test.subject

        if subject.instructor_id != request.user.id:
            return Response(
                {'error': 'This academic paper belongs to another instructor.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        if not Enrollment.objects.filter(
            subject=subject,
            student=paper.student,
        ).exists():
            return Response(
                {'error': 'This student is not enrolled in the subject.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        questions = list(
            test.questions
            .select_related('source_bank_item', 'section')
            .all()
            .order_by('order')
        )
        expected_pages = total_omr_pages(len(questions))
        expected_page_numbers = set(range(1, expected_pages + 1))

        page_map = {}
        for page in pages:
            if not isinstance(page, dict):
                return Response(
                    {'error': 'Invalid scanned page data.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            try:
                page_number = int(page.get('page_number'))
            except (TypeError, ValueError):
                return Response(
                    {'error': 'A scanned page has an invalid page number.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            if page_number in page_map:
                return Response(
                    {'error': f'Page {page_number} was submitted more than once.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            page_map[page_number] = page

        if set(page_map.keys()) != expected_page_numbers:
            missing = sorted(expected_page_numbers - set(page_map.keys()))
            return Response(
                {
                    'error': 'Scan every page before saving the result.',
                    'missing_pages': missing,
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        question_map = {question.id: question for question in questions}
        submitted_answers = {}

        for page_number in sorted(page_map):
            answers = page_map[page_number].get('answers')
            if not isinstance(answers, list):
                return Response(
                    {'error': f'Page {page_number} has invalid answer data.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            for answer in answers:
                if not isinstance(answer, dict):
                    continue

                try:
                    question_id = int(answer.get('question'))
                except (TypeError, ValueError):
                    return Response(
                        {'error': 'A scanned answer has an invalid question ID.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                if question_id not in question_map:
                    return Response(
                        {'error': 'A scanned answer does not belong to this exam.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                if question_id in submitted_answers:
                    return Response(
                        {'error': 'A question was submitted more than once.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                selected = answer.get('selected_answer')
                if selected is not None:
                    selected = str(selected).strip().upper()
                    if selected not in {'A', 'B', 'C', 'D'}:
                        selected = None

                detection_status = str(
                    answer.get('status')
                    or ('OK' if selected else 'BLANK')
                ).strip().upper()

                confidence = answer.get('confidence')
                try:
                    confidence = float(confidence) if confidence is not None else None
                except (TypeError, ValueError):
                    confidence = None

                submitted_answers[question_id] = {
                    'selected_answer': selected,
                    'status': detection_status,
                    'confidence': confidence,
                }

        if set(submitted_answers.keys()) != set(question_map.keys()):
            return Response(
                {
                    'error': (
                        'The scanned pages do not contain every exam item. '
                        'Retake the incomplete page.'
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        score = sum(
            1
            for question_id, answer_data in submitted_answers.items()
            if answer_data['selected_answer'] == question_map[question_id].correct_answer
        )
        total_items = len(questions)

        existing = AcademicResult.objects.filter(
            test=test,
            student=paper.student,
        ).first()

        if existing is not None and not replace_existing:
            return Response(
                {
                    'error': 'A result is already recorded for this student and exam.',
                    'code': 'RESULT_EXISTS',
                    'existing_result': AcademicResultSerializer(existing).data,
                    'scanned_score': score,
                    'scanned_total_items': total_items,
                },
                status=status.HTTP_409_CONFLICT,
            )

        with transaction.atomic():
            result, created = AcademicResult.objects.update_or_create(
                test=test,
                student=paper.student,
                defaults={
                    'score': score,
                    'total_items': total_items,
                },
            )

            # A rescan is a replacement, not an additional response set.
            result.answers.all().delete()

            answer_rows = []
            for question in questions:
                answer_data = submitted_answers[question.id]
                selected = answer_data['selected_answer']
                source_bank_item = question.source_bank_item
                topic = (
                    (source_bank_item.topic or '').strip()
                    if source_bank_item is not None
                    else ''
                )

                answer_rows.append(
                    AcademicResultAnswer(
                        result=result,
                        question=question,
                        question_order=question.order,
                        selected_answer=selected or '',
                        correct_answer=question.correct_answer,
                        is_correct=(selected == question.correct_answer),
                        detection_status=answer_data['status'],
                        confidence=answer_data['confidence'],
                        bloom_level=question.bloom_level or '',
                        topic=topic,
                    )
                )

            AcademicResultAnswer.objects.bulk_create(answer_rows)

        return Response(
            {
                'message': (
                    'Academic result saved successfully.'
                    if created
                    else 'Academic result replaced successfully.'
                ),
                'result': AcademicResultDetailSerializer(result).data,
                'paper_token': str(paper.paper_token),
                'saved_answer_count': len(answer_rows),
            },
            status=(status.HTTP_201_CREATED if created else status.HTTP_200_OK),
        )


class AcademicTestAnalyticsView(APIView):
    """Instructor-only post-exam analytics built from confirmed OMR results."""

    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, test_id):
        if request.user.role != User.Role.INSTRUCTOR:
            return Response(
                {'error': 'Only instructors can view academic analytics.'},
                status=status.HTTP_403_FORBIDDEN,
            )

        try:
            test = (
                AcademicTest.objects
                .select_related('subject')
                .get(
                    id=test_id,
                    subject__instructor=request.user,
                )
            )
        except AcademicTest.DoesNotExist:
            return Response(
                {'error': 'Academic test not found.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        results = list(
            AcademicResult.objects
            .filter(test=test)
            .select_related('student')
            .order_by('-processed_at')
        )

        enrolled_count = Enrollment.objects.filter(subject=test.subject).count()
        scanned_count = len(results)

        percentages = [
            ((result.score / result.total_items) * 100.0)
            if result.total_items > 0
            else 0.0
            for result in results
        ]

        passed_count = sum(1 for result in results if result.status == 'PASSED')
        failed_count = scanned_count - passed_count

        average_score = (
            sum(result.score for result in results) / scanned_count
            if scanned_count
            else 0.0
        )
        average_percentage = (
            sum(percentages) / scanned_count
            if scanned_count
            else 0.0
        )

        highest_score = max((result.score for result in results), default=0)
        lowest_score = min((result.score for result in results), default=0)
        highest_percentage = max(percentages, default=0.0)
        lowest_percentage = min(percentages, default=0.0)

        answer_rows = list(
            AcademicResultAnswer.objects
            .filter(result__test=test)
            .select_related('result', 'result__student', 'question')
            .order_by('question_order')
        )

        by_question = {}
        for row in answer_rows:
            if row.question_id is not None:
                by_question.setdefault(row.question_id, []).append(row)

        questions = list(test.questions.all().order_by('order'))
        item_analysis = []
        for question in questions:
            rows = by_question.get(question.id, [])
            total_responses = len(rows)
            correct_count = sum(1 for row in rows if row.is_correct)
            blank_count = sum(1 for row in rows if not row.selected_answer)
            incorrect_count = max(total_responses - correct_count - blank_count, 0)
            distribution = {
                label: sum(1 for row in rows if row.selected_answer == label)
                for label in ('A', 'B', 'C', 'D')
            }
            difficulty_percentage = (
                (correct_count / total_responses) * 100.0
                if total_responses
                else 0.0
            )
            if total_responses == 0:
                difficulty_level = 'NO DATA'
            elif difficulty_percentage >= 75:
                difficulty_level = 'EASY'
            elif difficulty_percentage >= 50:
                difficulty_level = 'MODERATE'
            else:
                difficulty_level = 'DIFFICULT'

            item_analysis.append({
                'question_id': question.id,
                'order': question.order,
                'question_text': question.question_text,
                'correct_answer': question.correct_answer,
                'bloom_level': question.bloom_level,
                'total_responses': total_responses,
                'correct_count': correct_count,
                'incorrect_count': incorrect_count,
                'blank_count': blank_count,
                'answer_distribution': distribution,
                'difficulty_percentage': round(difficulty_percentage, 2),
                'difficulty_level': difficulty_level,
            })

        bloom_levels = []
        for bloom_value, bloom_label in AcademicQuestion.BloomLevel.choices:
            rows = [row for row in answer_rows if row.bloom_level == bloom_value]
            total_responses = len(rows)
            correct_count = sum(1 for row in rows if row.is_correct)
            percentage = (
                (correct_count / total_responses) * 100.0
                if total_responses
                else 0.0
            )
            bloom_levels.append({
                'bloom_level': bloom_value,
                'bloom_label': bloom_label,
                'total_responses': total_responses,
                'correct_count': correct_count,
                'incorrect_or_blank_count': total_responses - correct_count,
                'percentage': round(percentage, 2),
            })

        topic_map = {}
        for row in answer_rows:
            topic = (row.topic or '').strip() or 'Uncategorized'
            bucket = topic_map.setdefault(
                topic,
                {'total_responses': 0, 'correct_count': 0},
            )
            bucket['total_responses'] += 1
            if row.is_correct:
                bucket['correct_count'] += 1

        topic_performance = []
        for topic, bucket in sorted(topic_map.items(), key=lambda item: item[0].lower()):
            total_responses = bucket['total_responses']
            correct_count = bucket['correct_count']
            percentage = (
                (correct_count / total_responses) * 100.0
                if total_responses
                else 0.0
            )
            topic_performance.append({
                'topic': topic,
                'total_responses': total_responses,
                'correct_count': correct_count,
                'incorrect_or_blank_count': total_responses - correct_count,
                'percentage': round(percentage, 2),
            })

        score_ranges = [
            ('0-49%', 0, 49.999),
            ('50-59%', 50, 59.999),
            ('60-69%', 60, 69.999),
            ('70-79%', 70, 79.999),
            ('80-89%', 80, 89.999),
            ('90-100%', 90, 100.001),
        ]
        score_distribution = []
        for label, minimum, maximum in score_ranges:
            count = sum(
                1
                for value in percentages
                if minimum <= value <= maximum
            )
            score_distribution.append({'range': label, 'count': count})

        student_results = []
        for result, percentage in zip(results, percentages):
            student = result.student
            full_name = (
                f'{(student.first_name or "").strip()} '
                f'{(student.last_name or "").strip()}'
            ).strip() or student.username
            student_results.append({
                'result_id': result.id,
                'student_id': student.id,
                'student_name': full_name,
                'student_number': (
                    getattr(student, 'student_number', '')
                    or student.username
                ),
                'score': result.score,
                'total_items': result.total_items,
                'percentage': round(percentage, 2),
                'status': result.status,
                'processed_at': result.processed_at,
            })

        return Response({
            'test': {
                'id': test.id,
                'title': test.title,
                'exam_mode': test.exam_mode,
                'exam_mode_display': test.get_exam_mode_display(),
                'qualifying_score': test.qualifying_score,
                'question_count': len(questions),
            },
            'subject': {
                'id': test.subject.id,
                'code': test.subject.code,
                'name': test.subject.name,
            },
            'summary': {
                'enrolled_students': enrolled_count,
                'scanned_students': scanned_count,
                'not_yet_scanned': max(enrolled_count - scanned_count, 0),
                'completion_rate': round(
                    (scanned_count / enrolled_count) * 100.0
                    if enrolled_count
                    else 0.0,
                    2,
                ),
                'average_score': round(average_score, 2),
                'average_percentage': round(average_percentage, 2),
                'highest_score': highest_score,
                'lowest_score': lowest_score,
                'highest_percentage': round(highest_percentage, 2),
                'lowest_percentage': round(lowest_percentage, 2),
                'passed_count': passed_count,
                'failed_count': failed_count,
                'pass_rate': round(
                    (passed_count / scanned_count) * 100.0
                    if scanned_count
                    else 0.0,
                    2,
                ),
            },
            'score_distribution': score_distribution,
            'bloom_performance': bloom_levels,
            'topic_performance': topic_performance,
            'item_analysis': item_analysis,
            'student_results': student_results,
            'answer_records_available': len(answer_rows),
        })
