"""Strict, additive TXT imports for the instructor's own Question Bank."""
import re

from django.db import transaction
from rest_framework import permissions, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import User
from subjects.models import Subject
from .models import AcademicQuestionBankItem
from .serializers import AcademicQuestionBankItemSerializer

MAX_FILE_BYTES = 2 * 1024 * 1024
MAX_QUESTIONS = 1000
CONTENT_FIELDS = (
    'question_text', 'choice_a', 'choice_b', 'choice_c', 'choice_d',
    'correct_answer',
)


def parse_bank_txt(content):
    """Accept numbered items, wrapped text, A-D choices and Answer: A-D.

    Reject the entire upload on malformed input, rather than silently losing
    items. Blank lines are optional. Legacy Bloom annotations are ignored;
    the same classifier as manual Question Bank creation determines the label.
    """
    questions = []
    current = None
    active_field = None
    seen_numbers = set()

    def finish():
        if current is None:
            return
        missing = [field for field in CONTENT_FIELDS if not current.get(field)]
        if missing:
            raise ValueError(
                f"Question {current['_number']} (line {current['_line']}): "
                f"missing {', '.join(missing)}. Nothing was imported."
            )
        questions.append({field: current[field] for field in CONTENT_FIELDS})

    for line_number, raw_line in enumerate(content.lstrip('\ufeff').splitlines(), 1):
        line = raw_line.strip()
        if not line:
            continue
        heading = re.match(r'^(\d+)[.)]\s*(.*)$', line)
        if heading:
            finish()
            number = int(heading.group(1))
            if number < 1 or number in seen_numbers:
                raise ValueError(f'Line {line_number}: question numbers must be positive and unique.')
            seen_numbers.add(number)
            if len(seen_numbers) > MAX_QUESTIONS:
                raise ValueError(f'Upload at most {MAX_QUESTIONS} questions per file.')
            current = {'question_text': heading.group(2).strip(),
                       '_number': number, '_line': line_number}
            active_field = 'question_text'
            continue
        if current is None:
            raise ValueError(f'Line {line_number}: start each question with a number, e.g. 1. What is RAM?')
        choice = re.match(r'^([A-D])[.)]\s*(.*)$', line, re.IGNORECASE)
        if choice:
            if 'correct_answer' in current:
                raise ValueError(f'Line {line_number}: put choices before Answer, or number the next question.')
            field = f'choice_{choice.group(1).lower()}'
            if field in current:
                raise ValueError(f'Line {line_number}: choice {choice.group(1).upper()} occurs twice.')
            current[field] = choice.group(2).strip()
            active_field = field
        elif re.match(r'^ANSWER\s*:', line, re.IGNORECASE):
            answer = line.split(':', 1)[1].strip().upper()
            if answer not in 'ABCD' or len(answer) != 1 or 'correct_answer' in current:
                raise ValueError(f'Line {line_number}: use exactly one Answer: A, B, C, or D per question.')
            current['correct_answer'] = answer
            active_field = None
        elif re.match(r'^BLOOM\s*:', line, re.IGNORECASE):
            continue
        elif active_field:
            current[active_field] = (current[active_field] + '\n' + line).strip()
        else:
            raise ValueError(f'Line {line_number}: unexpected text after Answer. Number the next question.')
    finish()
    if not questions:
        raise ValueError('The file is empty. Add numbered questions with A-D choices and Answer: A-D.')
    return questions


def _fingerprint(item):
    # Preserve case: code and case-sensitive answer choices may differ.
    return tuple(str(item[field]).strip().replace('\r\n', '\n') for field in CONTENT_FIELDS)


class AcademicQuestionBankImportView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request, subject_id):
        if request.user.role != User.Role.INSTRUCTOR:
            return Response({'error': 'Only the assigned instructor can import questions.'}, status=403)
        # The subject lock serializes imports to this subject on PostgreSQL.
        with transaction.atomic():
            subject = Subject.objects.select_for_update().filter(
                pk=subject_id, instructor=request.user, is_active=True,
            ).first()
            if subject is None:
                return Response({'error': 'Subject not found or not assigned to you.'}, status=403)
            uploaded = request.FILES.get('file')
            if uploaded is None or not uploaded.name.lower().endswith('.txt'):
                return Response({'error': 'Choose a .txt file.'}, status=400)
            if uploaded.size > MAX_FILE_BYTES:
                return Response({'error': 'The TXT file must be 2 MB or smaller.'}, status=400)
            try:
                questions = parse_bank_txt(uploaded.read().decode('utf-8-sig'))
            except UnicodeDecodeError:
                return Response({'error': 'Save the TXT file using UTF-8 encoding.'}, status=400)
            except ValueError as exc:
                return Response({'error': str(exc)}, status=400)

            metadata = {
                'usage_type': request.data.get('usage_type', 'BOTH'),
                'difficulty': request.data.get('difficulty', 'MEDIUM'),
                'topic': request.data.get('topic', ''),
                'source_reference': request.data.get('source_reference', ''),
            }
            validated = []
            for index, question in enumerate(questions, 1):
                serializer = AcademicQuestionBankItemSerializer(data={**question, **metadata})
                if not serializer.is_valid():
                    errors = '; '.join(
                        f"{field}: {' '.join(map(str, messages))}"
                        for field, messages in serializer.errors.items()
                    )
                    return Response({'error': f'Item {index}: {errors} Nothing was imported.'}, status=400)
                validated.append(serializer)

            existing = set(_fingerprint(item) for item in
                           AcademicQuestionBankItem.objects.filter(
                               subject=subject, created_by=request.user,
                           ).values(*CONTENT_FIELDS))
            imported = skipped = 0
            bloom_counts = {}
            for serializer in validated:
                key = _fingerprint(serializer.validated_data)
                if key in existing:
                    skipped += 1
                    continue
                item = serializer.save(subject=subject, created_by=request.user)
                existing.add(key)
                imported += 1
                bloom_counts[item.bloom_level] = bloom_counts.get(item.bloom_level, 0) + 1

            return Response({
                'imported_count': imported,
                'skipped_count': skipped,
                'total_count': len(questions),
                'bloom_counts': bloom_counts,
            }, status=status.HTTP_201_CREATED if imported else status.HTTP_200_OK)
