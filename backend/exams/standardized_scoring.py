import re
import unicodedata
from decimal import Decimal, ROUND_HALF_UP

from .answer_key_parser import KNOWN_SECTION_COUNTS


STANDARDIZED_SECTION_TITLES = [
    'VERBAL REASONING',
    'NUMERICAL REASONING',
    'ABSTRACT REASONING',
    'PERCEPTUAL SPEED AND ACCURACY PART 2',
    'MECHANICAL REASONING',
    'SPACE RELATIONS',
    'SPELLING',
    'LANGUAGE USAGE',
]


class StandardizedScoringError(Exception):
    def __init__(self, message, code='STANDARDIZED_SCORING_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


def _normalize(value):
    value = unicodedata.normalize('NFKD', str(value or ''))
    value = value.replace('&', ' AND ')
    value = re.sub(r'[^A-Za-z0-9]+', ' ', value)
    value = re.sub(r'\s+', ' ', value).strip().upper()
    return value


def _as_int(value, *, minimum=None, maximum=None, field='value'):
    try:
        number = int(str(value).strip())
    except (TypeError, ValueError):
        raise StandardizedScoringError(
            f'{field} must be a whole number.',
            code='INVALID_STANDARDIZED_METRIC',
        )

    if minimum is not None and number < minimum:
        raise StandardizedScoringError(
            f'{field} must be at least {minimum}.',
            code='INVALID_STANDARDIZED_METRIC',
        )

    if maximum is not None and number > maximum:
        raise StandardizedScoringError(
            f'{field} must not exceed {maximum}.',
            code='INVALID_STANDARDIZED_METRIC',
        )

    return number


def _answer_key_sections(exam):
    key = exam.answer_key or {}
    sections = key.get('sections') or []

    if not sections:
        raise StandardizedScoringError(
            'Upload and save the admission answer key before scoring.',
            code='ANSWER_KEY_NOT_CONFIGURED',
        )

    result = []
    seen_sections = set()
    for section in sections:
        title = _normalize(section.get('section_title'))
        if title in seen_sections:
            raise StandardizedScoringError('Duplicate section in answer key.', code='INVALID_STANDARDIZED_ANSWER_KEY')
        seen_sections.add(title)
        answers = section.get('answers') or []
        answer_map = {}
        for item in answers:
            try:
                item_number = int(item.get('item'))
            except (TypeError, ValueError):
                continue

            answer = str(item.get('answer') or '').strip().upper()
            if answer:
                if item_number in answer_map:
                    raise StandardizedScoringError('Duplicate item in answer key.', code='INVALID_STANDARDIZED_ANSWER_KEY')
                options = _standardized_options(title, item_number)
                if options is not None and answer not in options:
                    raise StandardizedScoringError(
                        f'Invalid answer {answer} for {section.get("section_title")} item {item_number}. Use the printed bubble label.',
                        code='INVALID_STANDARDIZED_ANSWER_KEY',
                    )
                answer_map[item_number] = answer

        if not answer_map:
            continue

        result.append({
            'section_id': section.get('section_id'),
            'section_title': section.get('section_title') or 'Section',
            'section_order': int(section.get('section_order') or 0),
            'answers': answer_map,
        })

    if not result:
        raise StandardizedScoringError(
            'The saved answer key has no usable answers.',
            code='ANSWER_KEY_EMPTY',
        )

    return sorted(result, key=lambda row: (row['section_order'], row['section_title']))


def _standardized_options(title, item_number):
    if title not in KNOWN_SECTION_COUNTS:
        return None
    if title == 'PERCEPTUAL SPEED AND ACCURACY PART 2':
        return ('1', '2', '3', '4', '5')
    if title == 'MECHANICAL REASONING':
        return ('A', 'B', 'C')
    count = 4 if title in {'SPACE RELATIONS', 'SPELLING'} else 5
    return tuple(('ABCDE' if item_number % 2 else 'FGHJK')[:count])


def _detected_sections(pages):
    detected = {}
    page_numbers = set()

    for page in pages or []:
        if not isinstance(page, dict):
            continue

        page_number = page.get('page_number')
        number = _as_int(page_number, minimum=1, maximum=2, field='Page number')
        if number in page_numbers:
            raise StandardizedScoringError('Submit only one scan per page.', code='DUPLICATE_STANDARDIZED_PAGE')
        page_numbers.add(number)

        for section in page.get('sections') or []:
            title = section.get('section') or section.get('section_title')
            normalized = _normalize(title)
            if not normalized:
                continue

            if normalized in detected:
                raise StandardizedScoringError('A section appears in more than one scan.', code='DUPLICATE_STANDARDIZED_SECTION')

            target = detected.setdefault(normalized, {
                'section_title': title,
                'answers': {},
                'issues': [],
            })

            for answer in section.get('answers') or []:
                try:
                    item_number = int(answer.get('item'))
                except (TypeError, ValueError):
                    continue

                if item_number in target['answers']:
                    raise StandardizedScoringError('A scanned item appears more than once.', code='DUPLICATE_STANDARDIZED_ITEM')

                selected = answer.get('selected_answer')
                if selected is not None:
                    selected = str(selected).strip().upper() or None

                target['answers'][item_number] = {
                    'selected_answer': selected,
                    'status': str(answer.get('status') or 'BLANK').upper(),
                }

            for issue in section.get('issues') or []:
                target['issues'].append(issue)

    return detected, sorted(page_numbers)


def score_standardized_pages(exam, pages, required_sections=None):
    key_sections = _answer_key_sections(exam)

    if required_sections is not None:
        required_normalized = {
            _normalize(title)
            for title in required_sections
            if _normalize(title)
        }
        available = {_normalize(section['section_title']) for section in key_sections}
        missing = sorted(required_normalized - available)
        if missing:
            raise StandardizedScoringError(
                'The answer key is missing required section(s): ' + ', '.join(missing),
                code='INCOMPLETE_STANDARDIZED_ANSWER_KEY',
            )
        key_sections = [
            section
            for section in key_sections
            if _normalize(section['section_title']) in required_normalized
        ]

        if not key_sections:
            raise StandardizedScoringError(
                'No program-required sections match the saved answer key.',
                code='PROGRAM_SECTIONS_NOT_CONFIGURED',
            )

    detected, page_numbers = _detected_sections(pages)

    section_scores = []
    total_raw = 0
    total_items = 0
    total_blank = 0
    total_review = 0

    for key_section in key_sections:
        normalized = _normalize(key_section['section_title'])
        expected_count = KNOWN_SECTION_COUNTS.get(normalized)
        if expected_count is not None and set(key_section['answers']) != set(range(1, expected_count + 1)):
            raise StandardizedScoringError(
                f'The answer key for {key_section["section_title"]} must contain every item from 1 to {expected_count}.',
                code='INCOMPLETE_STANDARDIZED_ANSWER_KEY',
            )
        scanned = detected.get(normalized)

        if scanned is None:
            raise StandardizedScoringError(
                f'Missing scan data for {key_section["section_title"]}.',
                code='INCOMPLETE_STANDARDIZED_SCAN',
            )

        if not set(key_section['answers']).issubset(scanned['answers']):
            raise StandardizedScoringError(
                f'Missing scanned items for {key_section["section_title"]}; rescan the page.',
                code='INCOMPLETE_STANDARDIZED_SCAN',
            )

        raw_score = 0
        blank_count = 0
        review_count = 0
        wrong_count = 0

        for item_number, correct_answer in key_section['answers'].items():
            detected_answer = scanned['answers'].get(item_number)

            if detected_answer is None:
                blank_count += 1
                continue

            status = detected_answer['status']
            selected = detected_answer['selected_answer']

            if status not in {'OK', 'BLANK', 'UNCLEAR', 'MULTIPLE'}:
                raise StandardizedScoringError('Unknown scan status; rescan the page.', code='INVALID_STANDARDIZED_SCAN')
            if (status == 'OK' and selected is None) or (status == 'BLANK' and selected is not None):
                raise StandardizedScoringError('Inconsistent scan answer; rescan the page.', code='INVALID_STANDARDIZED_SCAN')
            options = _standardized_options(normalized, item_number)
            if status == 'OK' and options is not None and selected not in options:
                raise StandardizedScoringError('Invalid detected bubble label; rescan the page.', code='INVALID_STANDARDIZED_SCAN')

            if status in {'UNCLEAR', 'MULTIPLE'}:
                review_count += 1
            elif selected is None or status == 'BLANK':
                blank_count += 1
            elif selected == correct_answer:
                raw_score += 1
            else:
                wrong_count += 1

        item_count = len(key_section['answers'])
        percentage = round((raw_score / item_count) * 100, 2) if item_count else 0.0

        section_scores.append({
            'section_id': key_section['section_id'],
            'section_title': key_section['section_title'],
            'section_order': key_section['section_order'],
            'raw_score': raw_score,
            'total_items': item_count,
            'percentage': percentage,
            'percentile': None,
            'stanine': None,
            'blank_count': blank_count,
            'wrong_count': wrong_count,
            'review_count': review_count,
        })

        total_raw += raw_score
        total_items += item_count
        total_blank += blank_count
        total_review += review_count

    return {
        'pages_received': page_numbers,
        'required_sections': [row['section_title'] for row in key_sections],
        'section_scores': section_scores,
        'score': total_raw,
        'total_items': total_items,
        'percentage': round((total_raw / total_items) * 100, 2) if total_items else 0.0,
        'blank_count': total_blank,
        'review_count': total_review,
    }


def attach_percentile_and_stanine(section_scores, metrics):
    metric_map = {}

    for metric in metrics or []:
        if not isinstance(metric, dict):
            continue
        normalized = _normalize(metric.get('section_title'))
        if normalized:
            metric_map[normalized] = metric

    completed = []
    stanines = []

    for section in section_scores:
        normalized = _normalize(section.get('section_title'))
        metric = metric_map.get(normalized)

        if metric is None:
            raise StandardizedScoringError(
                f'Percentile and stanine are required for {section.get("section_title")}.',
                code='INCOMPLETE_STANDARDIZED_METRICS',
            )

        percentile = _as_int(
            metric.get('percentile'),
            minimum=1,
            maximum=99,
            field=f'{section.get("section_title")} percentile',
        )
        stanine = _as_int(
            metric.get('stanine'),
            minimum=1,
            maximum=9,
            field=f'{section.get("section_title")} stanine',
        )

        row = dict(section)
        row['percentile'] = percentile
        row['stanine'] = stanine
        completed.append(row)
        stanines.append(stanine)

    if not stanines:
        raise StandardizedScoringError(
            'No stanine values were provided.',
            code='INCOMPLETE_STANDARDIZED_METRICS',
        )

    average = Decimal(sum(stanines)) / Decimal(len(stanines))
    average = average.quantize(Decimal('0.01'), rounding=ROUND_HALF_UP)
    overall = int(average.quantize(Decimal('1'), rounding=ROUND_HALF_UP))
    overall = min(9, max(1, overall))

    return completed, average, overall


def validate_standardized_scan_context(pages, *, exam_id, schedule_id, applicant_id):
    """Reject scans retained from another applicant or selection."""
    if not isinstance(pages, list) or not pages:
        raise StandardizedScoringError('Scan the required pages first.', code='INCOMPLETE_STANDARDIZED_SCAN')
    for page in pages:
        if not isinstance(page, dict):
            raise StandardizedScoringError('Invalid scan data.', code='INVALID_STANDARDIZED_SCAN')
        for field, expected in [('exam', exam_id), ('schedule', schedule_id), ('applicant', applicant_id)]:
            value = page.get(field)
            if not isinstance(value, dict) or str(value.get('id')) != str(expected):
                raise StandardizedScoringError(
                    'This scan belongs to a different applicant, exam or schedule. Rescan for the current selection.',
                    code='STANDARDIZED_SCAN_CONTEXT_MISMATCH',
                )
