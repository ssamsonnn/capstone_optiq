import math
from datetime import date

import cv2
import numpy as np

from reportlab.lib.colors import HexColor, black, white
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader


# One A4 page holds 100 answers in four columns of 25.
# A 200-item admission exam therefore uses two pages.
OMR_ITEMS_PER_PAGE = 100
OMR_ROWS_PER_COLUMN = 25
OMR_ANSWER_COLUMNS = 4
OMR_APP_ID_DIGITS = 10

OMR_CANONICAL_WIDTH = 1240
OMR_CANONICAL_HEIGHT = 1754

# ReportLab A4 points. Keep every scanner coordinate derived from these values.
PAGE_WIDTH_PT, PAGE_HEIGHT_PT = A4

# Registration marks. These are intentionally plain black squares, not QR codes.
REG_MARK_SIZE_PT = 14
REG_LEFT_X_PT = 26
REG_RIGHT_X_PT = PAGE_WIDTH_PT - 26 - REG_MARK_SIZE_PT
REG_BOTTOM_Y_PT = 26
REG_TOP_Y_PT = PAGE_HEIGHT_PT - 26 - REG_MARK_SIZE_PT

# Machine-readable form code used by the scanner to identify exam, schedule,
# and page. It is intentionally kept small in the footer and is NOT a QR code.
FORM_CODE_BITS = 48
FORM_CODE_START_X_PT = 88
FORM_CODE_Y_PT = 72
FORM_CODE_CELL_PT = 4.8
FORM_CODE_SPACING_PT = 8.3

# Applicant ID grid. The applicant shades this manually on EVERY page so each
# page can be scanned independently.
APP_ID_START_X_PT = 80
APP_ID_TOP_Y_PT = 642
APP_ID_COL_SPACING_PT = 23.0
APP_ID_ROW_SPACING_PT = 7.0
APP_ID_BUBBLE_RADIUS_PT = 3.0

# Answers: up to four columns. The number of active columns and rows per
# column are calculated per page so shorter exams use the available width
# instead of leaving unused columns on the right. A full 100-item page remains
# four columns x 25 rows.
ANSWER_START_Y_PT = 526
ANSWER_ROW_SPACING_PT = 16.2
ANSWER_BUBBLE_RADIUS_PT = 4.0
ANSWER_BUBBLE_OFFSETS_PT = (46, 64, 82, 100)
ANSWER_LAYOUT_LEFT_PT = 38
ANSWER_LAYOUT_RIGHT_PT = 40

ANSWER_LABELS = ('A', 'B', 'C', 'D')

# Formal template defaults. These can later be sourced from a school branding
# settings model without changing the scanner geometry.
DEFAULT_ACCENT_HEX = '#7A0019'


class OMRScanError(Exception):
    def __init__(self, message, code='SCAN_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


def total_omr_pages(question_count):
    if question_count <= 0:
        return 0
    return math.ceil(question_count / OMR_ITEMS_PER_PAGE)


def _draw_registration_marks(pdf):
    pdf.setFillColorRGB(0, 0, 0)
    for x, y in (
        (REG_LEFT_X_PT, REG_TOP_Y_PT),
        (REG_RIGHT_X_PT, REG_TOP_Y_PT),
        (REG_LEFT_X_PT, REG_BOTTOM_Y_PT),
        (REG_RIGHT_X_PT, REG_BOTTOM_Y_PT),
    ):
        pdf.rect(
            x,
            y,
            REG_MARK_SIZE_PT,
            REG_MARK_SIZE_PT,
            stroke=0,
            fill=1,
        )


def _form_checksum(exam_id, schedule_id, page_number, total_pages):
    values = (
        exam_id & 0xFF,
        (exam_id >> 8) & 0xFF,
        schedule_id & 0xFF,
        (schedule_id >> 8) & 0xFF,
        page_number & 0xFF,
        total_pages & 0xFF,
    )
    checksum = 0
    for value in values:
        checksum ^= value
    return checksum & 0xFF


def _int_to_bits(value, width):
    return [
        (value >> shift) & 1
        for shift in range(width - 1, -1, -1)
    ]


def _encode_form_bits(exam_id, schedule_id, page_number, total_pages):
    if exam_id < 0 or exam_id > 0xFFFF:
        raise ValueError('Exam ID is too large for the OMR form code.')
    if schedule_id < 0 or schedule_id > 0xFFFF:
        raise ValueError('Schedule ID is too large for the OMR form code.')
    if page_number < 1 or page_number > 0xFF:
        raise ValueError('Page number is outside the supported OMR range.')

    checksum = _form_checksum(
        exam_id,
        schedule_id,
        page_number,
        total_pages,
    )

    return (
        _int_to_bits(exam_id, 16)
        + _int_to_bits(schedule_id, 16)
        + _int_to_bits(page_number, 8)
        + _int_to_bits(checksum, 8)
    )


def _decode_form_bits(bits, total_pages):
    if len(bits) != FORM_CODE_BITS:
        raise OMRScanError(
            'The OMR form code could not be read.',
            code='FORM_CODE_INVALID',
        )

    def bits_to_int(values):
        result = 0
        for bit in values:
            result = (result << 1) | int(bit)
        return result

    exam_id = bits_to_int(bits[0:16])
    schedule_id = bits_to_int(bits[16:32])
    page_number = bits_to_int(bits[32:40])
    checksum = bits_to_int(bits[40:48])

    expected = _form_checksum(
        exam_id,
        schedule_id,
        page_number,
        total_pages,
    )

    if checksum != expected:
        raise OMRScanError(
            'The OMR form code is damaged or unreadable. Retake the photo.',
            code='FORM_CODE_CHECKSUM',
        )

    return {
        'exam_id': exam_id,
        'schedule_id': schedule_id,
        'page_number': page_number,
    }


def _draw_form_code(
    pdf,
    exam_id,
    schedule_id,
    page_number,
    total_pages,
):
    bits = _encode_form_bits(
        exam_id,
        schedule_id,
        page_number,
        total_pages,
    )

    pdf.setFont('Helvetica-Bold', 7)
    pdf.drawString(
        50,
        FORM_CODE_Y_PT + 1,
        'OMR FORM',
    )

    for index, bit in enumerate(bits):
        x = FORM_CODE_START_X_PT + (index * FORM_CODE_SPACING_PT)
        y = FORM_CODE_Y_PT
        pdf.rect(
            x,
            y,
            FORM_CODE_CELL_PT,
            FORM_CODE_CELL_PT,
            stroke=1,
            fill=1 if bit else 0,
        )


def _normalized_applicant_digits(applicant_id):
    text = str(int(applicant_id))
    if len(text) > OMR_APP_ID_DIGITS:
        raise ValueError(
            f'Applicant ID exceeds {OMR_APP_ID_DIGITS} digits.'
        )
    return text.zfill(OMR_APP_ID_DIGITS)


def _draw_applicant_id_grid(pdf, applicant_id=None):
    """
    Draw a BLANK 10-digit Applicant ID grid.

    applicant_id is intentionally ignored. The answer sheet must stay generic:
    applicants shade their own ID instead of receiving a personalized sheet.
    The parameter is kept for backward compatibility with existing callers.
    """
    pdf.setFillColor(black)
    pdf.setStrokeColor(black)

    pdf.setFont('Helvetica', 5.5)
    for column in range(OMR_APP_ID_DIGITS):
        x = APP_ID_START_X_PT + (column * APP_ID_COL_SPACING_PT)
        pdf.drawCentredString(
            x,
            APP_ID_TOP_Y_PT + 8,
            str(column + 1),
        )

    for digit in range(10):
        y = APP_ID_TOP_Y_PT - (digit * APP_ID_ROW_SPACING_PT)
        pdf.setFont('Helvetica-Bold', 5.8)
        pdf.drawRightString(
            APP_ID_START_X_PT - 12,
            y - 2,
            str(digit),
        )

        for column in range(OMR_APP_ID_DIGITS):
            x = APP_ID_START_X_PT + (column * APP_ID_COL_SPACING_PT)
            pdf.circle(
                x,
                y,
                APP_ID_BUBBLE_RADIUS_PT,
                stroke=1,
                fill=0,
            )

def _answer_page_layout(page_question_count):
    """Return responsive scanner-safe geometry for one answer page.

    The layout expands across the page instead of reserving four fixed columns.
    We aim for roughly 15 rows per column, up to four columns, then increase
    the row count as needed. This makes a 50-item sheet use all four columns
    instead of leaving the right half blank. The row spacing also expands for
    shorter pages so the answer area feels balanced.

    Examples:
      10 questions -> 1 column x 10 rows
      25 questions -> 2 columns x 13 rows
      40 questions -> 3 columns x 14 rows
      50 questions -> 4 columns x 13 rows
      75 questions -> 4 columns x 19 rows
      100 questions -> 4 columns x 25 rows

    The scanner uses this exact helper, keeping printed and scanned coordinates
    synchronized for every supported question count.
    """
    count = max(0, min(int(page_question_count or 0), OMR_ITEMS_PER_PAGE))
    if count == 0:
        return [], 0, ANSWER_ROW_SPACING_PT

    target_rows = 15
    column_count = min(
        OMR_ANSWER_COLUMNS,
        max(1, math.ceil(count / target_rows)),
    )
    rows_per_column = math.ceil(count / column_count)

    max_offset = max(ANSWER_BUBBLE_OFFSETS_PT)
    min_base = ANSWER_LAYOUT_LEFT_PT
    max_base = PAGE_WIDTH_PT - ANSWER_LAYOUT_RIGHT_PT - max_offset

    if column_count == 1:
        positions = [(min_base + max_base) / 2.0]
    else:
        spacing = (max_base - min_base) / (column_count - 1)
        positions = [
            min_base + (index * spacing)
            for index in range(column_count)
        ]

    if rows_per_column <= 1:
        row_spacing = ANSWER_ROW_SPACING_PT
    else:
        usable_height = 388.0
        row_spacing = min(
            30.0,
            usable_height / (rows_per_column - 1),
        )

    return positions, rows_per_column, row_spacing

def _answer_separator_positions(base_positions):
    separators = []
    for left_base, right_base in zip(base_positions, base_positions[1:]):
        left_edge = left_base + max(ANSWER_BUBBLE_OFFSETS_PT)
        right_edge = right_base + 27
        separators.append((left_edge + right_edge) / 2.0)
    return separators


def _draw_answer_block_headers(pdf, base_x):
    pdf.setFillColor(black)
    pdf.setFont('Helvetica-Bold', 7.2)
    for offset, label in zip(ANSWER_BUBBLE_OFFSETS_PT, ANSWER_LABELS):
        pdf.drawCentredString(
            base_x + offset,
            ANSWER_START_Y_PT + 14,
            label,
        )


def _draw_question_answer_row(
    pdf,
    question,
    local_index,
    page_question_count,
):
    base_positions, rows_per_column, row_spacing = _answer_page_layout(
        page_question_count
    )
    if not base_positions or rows_per_column <= 0:
        return

    column = local_index // rows_per_column
    row = local_index % rows_per_column

    base_x = base_positions[column]
    y = ANSWER_START_Y_PT - (row * row_spacing)

    pdf.setFillColor(black)
    pdf.setStrokeColor(black)
    pdf.setLineWidth(0.7)
    pdf.setFont('Helvetica-Bold', 6.4)
    pdf.drawRightString(
        base_x + 27,
        y - 2.1,
        f'{question.order}.',
    )

    for offset in ANSWER_BUBBLE_OFFSETS_PT:
        pdf.circle(
            base_x + offset,
            y,
            ANSWER_BUBBLE_RADIUS_PT,
            stroke=1,
            fill=0,
        )


def _safe_accent_color(accent_hex):
    try:
        return HexColor(accent_hex or DEFAULT_ACCENT_HEX)
    except Exception:
        return HexColor(DEFAULT_ACCENT_HEX)


def _draw_wrapped_lines(
    pdf,
    text,
    *,
    x,
    y,
    max_chars=42,
    line_height=9,
    max_lines=5,
    font='Helvetica',
    font_size=6.8,
):
    words = str(text or '').split()
    lines = []
    current = ''

    for word in words:
        candidate = f'{current} {word}'.strip()
        if len(candidate) <= max_chars:
            current = candidate
        else:
            if current:
                lines.append(current)
            current = word

    if current:
        lines.append(current)

    lines = lines[:max_lines]

    pdf.setFont(font, font_size)
    for index, line in enumerate(lines):
        pdf.drawString(
            x,
            y - (index * line_height),
            line,
        )


def _draw_school_logo(pdf, logo_path, *, x=46, y=748, size=46):
    if not logo_path:
        return

    try:
        image = ImageReader(logo_path)
        pdf.drawImage(
            image,
            x,
            y,
            width=size,
            height=size,
            preserveAspectRatio=True,
            mask='auto',
        )
    except Exception:
        # Branding must never prevent OMR generation.
        return


def _draw_omr_page(
    pdf,
    *,
    exam,
    applicant,
    questions,
    schedule,
    page_number,
    total_pages,
    header,
    paper_title,
    subtitle,
    instructions,
    academic_year,
    accent_hex,
    logo_path,
    footer_text,
):
    width, height = A4
    schedule_id = schedule.id if schedule is not None else 0
    accent = _safe_accent_color(accent_hex)

    # All scanner-critical geometry stays black.
    _draw_registration_marks(pdf)

    # ---------------------------------------------------------
    # FORMAL SCHOOL HEADER
    # ---------------------------------------------------------
    _draw_school_logo(
        pdf,
        logo_path,
        x=48,
        y=752,
        size=44,
    )

    pdf.setFillColor(black)
    pdf.setFont('Helvetica-Bold', 10.5)
    pdf.drawCentredString(
        width / 2,
        810,
        str(header).upper(),
    )

    pdf.setFont('Helvetica', 7.2)
    pdf.drawCentredString(
        width / 2,
        797,
        str(subtitle),
    )

    pdf.setStrokeColor(accent)
    pdf.setLineWidth(1.2)
    pdf.line(145, 787, width - 145, 787)

    pdf.setFillColor(accent)
    pdf.setFont('Helvetica-Bold', 13)
    pdf.drawCentredString(
        width / 2,
        769,
        str(paper_title).upper(),
    )

    pdf.setFillColor(black)
    pdf.setFont('Helvetica-Bold', 9)
    pdf.drawCentredString(
        width / 2,
        754,
        'OMR ANSWER SHEET',
    )

    pdf.setFont('Helvetica', 7)
    pdf.drawCentredString(
        width / 2,
        742,
        str(academic_year),
    )

    badge_x = width - 116
    badge_y = 770
    pdf.setFillColor(accent)
    pdf.roundRect(
        badge_x,
        badge_y,
        76,
        18,
        2,
        stroke=0,
        fill=1,
    )
    pdf.setFillColor(white)
    pdf.setFont('Helvetica-Bold', 6.5)
    pdf.drawCentredString(
        badge_x + 38,
        badge_y + 6,
        f'PAGE {page_number} OF {total_pages}',
    )

    # Blank name field - never pre-filled.
    pdf.setFillColor(black)
    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(42, 716, 'Name:')
    pdf.setLineWidth(0.7)
    pdf.line(76, 714, width - 42, 714)

    # ---------------------------------------------------------
    # COMPACT APPLICANT ID + INSTRUCTIONS
    # ---------------------------------------------------------
    card_bottom = 574
    card_top = 696
    left_x = 40
    left_w = 310
    right_x = 360
    right_w = width - 40 - right_x

    pdf.setStrokeColorRGB(0.70, 0.70, 0.70)
    pdf.setLineWidth(0.7)
    pdf.roundRect(
        left_x,
        card_bottom,
        left_w,
        card_top - card_bottom,
        4,
        stroke=1,
        fill=0,
    )
    pdf.roundRect(
        right_x,
        card_bottom,
        right_w,
        card_top - card_bottom,
        4,
        stroke=1,
        fill=0,
    )

    pdf.setFillColor(accent)
    pdf.roundRect(
        left_x,
        card_top - 20,
        left_w,
        20,
        4,
        stroke=0,
        fill=1,
    )
    pdf.rect(
        left_x,
        card_top - 20,
        left_w,
        5,
        stroke=0,
        fill=1,
    )
    pdf.roundRect(
        right_x,
        card_top - 20,
        right_w,
        20,
        4,
        stroke=0,
        fill=1,
    )
    pdf.rect(
        right_x,
        card_top - 20,
        right_w,
        5,
        stroke=0,
        fill=1,
    )

    pdf.setFillColor(white)
    pdf.setFont('Helvetica-Bold', 7.5)
    pdf.drawCentredString(
        left_x + (left_w / 2),
        card_top - 13,
        'APPLICANT IDENTIFICATION NUMBER',
    )
    pdf.drawCentredString(
        right_x + (right_w / 2),
        card_top - 13,
        'INSTRUCTIONS',
    )

    pdf.setFillColor(black)
    pdf.setFont('Helvetica', 6.2)
    pdf.drawCentredString(
        left_x + (left_w / 2),
        card_top - 31,
        'Shade one circle for each digit. Use leading zeroes if needed.',
    )

    pdf.setFont('Helvetica-Bold', 5.8)
    pdf.drawString(
        left_x + 9,
        APP_ID_TOP_Y_PT + 6,
        'Digit ->',
    )
    _draw_applicant_id_grid(pdf)

    default_instructions = (
        'Use black or blue pen only. Shade one answer completely. '
        'Do not fold, tear, smudge, or write over the black corner marks.'
    )
    instruction_text = str(instructions or default_instructions).strip()
    _draw_wrapped_lines(
        pdf,
        instruction_text,
        x=right_x + 12,
        y=card_top - 34,
        max_chars=36,
        line_height=9,
        max_lines=6,
        font='Helvetica',
        font_size=6.5,
    )

    example_y = card_bottom + 18
    pdf.setFont('Helvetica-Bold', 6.2)
    pdf.drawString(right_x + 12, example_y + 18, 'EXAMPLE')
    pdf.setFont('Helvetica', 6.1)
    pdf.drawString(right_x + 12, example_y + 5, 'Correct:')
    pdf.setFillColor(black)
    pdf.circle(
        right_x + 68,
        example_y + 7,
        4,
        stroke=1,
        fill=1,
    )
    pdf.drawString(right_x + 82, example_y + 5, 'Shade completely.')

    # ---------------------------------------------------------
    # ANSWER AREA
    # ---------------------------------------------------------
    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[
        page_start: page_start + OMR_ITEMS_PER_PAGE
    ]

    if page_questions:
        first_item = page_questions[0].order
        last_item = page_questions[-1].order
        range_label = f'ANSWER SHEET  (Questions {first_item} - {last_item})'
    else:
        range_label = 'ANSWER SHEET'

    pdf.setFillColor(accent)
    pdf.rect(
        40,
        548,
        width - 80,
        18,
        stroke=0,
        fill=1,
    )
    pdf.setFillColor(white)
    pdf.setFont('Helvetica-Bold', 7.5)
    pdf.drawCentredString(
        width / 2,
        554,
        range_label,
    )

    base_positions, _, _ = _answer_page_layout(len(page_questions))

    pdf.setStrokeColorRGB(0.78, 0.78, 0.78)
    pdf.setLineWidth(0.45)
    for x in _answer_separator_positions(base_positions):
        pdf.line(x, 112, x, 544)

    for base_x in base_positions:
        _draw_answer_block_headers(pdf, base_x)

    for local_index, question in enumerate(page_questions):
        _draw_question_answer_row(
            pdf,
            question,
            local_index,
            len(page_questions),
        )

    # ---------------------------------------------------------
    # MACHINE CODE + FOOTER
    # ---------------------------------------------------------
    _draw_form_code(
        pdf,
        exam.id,
        schedule_id,
        page_number,
        total_pages,
    )

    pdf.setStrokeColor(accent)
    pdf.setLineWidth(1.0)
    pdf.line(42, 58, width - 42, 58)

    pdf.setFillColor(black)
    pdf.setFont('Helvetica', 5.8)
    pdf.drawString(
        42,
        46,
        str(footer_text or 'EvalSmart OMR-Based Examination System'),
    )
    pdf.drawRightString(
        width - 42,
        46,
        f'Page {page_number} of {total_pages}',
    )

def draw_admission_omr_pages(
    pdf,
    *,
    exam,
    applicant=None,
    questions,
    schedule=None,
    header='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    paper_title='ADMISSION EXAMINATION',
    subtitle='Lucena City',
    instructions=(
        'Use black or blue pen only. Shade one answer completely. '
        'Do not fold, tear, smudge, or write over the black corner marks.'
    ),
    academic_year=None,
    accent_hex=DEFAULT_ACCENT_HEX,
    logo_path=None,
    footer_text='EvalSmart OMR-Based Examination System',
):
    """
    Draw generic, scanner-ready admission OMR sheets.

    Important:
    - No QR code.
    - No pre-filled applicant name.
    - No pre-filled applicant ID.
    - Applicant ID bubbles appear on every page.
    - Up to 100 answers per A4 page. Shorter pages use a balanced,
      flexible 1-4 column layout instead of leaving empty columns.
    - The small footer form code is machine-readable metadata used by the
      scanner; it is not a QR code.
    - Branding parameters are template-ready for other schools.
    """
    questions = list(questions)
    total_pages = total_omr_pages(len(questions))

    if total_pages == 0:
        return 0

    if not academic_year:
        current_year = date.today().year
        academic_year = f'Academic Year {current_year} - {current_year + 1}'

    for page_number in range(1, total_pages + 1):
        if page_number > 1:
            pdf.showPage()

        _draw_omr_page(
            pdf,
            exam=exam,
            applicant=applicant,
            questions=questions,
            schedule=schedule,
            page_number=page_number,
            total_pages=total_pages,
            header=header,
            paper_title=paper_title,
            subtitle=subtitle,
            instructions=instructions,
            academic_year=academic_year,
            accent_hex=accent_hex,
            logo_path=logo_path,
            footer_text=footer_text,
        )

    return total_pages

def _pt_to_px(x_pt, y_pt):
    x = int(round((x_pt / PAGE_WIDTH_PT) * OMR_CANONICAL_WIDTH))
    y = int(round(((PAGE_HEIGHT_PT - y_pt) / PAGE_HEIGHT_PT) * OMR_CANONICAL_HEIGHT))
    return x, y


def _find_registration_centers(image):
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)
    _, binary = cv2.threshold(
        blurred,
        0,
        255,
        cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU,
    )

    contours, _ = cv2.findContours(
        binary,
        cv2.RETR_EXTERNAL,
        cv2.CHAIN_APPROX_SIMPLE,
    )

    height, width = gray.shape[:2]
    candidates = []

    for contour in contours:
        area = cv2.contourArea(contour)
        if area < 40:
            continue

        x, y, w, h = cv2.boundingRect(contour)
        if w <= 0 or h <= 0:
            continue

        ratio = w / float(h)
        if ratio < 0.55 or ratio > 1.8:
            continue

        center_x = x + (w / 2.0)
        center_y = y + (h / 2.0)

        near_edge = (
            center_x < width * 0.25
            or center_x > width * 0.75
        ) and (
            center_y < height * 0.25
            or center_y > height * 0.75
        )

        if not near_edge:
            continue

        candidates.append((area, center_x, center_y))

    if len(candidates) < 4:
        raise OMRScanError(
            'Could not detect all four corner markers. '
            'Keep the whole paper visible and retake the photo.',
            code='REGISTRATION_MARKS_NOT_FOUND',
        )

    quadrants = {
        'tl': [],
        'tr': [],
        'bl': [],
        'br': [],
    }

    for item in candidates:
        _, cx, cy = item
        if cx < width / 2 and cy < height / 2:
            quadrants['tl'].append(item)
        elif cx >= width / 2 and cy < height / 2:
            quadrants['tr'].append(item)
        elif cx < width / 2 and cy >= height / 2:
            quadrants['bl'].append(item)
        else:
            quadrants['br'].append(item)

    selected = {}
    for key, values in quadrants.items():
        if not values:
            raise OMRScanError(
                'One or more corner markers are outside the photo. '
                'Retake the photo with all four markers visible.',
                code='REGISTRATION_MARKS_INCOMPLETE',
            )
        selected[key] = max(values, key=lambda item: item[0])

    return np.float32([
        [selected['tl'][1], selected['tl'][2]],
        [selected['tr'][1], selected['tr'][2]],
        [selected['br'][1], selected['br'][2]],
        [selected['bl'][1], selected['bl'][2]],
    ])


def _warp_to_canonical(image):
    source = _find_registration_centers(image)

    marker_half = REG_MARK_SIZE_PT / 2.0
    tl = _pt_to_px(
        REG_LEFT_X_PT + marker_half,
        REG_TOP_Y_PT + marker_half,
    )
    tr = _pt_to_px(
        REG_RIGHT_X_PT + marker_half,
        REG_TOP_Y_PT + marker_half,
    )
    br = _pt_to_px(
        REG_RIGHT_X_PT + marker_half,
        REG_BOTTOM_Y_PT + marker_half,
    )
    bl = _pt_to_px(
        REG_LEFT_X_PT + marker_half,
        REG_BOTTOM_Y_PT + marker_half,
    )

    destination = np.float32([tl, tr, br, bl])
    matrix = cv2.getPerspectiveTransform(source, destination)

    return cv2.warpPerspective(
        image,
        matrix,
        (OMR_CANONICAL_WIDTH, OMR_CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR,
        borderValue=(255, 255, 255),
    )


def _dark_ratio(gray, x_pt, y_pt, radius_pt, threshold=175):
    cx, cy = _pt_to_px(x_pt, y_pt)
    radius_px = max(
        2,
        int(round(
            (radius_pt / PAGE_WIDTH_PT)
            * OMR_CANONICAL_WIDTH
        )),
    )

    x1 = max(0, cx - radius_px)
    x2 = min(gray.shape[1], cx + radius_px + 1)
    y1 = max(0, cy - radius_px)
    y2 = min(gray.shape[0], cy + radius_px + 1)

    roi = gray[y1:y2, x1:x2]
    if roi.size == 0:
        return 0.0

    yy, xx = np.ogrid[:roi.shape[0], :roi.shape[1]]
    center_x = (roi.shape[1] - 1) / 2.0
    center_y = (roi.shape[0] - 1) / 2.0
    mask = (
        (xx - center_x) ** 2
        + (yy - center_y) ** 2
        <= (min(roi.shape) * 0.42) ** 2
    )

    pixels = roi[mask]
    if pixels.size == 0:
        return 0.0

    return float(np.mean(pixels < threshold))


def _square_dark_ratio(gray, x_pt, y_pt, size_pt, threshold=175):
    center_x_pt = x_pt + (size_pt / 2.0)
    center_y_pt = y_pt + (size_pt / 2.0)
    cx, cy = _pt_to_px(center_x_pt, center_y_pt)

    half_px = max(
        1,
        int(round(
            (size_pt * 0.28 / PAGE_WIDTH_PT)
            * OMR_CANONICAL_WIDTH
        )),
    )

    roi = gray[
        max(0, cy - half_px): min(gray.shape[0], cy + half_px + 1),
        max(0, cx - half_px): min(gray.shape[1], cx + half_px + 1),
    ]

    if roi.size == 0:
        return 0.0

    return float(np.mean(roi < threshold))


def _read_form_code(gray, total_pages):
    bits = []

    for index in range(FORM_CODE_BITS):
        x = FORM_CODE_START_X_PT + (index * FORM_CODE_SPACING_PT)
        ratio = _square_dark_ratio(
            gray,
            x,
            FORM_CODE_Y_PT,
            FORM_CODE_CELL_PT,
        )
        bits.append(1 if ratio >= 0.45 else 0)

    return _decode_form_bits(bits, total_pages)


def _read_applicant_id(gray):
    digits = []

    for column in range(OMR_APP_ID_DIGITS):
        x = APP_ID_START_X_PT + (column * APP_ID_COL_SPACING_PT)
        scores = []

        for digit in range(10):
            y = APP_ID_TOP_Y_PT - (digit * APP_ID_ROW_SPACING_PT)
            scores.append(
                _dark_ratio(
                    gray,
                    x,
                    y,
                    APP_ID_BUBBLE_RADIUS_PT,
                )
            )

        best_digit = int(np.argmax(scores))
        best_score = scores[best_digit]
        second_score = sorted(scores, reverse=True)[1]

        if best_score < 0.55 or (best_score - second_score) < 0.18:
            raise OMRScanError(
                'Applicant ID bubbles are unclear. '
                'Retake the photo with better lighting.',
                code='APPLICANT_ID_UNCLEAR',
            )

        digits.append(str(best_digit))

    return int(''.join(digits))


def _read_answer(gray, local_index, page_question_count):
    base_positions, rows_per_column, row_spacing = _answer_page_layout(
        page_question_count
    )
    if not base_positions or rows_per_column <= 0:
        raise OMRScanError(
            'The answer layout could not be determined.',
            code='ANSWER_LAYOUT_INVALID',
        )

    column = local_index // rows_per_column
    row = local_index % rows_per_column

    base_x = base_positions[column]
    y = ANSWER_START_Y_PT - (row * row_spacing)

    ratios = []
    for offset in ANSWER_BUBBLE_OFFSETS_PT:
        ratios.append(
            _dark_ratio(
                gray,
                base_x + offset,
                y,
                ANSWER_BUBBLE_RADIUS_PT,
            )
        )

    marked = [
        index
        for index, ratio in enumerate(ratios)
        if ratio >= 0.30
    ]

    if len(marked) == 1:
        selected_index = marked[0]
        sorted_ratios = sorted(ratios, reverse=True)
        confidence = max(
            0.0,
            min(
                1.0,
                0.55
                + (sorted_ratios[0] - sorted_ratios[1])
                + (sorted_ratios[0] * 0.25),
            ),
        )
        return {
            'selected_answer': ANSWER_LABELS[selected_index],
            'status': 'OK',
            'confidence': round(confidence, 3),
            'fill_ratios': {
                label: round(ratios[index], 3)
                for index, label in enumerate(ANSWER_LABELS)
            },
        }

    if len(marked) == 0:
        return {
            'selected_answer': None,
            'status': 'BLANK',
            'confidence': 0.0,
            'fill_ratios': {
                label: round(ratios[index], 3)
                for index, label in enumerate(ANSWER_LABELS)
            },
        }

    return {
        'selected_answer': None,
        'status': 'MULTIPLE',
        'confidence': 0.0,
        'fill_ratios': {
            label: round(ratios[index], 3)
            for index, label in enumerate(ANSWER_LABELS)
        },
    }


def scan_admission_omr_page(
    image_bytes,
    *,
    exam_id,
    schedule_id,
    questions,
):
    question_count = len(questions)
    total_pages = total_omr_pages(question_count)

    if total_pages == 0:
        raise OMRScanError(
            'The selected admission exam has no questions.',
            code='NO_QUESTIONS',
        )

    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)

    if image is None:
        raise OMRScanError(
            'The uploaded image could not be opened.',
            code='INVALID_IMAGE',
        )

    warped = _warp_to_canonical(image)
    gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
    gray = cv2.GaussianBlur(gray, (3, 3), 0)

    form = _read_form_code(gray, total_pages)

    if form['exam_id'] != int(exam_id):
        raise OMRScanError(
            'Wrong exam paper. This sheet belongs to a different admission exam.',
            code='WRONG_EXAM',
        )

    if form['schedule_id'] != int(schedule_id):
        raise OMRScanError(
            'Wrong batch paper. This sheet belongs to a different exam schedule.',
            code='WRONG_SCHEDULE',
        )

    page_number = form['page_number']
    if page_number < 1 or page_number > total_pages:
        raise OMRScanError(
            'The page number on this OMR sheet is invalid.',
            code='INVALID_PAGE',
        )

    applicant_id = _read_applicant_id(gray)

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[
        page_start: page_start + OMR_ITEMS_PER_PAGE
    ]

    answers = []
    issues = []

    for local_index, question in enumerate(page_questions):
        detected = _read_answer(
            gray,
            local_index,
            len(page_questions),
        )

        answer = {
            'question': question.id,
            'order': question.order,
            **detected,
        }
        answers.append(answer)

        if detected['status'] != 'OK':
            issues.append({
                'question': question.id,
                'order': question.order,
                'status': detected['status'],
            })

    return {
        'applicant_id': applicant_id,
        'exam_id': form['exam_id'],
        'schedule_id': form['schedule_id'],
        'page_number': page_number,
        'total_pages': total_pages,
        'question_count': question_count,
        'answers': answers,
        'issues': issues,
    }
