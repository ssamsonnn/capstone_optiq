from django.utils import timezone

from rest_framework import (
    permissions,
    status,
)

from rest_framework.views import APIView
from rest_framework.response import Response

from accounts.models import User

from subjects.models import Enrollment

from .models import (
    AcademicTest,
    AcademicTestSchedule,
    AcademicTestParticipant,
    AcademicResult,
)


# =========================================================
# HELPERS
# =========================================================

def _student_full_name(
    student,
):
    first_name = (
        student.first_name
        or ''
    ).strip()

    last_name = (
        student.last_name
        or ''
    ).strip()

    full_name = (
        f'{first_name} '
        f'{last_name}'
    ).strip()

    if full_name:
        return full_name

    return student.username


def _get_test_status(
    test,
    schedule=None,
):
    now = timezone.localtime()

    # =====================================================
    # USE BATCH SCHEDULE FIRST
    # =====================================================

    if schedule is not None:
        schedule_start = (
            timezone.make_aware(
                timezone.datetime.combine(
                    schedule.schedule_date,
                    schedule.start_time,
                ),
                timezone.get_current_timezone(),
            )
        )

        schedule_end = (
            timezone.make_aware(
                timezone.datetime.combine(
                    schedule.schedule_date,
                    schedule.end_time,
                ),
                timezone.get_current_timezone(),
            )
        )

        if now < schedule_start:
            return 'UPCOMING'

        if (
            schedule_start
            <= now
            <= schedule_end
        ):
            return 'ONGOING'

        return 'COMPLETED'

    # =====================================================
    # FALLBACK TO TEST START / END DATE
    # =====================================================

    if (
        test.start_date
        is not None
        and now < test.start_date
    ):
        return 'UPCOMING'

    if (
        test.start_date
        is not None
        and test.end_date
        is not None
        and test.start_date
        <= now
        <= test.end_date
    ):
        return 'ONGOING'

    if (
        test.end_date
        is not None
        and now > test.end_date
    ):
        return 'COMPLETED'

    return 'UPCOMING'


# =========================================================
# =========================================================
# STUDENT ACADEMIC CALENDAR
# =========================================================
# =========================================================

class StudentAcademicCalendarView(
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
                        'view the academic '
                        'calendar.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        # =====================================================
        # SUBJECTS THE STUDENT IS ENROLLED IN
        # =====================================================

        enrolled_subject_ids = list(
            Enrollment.objects
            .filter(
                student=student,
            )
            .values_list(
                'subject_id',
                flat=True,
            )
        )

        if not enrolled_subject_ids:
            return Response(
                [],
                status=(
                    status.HTTP_200_OK
                ),
            )

        # =====================================================
        # GET ALL ACTIVE TESTS FROM ENROLLED SUBJECTS
        #
        # IMPORTANT:
        # NO QUESTIONS ARE RETURNED HERE.
        # =====================================================

        tests = (
            AcademicTest.objects
            .filter(
                subject_id__in=
                    enrolled_subject_ids,

                is_active=True,
            )
            .select_related(
                'subject',
                'subject__department',
                'subject__instructor',
            )
            .order_by(
                'start_date',
                'created_at',
            )
        )

        calendar_items = []

        for test in tests:
            # =================================================
            # FIND THE STUDENT'S ASSIGNED BATCH
            # =================================================

            participant = (
                AcademicTestParticipant
                .objects
                .filter(
                    student=student,
                    schedule__test=test,
                )
                .select_related(
                    'schedule',
                )
                .first()
            )

            schedule = (
                participant.schedule
                if participant
                else None
            )

            # =================================================
            # RESULT
            # =================================================

            result = (
                AcademicResult.objects
                .filter(
                    test=test,
                    student=student,
                )
                .first()
            )

            test_status = (
                _get_test_status(
                    test,
                    schedule=schedule,
                )
            )

            # =================================================
            # SCORE DISPLAY STATE
            # =================================================

            if result is not None:
                score_status = (
                    'AVAILABLE'
                )

                score = (
                    result.score
                )

                total_items = (
                    result.total_items
                )

                result_status = (
                    result.status
                )

            elif (
                test_status
                == 'COMPLETED'
            ):
                score_status = (
                    'PENDING'
                )

                score = None
                total_items = None
                result_status = None

            else:
                score_status = (
                    'NOT_AVAILABLE'
                )

                score = None
                total_items = None
                result_status = None

            # =================================================
            # INSTRUCTOR NAME
            # =================================================

            instructor = (
                test.subject.instructor
            )

            instructor_name = ''

            if instructor is not None:
                instructor_name = (
                    _student_full_name(
                        instructor
                    )
                )

            # =================================================
            # SAFE CALENDAR OBJECT
            # =================================================

            item = {
                'test_id':
                    test.id,

                'title':
                    test.title,

                'description':
                    test.description,

                'subject_id':
                    test.subject.id,

                'subject_code':
                    test.subject.code,

                'subject_name':
                    test.subject.name,

                'department_name': (
                    test.subject
                    .department
                    .name
                    if test.subject.department
                    else ''
                ),

                'instructor_name':
                    instructor_name,

                'test_start_date':
                    test.start_date,

                'test_end_date':
                    test.end_date,

                'status':
                    test_status,

                'has_batch':
                    schedule is not None,

                'schedule_id': (
                    schedule.id
                    if schedule
                    else None
                ),

                'schedule_date': (
                    schedule.schedule_date
                    if schedule
                    else None
                ),

                'start_time': (
                    schedule.start_time
                    if schedule
                    else None
                ),

                'end_time': (
                    schedule.end_time
                    if schedule
                    else None
                ),

                'score_status':
                    score_status,

                'score':
                    score,

                'total_items':
                    total_items,

                'result_status':
                    result_status,
            }

            calendar_items.append(
                item
            )

        return Response(
            calendar_items,
            status=(
                status.HTTP_200_OK
            ),
        )


# =========================================================
# STUDENT ACADEMIC TEST DETAIL
#
# SAFE DETAIL ONLY.
# NO QUESTIONNAIRE / ANSWER KEY.
# =========================================================

class StudentAcademicTestDetailView(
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
                        'view this test '
                        'information.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        # =====================================================
        # STUDENT MUST BE ENROLLED
        # =====================================================

        enrollment = (
            Enrollment.objects
            .filter(
                student=student,
                subject__academic_tests__id=
                    test_id,
            )
            .select_related(
                'subject',
            )
            .first()
        )

        if enrollment is None:
            return Response(
                {
                    'error':
                        'You are not enrolled '
                        'in the subject of '
                        'this test.'
                },
                status=(
                    status
                    .HTTP_403_FORBIDDEN
                ),
            )

        try:
            test = (
                AcademicTest.objects
                .select_related(
                    'subject',
                    'subject__department',
                    'subject__instructor',
                )
                .get(
                    id=test_id,
                    subject=
                        enrollment.subject,
                    is_active=True,
                )
            )

        except AcademicTest.DoesNotExist:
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

        participant = (
            AcademicTestParticipant
            .objects
            .filter(
                student=student,
                schedule__test=test,
            )
            .select_related(
                'schedule',
            )
            .first()
        )

        schedule = (
            participant.schedule
            if participant
            else None
        )

        result = (
            AcademicResult.objects
            .filter(
                test=test,
                student=student,
            )
            .first()
        )

        test_status = (
            _get_test_status(
                test,
                schedule=schedule,
            )
        )

        if result:
            score_status = (
                'AVAILABLE'
            )

        elif (
            test_status
            == 'COMPLETED'
        ):
            score_status = (
                'PENDING'
            )

        else:
            score_status = (
                'NOT_AVAILABLE'
            )

        instructor = (
            test.subject.instructor
        )

        data = {
            'test_id':
                test.id,

            'title':
                test.title,

            'description':
                test.description,

            'subject_id':
                test.subject.id,

            'subject_code':
                test.subject.code,

            'subject_name':
                test.subject.name,

            'department_name': (
                test.subject
                .department
                .name
                if test.subject.department
                else ''
            ),

            'instructor_name': (
                _student_full_name(
                    instructor
                )
                if instructor
                else ''
            ),

            'status':
                test_status,

            'test_start_date':
                test.start_date,

            'test_end_date':
                test.end_date,

            'has_batch':
                schedule is not None,

            'schedule_id': (
                schedule.id
                if schedule
                else None
            ),

            'schedule_date': (
                schedule.schedule_date
                if schedule
                else None
            ),

            'start_time': (
                schedule.start_time
                if schedule
                else None
            ),

            'end_time': (
                schedule.end_time
                if schedule
                else None
            ),

            'score_status':
                score_status,

            'score': (
                result.score
                if result
                else None
            ),

            'total_items': (
                result.total_items
                if result
                else None
            ),

            'result_status': (
                result.status
                if result
                else None
            ),
        }

        return Response(
            data,
            status=(
                status.HTTP_200_OK
            ),
        )