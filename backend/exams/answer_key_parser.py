import re
import unicodedata
from difflib import SequenceMatcher


# Known item counts for the standardized DAT Level 2 / Form C answer document
# provided by OSAS. These are used only as a fallback when the uploaded TXT has
# no section headings at all. If headings are present, the parser does not
# require this fixed layout.


STANDARDIZED_ADMISSION_PROFILE = [
    {'title': 'VERBAL REASONING', 'item_count': 40, 'order': 1},
    {'title': 'NUMERICAL REASONING', 'item_count': 40, 'order': 2},
    {'title': 'ABSTRACT REASONING', 'item_count': 40, 'order': 3},
    {'title': 'PERCEPTUAL SPEED AND ACCURACY PART 2', 'item_count': 100, 'order': 4},
    {'title': 'MECHANICAL REASONING', 'item_count': 60, 'order': 5},
    {'title': 'SPACE RELATIONS', 'item_count': 50, 'order': 6},
    {'title': 'SPELLING', 'item_count': 40, 'order': 7},
    {'title': 'LANGUAGE USAGE', 'item_count': 40, 'order': 8},
]

KNOWN_SECTION_COUNTS = {
    'VERBAL REASONING': 40,
    'NUMERICAL REASONING': 40,
    'ABSTRACT REASONING': 40,
    'PERCEPTUAL SPEED AND ACCURACY PART 2': 100,
    'MECHANICAL REASONING': 60,
    'SPACE RELATIONS': 50,
    'SPELLING': 40,
    'LANGUAGE USAGE': 40,
}

IGNORED_HEADER_PHRASES = {
    'ANSWER KEY',
    'ANSWERS',
    'KEY',
    'DIFFERENTIAL APTITUDE TESTS',
    'DAT',
    'LEVEL 2',
    'FORM C',
    'PAGE 1',
    'PAGE 2',
}


def _normalize_text(value):
    value = unicodedata.normalize('NFKD', str(value or ''))
    value = value.replace('&', ' AND ')
    value = re.sub(r'[^A-Za-z0-9]+', ' ', value)
    value = re.sub(r'\s+', ' ', value).strip().upper()
    return value


def _normalize_heading(value):
    normalized = _normalize_text(value)
    normalized = re.sub(r'\bSECTION\b', ' ', normalized)
    normalized = re.sub(r'\s+', ' ', normalized).strip()
    return normalized


def _looks_like_ignored_header(line):
    normalized = _normalize_heading(line)

    if not normalized:
        return True

    if normalized in IGNORED_HEADER_PHRASES:
        return True

    if 'LEVEL' in normalized and 'FORM' in normalized:
        return True

    if normalized.startswith('PAGE '):
        return True

    return False


def _best_section_match(line, sections):
    """Return the best configured section for a free-form heading line."""
    candidate = _normalize_heading(line)

    if not candidate or _looks_like_ignored_header(candidate):
        return None

    best = None
    best_score = 0.0

    for section in sections:
        title = _normalize_heading(section.get('title'))
        if not title:
            continue

        if candidate == title:
            return section

        # Permit headings such as "--- Verbal Reasoning ---" or
        # "VERBAL REASONING ANSWERS" without requiring an exact template.
        if candidate in title or title in candidate:
            score = 0.95
        else:
            score = SequenceMatcher(None, candidate, title).ratio()

        if score > best_score:
            best = section
            best_score = score

    return best if best_score >= 0.72 else None


def _extract_numbered_answers(line):
    """
    Accept common forms, including:
      1 A
      1. A
      1) A
      1-A
      1:A
      1=A
      1 A, 2 B, 3 C
    """
    pattern = re.compile(
        r'(?:^|[\s,;|])'
        r'(\d{1,4})'
        r'\s*'
        r'(?:[.)\-:=]\s*|\s+)'
        r'([A-Za-z]|[1-9])'
        r'(?=$|[\s,;|/])'
    )

    return [
        (int(match.group(1)), match.group(2).upper())
        for match in pattern.finditer(line)
    ]


def _extract_bare_answer_sequence(line):
    """
    Accept answer-only rows such as:
      A B C D E
      A,B,C,D,E
      ANSWERS: A B C D E
      A
    The line must contain only single-letter answer tokens after an optional
    ANSWER/ANSWERS/KEY prefix, so normal prose is not mistaken for answers.
    """
    cleaned = str(line or '').strip()
    cleaned = re.sub(
        r'^\s*(?:ANSWER\s*KEY|ANSWERS?|KEY)\s*[:\-]?\s*',
        '',
        cleaned,
        flags=re.IGNORECASE,
    )

    if not cleaned:
        return []

    tokens = [
        token.upper()
        for token in re.split(r'[\s,;|/]+', cleaned)
        if token.strip()
    ]

    if not tokens:
        return []

    if all(re.fullmatch(r'[A-Za-z]', token) for token in tokens):
        return tokens

    if all(re.fullmatch(r'[1-9]', token) for token in tokens):
        return tokens

    return []




def _uses_known_dat_profile(sections):
    normalized_titles = {
        _normalize_heading(section.get('title'))
        for section in sections
    }
    return set(KNOWN_SECTION_COUNTS).issubset(normalized_titles)

def _expected_count_for_title(title):
    normalized = _normalize_heading(title)
    return KNOWN_SECTION_COUNTS.get(normalized)


def _ordered_answers(answer_map):
    return [
        {
            'item': item_number,
            'answer': answer_map[item_number],
        }
        for item_number in sorted(answer_map)
    ]


def parse_flexible_answer_key(content, configured_sections):
    """
    Parse a TXT answer key without requiring one exact template.

    configured_sections is a list of dictionaries with at least:
      id, title, order

    The result is JSON-safe and suitable for previewing or storing directly in
    AdmissionExam.answer_key.
    """
    content = str(content or '').replace('\r\n', '\n').replace('\r', '\n')

    sections = sorted(
        [
            {
                'id': section.get('id'),
                'title': str(section.get('title') or '').strip(),
                'order': int(section.get('order') or 0),
            }
            for section in configured_sections
        ],
        key=lambda item: (item['order'], item['id'] or 0),
    )

    warnings = []
    errors = []
    uses_known_dat_profile = _uses_known_dat_profile(sections)

    if not sections:
        return {
            'sections': [],
            'total_answers': 0,
            'warnings': [],
            'errors': [
                'Create the admission exam sections before uploading the answer key.'
            ],
            'can_save': False,
        }

    answers_by_section = {
        section['id']: {}
        for section in sections
    }

    sequential_by_section = {
        section['id']: []
        for section in sections
    }

    current_section_id = None
    unassigned_sequence = []
    used_explicit_headings = False

    lines = content.split('\n')

    for raw_line in lines:
        line = raw_line.strip()
        if not line:
            continue

        matched_section = _best_section_match(line, sections)
        if matched_section is not None:
            current_section_id = matched_section['id']
            used_explicit_headings = True
            continue

        if _looks_like_ignored_header(line):
            continue

        bare_answers = _extract_bare_answer_sequence(line)
        if bare_answers:
            if current_section_id is not None:
                sequential_by_section[current_section_id].extend(bare_answers)
            else:
                unassigned_sequence.extend(
                    (None, answer)
                    for answer in bare_answers
                )
            continue

        numbered = _extract_numbered_answers(line)
        if numbered:
            target = (
                answers_by_section[current_section_id]
                if current_section_id is not None
                else None
            )

            if target is None:
                for item_number, answer in numbered:
                    unassigned_sequence.append((item_number, answer))
                continue

            for item_number, answer in numbered:
                if item_number in target and target[item_number] != answer:
                    errors.append(
                        f'Duplicate answer for item {item_number} in '
                        f'{next(s["title"] for s in sections if s["id"] == current_section_id)}.'
                    )
                    continue

                target[item_number] = answer
            continue

        # Unrecognized prose is intentionally ignored so files may contain
        # labels/notes without following one strict format.

    # Merge bare sequential answers into a section's explicit answer map.
    for section in sections:
        section_id = section['id']
        sequence = sequential_by_section[section_id]
        if not sequence:
            continue

        target = answers_by_section[section_id]
        next_item = 1

        for answer in sequence:
            while next_item in target:
                next_item += 1
            target[next_item] = answer
            next_item += 1

    # If the TXT has no recognizable section headings, split the flat sequence
    # automatically when the configured sections match a known standardized
    # layout. This allows files that are simply "A B C ..." or numbered answers.
    if unassigned_sequence:
        any_section_answers = any(answers_by_section[section['id']] for section in sections)

        if any_section_answers or used_explicit_headings:
            errors.append(
                'Some answers could not be matched to a section. '
                'Place them under a recognizable section heading.'
            )
        elif len(sections) == 1:
            target = answers_by_section[sections[0]['id']]
            for index, (_, answer) in enumerate(unassigned_sequence, start=1):
                target[index] = answer
        else:
            expected_counts = [
                _expected_count_for_title(section['title'])
                if uses_known_dat_profile
                else None
                for section in sections
            ]

            if uses_known_dat_profile and all(count is not None for count in expected_counts):
                flat_answers = [answer for _, answer in unassigned_sequence]
                expected_total = sum(expected_counts)

                if len(flat_answers) != expected_total:
                    errors.append(
                        f'Found {len(flat_answers)} answers, but the configured '
                        f'standardized sections expect {expected_total} answers.'
                    )
                else:
                    cursor = 0
                    for section, expected_count in zip(sections, expected_counts):
                        target = answers_by_section[section['id']]
                        chunk = flat_answers[cursor:cursor + expected_count]
                        for item_number, answer in enumerate(chunk, start=1):
                            target[item_number] = answer
                        cursor += expected_count
            else:
                errors.append(
                    'The file has answers without section headings, and EvalSmart '
                    'cannot safely determine where each section starts. Add section '
                    'names anywhere in the TXT, or upload a key for one section at a time.'
                )

    result_sections = []
    total_answers = 0

    for section in sections:
        section_id = section['id']
        answer_map = answers_by_section[section_id]
        expected_count = (
            _expected_count_for_title(section['title'])
            if uses_known_dat_profile
            else None
        )

        if answer_map:
            max_item = max(answer_map)
            missing = [
                number
                for number in range(1, max_item + 1)
                if number not in answer_map
            ]

            if missing:
                preview = ', '.join(str(number) for number in missing[:8])
                suffix = '...' if len(missing) > 8 else ''
                errors.append(
                    f'{section["title"]} is missing item(s): {preview}{suffix}'
                )

        count = len(answer_map)
        total_answers += count

        if expected_count is not None and count != expected_count:
            errors.append(
                f'{section["title"]}: detected {count} answers; '
                f'expected {expected_count}.'
            )

        result_sections.append({
            'section_id': section_id,
            'section_title': section['title'],
            'section_order': section['order'],
            'answer_count': count,
            'expected_count': expected_count,
            'complete': (
                count > 0
                and (expected_count is None or count == expected_count)
            ),
            'answers': _ordered_answers(answer_map),
        })

    if total_answers == 0 and not errors:
        errors.append('No answer key entries were detected in the TXT file.')

    if not used_explicit_headings and total_answers > 0:
        warnings.append(
            'No section headings were required because EvalSmart was able to '
            'infer the section order from the configured standardized exam.'
        )

    return {
        'sections': result_sections,
        'total_answers': total_answers,
        'warnings': warnings,
        'errors': errors,
        'can_save': total_answers > 0 and not errors,
    }
