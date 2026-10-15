import math
from itertools import product
from io import BytesIO

import cv2
import numpy as np
import qrcode
from reportlab.lib.colors import HexColor, black
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader

from .omr import (
    OMR_ITEMS_PER_PAGE,
    OMR_CANONICAL_WIDTH,
    OMR_CANONICAL_HEIGHT,
    PAGE_WIDTH_PT,
    PAGE_HEIGHT_PT,
    REG_MARK_SIZE_PT,
    REG_LEFT_X_PT,
    REG_RIGHT_X_PT,
    REG_BOTTOM_Y_PT,
    REG_TOP_Y_PT,
    ANSWER_START_Y_PT,
    ANSWER_LABELS,
    ANSWER_BUBBLE_OFFSETS_PT,
    ANSWER_BUBBLE_RADIUS_PT,
    ANSWER_LAYOUT_LEFT_PT,
    ANSWER_LAYOUT_RIGHT_PT,
    _answer_page_layout,
    _answer_separator_positions,
    _draw_answer_block_headers,
    _pt_to_px,
    total_omr_pages,
)


ACADEMIC_QR_PREFIX = 'EVS-A'
ACADEMIC_QR_SIZE_PT = 78
ACADEMIC_QR_RIGHT_PT = 50
ACADEMIC_QR_TOP_PT = 54


class AcademicOMRScanError(Exception):
    def __init__(self, message, code='ACADEMIC_SCAN_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


# Academic sheets use empty A-D circles.  For phone-camera scanning we use
# the centre of each bubble (not the printed outline) and compare it with
# nearby paper brightness.  Classification is intentionally conservative:
# an uncertain mark is returned as UNCLEAR instead of being guessed.
ACADEMIC_MARK_THRESHOLD_MIN = 0.34
ACADEMIC_MARK_THRESHOLD_MAX = 0.50
ACADEMIC_UNCLEAR_THRESHOLD_MIN = 0.18
ACADEMIC_MIN_MARK_MARGIN = 0.12

# A true shaded answer should darken a meaningful portion of the bubble centre.
# These guards are what stop dust, shadows, printed outlines, or tiny specks
# from being interpreted as answers.
ACADEMIC_MIN_MEDIAN_DROP = 28.0
ACADEMIC_MIN_MEAN_DROP = 22.0
ACADEMIC_MIN_DARK_RATIO = 0.16

# Keep academic answer sheets on a stable grid instead of changing the bubble
# geometry aggressively when the number of questions changes. The previous
# 50-item sheet used 13 rows per column and was reliable in camera testing.
# Reusing that geometry for shorter academic exams means Q1-Q30 are printed
# and scanned at the same coordinates they would occupy on the proven
# 50-item layout. Regular exams and Board Exam Practice both use this helper.
ACADEMIC_STABLE_ROWS = 13
ACADEMIC_MAX_COLUMNS = 4
ACADEMIC_STABLE_ROW_SPACING_PT = 30.0


def _academic_answer_page_layout(page_question_count):
    """Return stable academic-only OMR geometry.

    Up to 52 items use the same 13-row grid as the known-good 50-item paper:
      1-13  -> first column
      14-26 -> second column
      27-39 -> third column
      40-52 -> fourth column

    Longer pages keep four fixed columns and reduce vertical row spacing only
    when necessary. This helper is intentionally separate from admission OMR
    so OSAS paper geometry is not changed.
    """
    count = max(0, min(int(page_question_count or 0), OMR_ITEMS_PER_PAGE))
    if count == 0:
        return [], 0, ACADEMIC_STABLE_ROW_SPACING_PT

    max_offset = max(ANSWER_BUBBLE_OFFSETS_PT)
    min_base = ANSWER_LAYOUT_LEFT_PT
    max_base = PAGE_WIDTH_PT - ANSWER_LAYOUT_RIGHT_PT - max_offset
    full_spacing = (max_base - min_base) / (ACADEMIC_MAX_COLUMNS - 1)
    full_positions = [
        min_base + (index * full_spacing)
        for index in range(ACADEMIC_MAX_COLUMNS)
    ]

    if count <= ACADEMIC_STABLE_ROWS * ACADEMIC_MAX_COLUMNS:
        rows_per_column = ACADEMIC_STABLE_ROWS
        active_columns = max(1, math.ceil(count / rows_per_column))
        row_spacing = ACADEMIC_STABLE_ROW_SPACING_PT
    else:
        active_columns = ACADEMIC_MAX_COLUMNS
        rows_per_column = math.ceil(count / active_columns)
        usable_height = 388.0
        row_spacing = min(
            ACADEMIC_STABLE_ROW_SPACING_PT,
            usable_height / max(1, rows_per_column - 1),
        )

    return full_positions[:active_columns], rows_per_column, row_spacing


def _draw_academic_question_answer_row(
    pdf,
    question,
    local_index,
    page_question_count,
):
    base_positions, rows_per_column, row_spacing = (
        _academic_answer_page_layout(page_question_count)
    )
    if not base_positions or rows_per_column <= 0:
        return

    column = local_index // rows_per_column
    row = local_index % rows_per_column
    if column >= len(base_positions):
        return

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


def _academic_bubble_metrics(gray, x_pt, y_pt, radius_pt):
    """Measure one bubble while ignoring the printed circle outline."""
    cx, cy = _pt_to_px(x_pt, y_pt)
    radius_px = max(
        5,
        int(round((radius_pt / PAGE_WIDTH_PT) * OMR_CANONICAL_WIDTH)),
    )

    # Read nearby paper from an annulus around the bubble.  A high percentile
    # estimates the local white-paper level while ignoring nearby print.
    bg_radius = max(radius_px + 7, int(round(radius_px * 2.35)))
    bx1 = max(0, cx - bg_radius)
    bx2 = min(gray.shape[1], cx + bg_radius + 1)
    by1 = max(0, cy - bg_radius)
    by2 = min(gray.shape[0], cy + bg_radius + 1)
    bg_roi = gray[by1:by2, bx1:bx2]

    if bg_roi.size == 0:
        return {
            'score': 0.0,
            'median_drop': 0.0,
            'mean_drop': 0.0,
            'dark_ratio': 0.0,
        }

    yy_bg, xx_bg = np.ogrid[:bg_roi.shape[0], :bg_roi.shape[1]]
    bg_cx = (bg_roi.shape[1] - 1) / 2.0
    bg_cy = (bg_roi.shape[0] - 1) / 2.0
    distance_sq = (xx_bg - bg_cx) ** 2 + (yy_bg - bg_cy) ** 2
    inner_bg = (radius_px * 1.25) ** 2
    outer_bg = (bg_radius * 0.95) ** 2
    annulus = bg_roi[(distance_sq >= inner_bg) & (distance_sq <= outer_bg)]

    if annulus.size < 20:
        annulus = bg_roi.reshape(-1)

    local_background = float(np.percentile(annulus, 88))

    # Only the inner centre is used.  The printed outline sits near radius_px,
    # so this avoids treating the empty circle itself as a filled answer.
    x1 = max(0, cx - radius_px)
    x2 = min(gray.shape[1], cx + radius_px + 1)
    y1 = max(0, cy - radius_px)
    y2 = min(gray.shape[0], cy + radius_px + 1)
    roi = gray[y1:y2, x1:x2]

    if roi.size == 0:
        return {
            'score': 0.0,
            'median_drop': 0.0,
            'mean_drop': 0.0,
            'dark_ratio': 0.0,
        }

    yy, xx = np.ogrid[:roi.shape[0], :roi.shape[1]]
    center_x = (roi.shape[1] - 1) / 2.0
    center_y = (roi.shape[0] - 1) / 2.0
    core_radius = max(2.0, radius_px * 0.52)
    core_mask = (
        (xx - center_x) ** 2 + (yy - center_y) ** 2
        <= core_radius ** 2
    )
    pixels = roi[core_mask].astype(np.float32)

    if pixels.size == 0:
        return {
            'score': 0.0,
            'median_drop': 0.0,
            'mean_drop': 0.0,
            'dark_ratio': 0.0,
        }

    median_value = float(np.median(pixels))
    mean_value = float(np.mean(pixels))
    median_drop = max(0.0, local_background - median_value)
    mean_drop = max(0.0, local_background - mean_value)

    dark_cutoff = max(55.0, min(205.0, local_background - 48.0))
    dark_ratio = float(np.mean(pixels < dark_cutoff))

    # Median contrast is resistant to isolated dark specks.  Mean contrast and
    # coverage help retain properly filled pencil marks.
    median_score = min(1.0, median_drop / 92.0)
    mean_score = min(1.0, mean_drop / 86.0)
    score = (
        (median_score * 0.52)
        + (mean_score * 0.28)
        + (dark_ratio * 0.20)
    )

    return {
        'score': float(min(1.0, max(0.0, score))),
        'median_drop': median_drop,
        'mean_drop': mean_drop,
        'dark_ratio': dark_ratio,
    }


def _academic_circle_centers(gray):
    """Locate printed bubbles independently of how many answers are shaded."""
    radius_px = ANSWER_BUBBLE_RADIUS_PT * OMR_CANONICAL_WIDTH / PAGE_WIDTH_PT
    _, top = _pt_to_px(0, ANSWER_START_Y_PT + ANSWER_BUBBLE_RADIUS_PT * 2)
    _, bottom = _pt_to_px(0, ANSWER_START_Y_PT - 388.0 - ANSWER_BUBBLE_RADIUS_PT * 2)
    top = max(0, top)
    bottom = min(gray.shape[0], bottom)
    binary = cv2.adaptiveThreshold(
        gray[top:bottom], 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY_INV, 41, 10,
    )
    contours, _ = cv2.findContours(binary, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE)
    candidates = []
    for contour in contours:
        area = cv2.contourArea(contour)
        perimeter = cv2.arcLength(contour, True)
        if area < math.pi * (radius_px * 0.62) ** 2 or perimeter <= 0:
            continue
        _, _, width, height = cv2.boundingRect(contour)
        if not 0.72 <= width / float(height) <= 1.38:
            continue
        if 4 * math.pi * area / (perimeter * perimeter) < 0.65:
            continue
        (cx, cy), radius = cv2.minEnclosingCircle(contour)
        if radius_px * 0.65 <= radius <= radius_px * 1.45:
            candidates.append((area, cx, cy + top))

    # Inner and outer contours of an empty circle describe the same bubble.
    centers = []
    for _, cx, cy in sorted(candidates, reverse=True):
        if all(math.hypot(cx - x, cy - y) > radius_px * 0.8 for x, y in centers):
            centers.append((cx, cy))
    return np.asarray(centers, dtype=np.float32).reshape(-1, 2)


def _academic_aligned_center(bubble_centers, x_pt, y_pt):
    if bubble_centers is None or len(bubble_centers) == 0:
        return None
    expected = np.asarray(_pt_to_px(x_pt, y_pt), dtype=np.float32)
    distances = np.sum((bubble_centers - expected) ** 2, axis=1)
    index = int(np.argmin(distances))
    search_radius = (
        ANSWER_BUBBLE_RADIUS_PT * OMR_CANONICAL_WIDTH / PAGE_WIDTH_PT * 1.35
    )
    if distances[index] > search_radius ** 2:
        return None
    return bubble_centers[index]


def _academic_layout_support(bubble_centers, page_question_count, layout_fn):
    bases, rows, spacing = layout_fn(page_question_count)
    matched = 0
    for index in range(page_question_count):
        base_x = bases[index // rows]
        y = ANSWER_START_Y_PT - (index % rows) * spacing
        for offset in ANSWER_BUBBLE_OFFSETS_PT:
            if _academic_aligned_center(bubble_centers, base_x + offset, y) is not None:
                matched += 1
    total = page_question_count * len(ANSWER_LABELS)
    return matched, matched / max(1, total)


def _academic_answer_metrics(
    gray,
    local_index,
    page_question_count,
    *,
    layout_fn=_academic_answer_page_layout,
    bubble_centers=None,
):
    base_positions, rows_per_column, row_spacing = layout_fn(
        page_question_count
    )
    if not base_positions or rows_per_column <= 0:
        raise AcademicOMRScanError(
            'The answer layout could not be determined.',
            code='ANSWER_LAYOUT_INVALID',
        )

    column = local_index // rows_per_column
    row = local_index % rows_per_column
    base_x = base_positions[column]
    y = ANSWER_START_Y_PT - (row * row_spacing)

    metrics = []
    for offset in ANSWER_BUBBLE_OFFSETS_PT:
        x_pt, y_pt = base_x + offset, y
        center = _academic_aligned_center(bubble_centers, x_pt, y_pt)
        if center is not None:
            # Use the circle's actual centre after page registration. A small
            # local paper bend must not move our sampling onto its dark outline.
            x_pt = float(center[0]) * PAGE_WIDTH_PT / OMR_CANONICAL_WIDTH
            y_pt = PAGE_HEIGHT_PT - float(center[1]) * PAGE_HEIGHT_PT / OMR_CANONICAL_HEIGHT
        candidates = []
        for dx_pt, dy_pt in (
            (0, 0),
            (-0.8, 0),
            (0.8, 0),
            (0, -0.8),
            (0, 0.8),
        ):
            candidates.append(
                _academic_bubble_metrics(
                    gray,
                    x_pt + dx_pt,
                    y_pt + dy_pt,
                    ANSWER_BUBBLE_RADIUS_PT,
                )
            )

        best_metric = max(
            candidates,
            key=lambda item: (
                item['score'],
                item['median_drop'],
                item['mean_drop'],
            ),
        )
        metrics.append(best_metric)

    return metrics


def _academic_page_thresholds(
    gray,
    page_question_count,
    *,
    layout_fn=_academic_answer_page_layout,
    bubble_centers=None,
):
    """Estimate a blank/noise ceiling from this exact camera image."""
    all_scores = []

    for local_index in range(page_question_count):
        metrics = _academic_answer_metrics(
            gray,
            local_index,
            page_question_count,
            layout_fn=layout_fn,
            bubble_centers=bubble_centers,
        )
        all_scores.extend(item['score'] for item in metrics)

    if not all_scores:
        return {
            'mark_threshold': ACADEMIC_MARK_THRESHOLD_MIN,
            'unclear_threshold': ACADEMIC_UNCLEAR_THRESHOLD_MIN,
            'margin': ACADEMIC_MIN_MARK_MARGIN,
        }

    # With one answer per item, at least ~75% of all A-D circles are blank.
    # The 70th percentile therefore tracks photo noise without learning from
    # the real shaded answers.
    blank_ceiling = float(np.percentile(all_scores, 70))
    mark_threshold = max(
        ACADEMIC_MARK_THRESHOLD_MIN,
        min(ACADEMIC_MARK_THRESHOLD_MAX, blank_ceiling + 0.14),
    )
    unclear_threshold = max(
        ACADEMIC_UNCLEAR_THRESHOLD_MIN,
        min(mark_threshold - 0.07, blank_ceiling + 0.06),
    )

    return {
        'mark_threshold': mark_threshold,
        'unclear_threshold': unclear_threshold,
        'margin': ACADEMIC_MIN_MARK_MARGIN,
    }


def _metric_is_real_mark(metric, mark_threshold):
    return (
        metric['score'] >= mark_threshold
        and metric['median_drop'] >= ACADEMIC_MIN_MEDIAN_DROP
        and metric['mean_drop'] >= ACADEMIC_MIN_MEAN_DROP
        and (
            metric['dark_ratio'] >= ACADEMIC_MIN_DARK_RATIO
            or metric['median_drop'] >= 42.0
        )
    )


def _read_academic_answer(
    gray,
    local_index,
    page_question_count,
    *,
    thresholds=None,
    layout_fn=_academic_answer_page_layout,
    bubble_centers=None,
):
    metrics = _academic_answer_metrics(
        gray,
        local_index,
        page_question_count,
        layout_fn=layout_fn,
        bubble_centers=bubble_centers,
    )
    scores = [item['score'] for item in metrics]

    thresholds = thresholds or {
        'mark_threshold': ACADEMIC_MARK_THRESHOLD_MIN,
        'unclear_threshold': ACADEMIC_UNCLEAR_THRESHOLD_MIN,
        'margin': ACADEMIC_MIN_MARK_MARGIN,
    }
    mark_threshold = float(thresholds['mark_threshold'])
    unclear_threshold = float(thresholds['unclear_threshold'])
    min_margin = float(thresholds['margin'])

    order = sorted(
        range(len(scores)),
        key=lambda index: scores[index],
        reverse=True,
    )
    best_index = order[0]
    best = scores[best_index]
    second = scores[order[1]] if len(order) > 1 else 0.0

    marked = [
        index
        for index, metric in enumerate(metrics)
        if _metric_is_real_mark(metric, mark_threshold)
    ]

    if len(marked) == 1:
        selected_index = marked[0]
        selected_score = scores[selected_index]
        competing = max(
            (
                score
                for index, score in enumerate(scores)
                if index != selected_index
            ),
            default=0.0,
        )

        if (selected_score - competing) >= min_margin:
            selected = ANSWER_LABELS[selected_index]
            status = 'OK'
            confidence = min(
                1.0,
                max(
                    0.0,
                    0.45
                    + (selected_score - competing)
                    + (selected_score * 0.30),
                ),
            )
        else:
            selected = None
            status = 'UNCLEAR'
            confidence = max(
                0.0,
                min(0.49, selected_score - competing),
            )
    elif len(marked) > 1:
        selected = None
        status = 'MULTIPLE'
        confidence = 0.0
    else:
        best_metric = metrics[best_index]
        has_weak_mark_evidence = (
            best >= unclear_threshold
            and (
                best_metric['median_drop'] >= 18.0
                or best_metric['mean_drop'] >= 16.0
                or best_metric['dark_ratio'] >= 0.10
            )
        )

        if has_weak_mark_evidence:
            selected = None
            status = 'UNCLEAR'
            confidence = max(0.0, min(0.49, best - second))
        else:
            selected = None
            status = 'BLANK'
            confidence = min(1.0, max(0.0, 1.0 - best))

    return {
        'selected_answer': selected,
        'status': status,
        'confidence': round(confidence, 3),
        'fill_ratios': {
            label: round(scores[index], 3)
            for index, label in enumerate(ANSWER_LABELS)
        },
        'mark_threshold': round(mark_threshold, 3),
    }

def _scan_academic_layout_candidate(
    gray,
    page_questions,
    *,
    layout_name,
    layout_fn,
    bubble_centers=None,
):
    """Classify answers after the printed circles have identified the grid."""
    page_question_count = len(page_questions)
    thresholds = _academic_page_thresholds(
        gray,
        page_question_count,
        layout_fn=layout_fn,
        bubble_centers=bubble_centers,
    )

    detected_rows = []
    ok_count = 0
    unclear_count = 0
    multiple_count = 0

    for local_index, question in enumerate(page_questions):
        detected = _read_academic_answer(
            gray,
            local_index,
            page_question_count,
            thresholds=thresholds,
            layout_fn=layout_fn,
            bubble_centers=bubble_centers,
        )
        detected_rows.append(detected)

        status = detected['status']
        if status == 'OK':
            ok_count += 1
        elif status == 'MULTIPLE':
            multiple_count += 1
        elif status == 'UNCLEAR':
            unclear_count += 1

    return {
        'layout_name': layout_name,
        'layout_fn': layout_fn,
        'thresholds': thresholds,
        'rows': detected_rows,
        'ok_count': ok_count,
        'unclear_count': unclear_count,
        'multiple_count': multiple_count,
    }


def _choose_academic_layout(gray, page_questions):
    """Choose and align the grid using printed circles, independent of answers."""
    page_question_count = len(page_questions)

    stable_geometry = _academic_answer_page_layout(page_question_count)
    legacy_geometry = _answer_page_layout(page_question_count)

    bubble_centers = _academic_circle_centers(gray)
    stable_matches, stable_support = _academic_layout_support(
        bubble_centers, page_question_count, _academic_answer_page_layout,
    )
    layout_name = 'STABLE_50_GRID'
    layout_fn = _academic_answer_page_layout
    matches, support = stable_matches, stable_support

    if stable_geometry != legacy_geometry:
        legacy_matches, legacy_support = _academic_layout_support(
            bubble_centers, page_question_count, _answer_page_layout,
        )
        if legacy_support > stable_support:
            layout_name, layout_fn = 'LEGACY_RESPONSIVE', _answer_page_layout
            matches, support = legacy_matches, legacy_support
        if support >= 0.60 and abs(legacy_support - stable_support) < 0.02:
            raise AcademicOMRScanError(
                'The printed answer layout is unclear. Flatten the paper and retake the photo in focus.',
                code='ANSWER_LAYOUT_UNCLEAR',
            )

    if support < 0.60:
        raise AcademicOMRScanError(
            'The answer circles are not aligned clearly enough. Flatten the paper and keep all four corner marks visible.',
            code='ANSWER_GRID_NOT_ALIGNED',
        )

    candidate = _scan_academic_layout_candidate(
        gray, page_questions, layout_name=layout_name, layout_fn=layout_fn,
        bubble_centers=bubble_centers,
    )
    candidate['matched_bubbles'] = matches
    candidate['grid_support'] = support
    return candidate


def _student_name(student):
    full_name = (
        f'{(student.first_name or "").strip()} '
        f'{(student.last_name or "").strip()}'
    ).strip()
    return full_name or student.username




def _short_text(value, limit):
    text = ' '.join(str(value or '').split())
    if len(text) <= limit:
        return text
    return text[: max(0, limit - 3)].rstrip() + '...'


def _section_summaries(questions):
    """Return scanner-safe display metadata for the exam sections.

    Section labels are drawn only in the header area. The answer bubble geometry
    is never moved, so printing section information cannot break OMR scanning.
    """
    grouped = {}
    unassigned = []

    for question in questions:
        section = getattr(question, 'section', None)
        if section is None:
            unassigned.append(question)
            continue

        key = getattr(section, 'id', None) or id(section)
        row = grouped.setdefault(
            key,
            {
                'id': getattr(section, 'id', None),
                'title': (getattr(section, 'title', '') or 'Untitled Section').strip(),
                'instructions': (getattr(section, 'instructions', '') or '').strip(),
                'order': int(getattr(section, 'order', 0) or 0),
                'question_orders': [],
            },
        )
        row['question_orders'].append(int(getattr(question, 'order', 0) or 0))

    summaries = []
    for row in grouped.values():
        orders = sorted(value for value in row['question_orders'] if value > 0)
        if not orders:
            continue
        summaries.append({
            **row,
            'start_item': orders[0],
            'end_item': orders[-1],
            'question_count': len(orders),
        })

    summaries.sort(key=lambda row: (row['order'], row['start_item'], row['title'].lower()))

    if unassigned:
        orders = sorted(
            int(getattr(question, 'order', 0) or 0)
            for question in unassigned
            if int(getattr(question, 'order', 0) or 0) > 0
        )
        if orders:
            summaries.append({
                'id': None,
                'title': 'Unassigned',
                'instructions': '',
                'order': 999999,
                'question_orders': orders,
                'start_item': orders[0],
                'end_item': orders[-1],
                'question_count': len(orders),
            })

    return summaries


def _section_identity(question):
    section = getattr(question, 'section', None)
    if section is None:
        return None
    return getattr(section, 'id', None) or id(section)


def _section_title(question):
    section = getattr(question, 'section', None)
    if section is None:
        return 'Unassigned'
    return (getattr(section, 'title', '') or 'Untitled Section').strip()


def _draw_inline_section_breaks(
    pdf,
    *,
    all_questions,
    page_questions,
    page_start,
    accent,
):
    """Draw each section name exactly where that section begins.

    The OMR bubbles are NOT moved.  A small section label is placed in the
    whitespace immediately above the first question of a section, matching
    the old OSAS-style visual break while preserving scanner coordinates.
    """
    base_positions, rows_per_column, row_spacing = _academic_answer_page_layout(
        len(page_questions)
    )
    if not base_positions or rows_per_column <= 0:
        return

    for local_index, question in enumerate(page_questions):
        global_index = page_start + local_index
        current_key = _section_identity(question)

        # A label is printed only when this question is the actual first item
        # of a section in the complete exam, not merely the first row of a
        # new physical answer column/page.
        previous_key = None
        if global_index > 0:
            previous_key = _section_identity(all_questions[global_index - 1])

        if global_index > 0 and current_key == previous_key:
            continue

        column = local_index // rows_per_column
        row = local_index % rows_per_column
        if column >= len(base_positions):
            continue

        base_x = base_positions[column]
        question_y = ANSWER_START_Y_PT - (row * row_spacing)

        # Keep the first-row label above the A/B/C/D header. For all other
        # rows, put it in the gap directly above the question where the
        # section starts. This is display-only; scanner geometry is unchanged.
        if row == 0:
            label_y = ANSWER_START_Y_PT + 25.0
        else:
            label_y = question_y + min(13.0, max(10.5, row_spacing * 0.43))
            # Dense pages need a lower baseline to keep the title clear of
            # the previous row's bubble centres and printed outlines.
            label_y = min(
                label_y,
                question_y + row_spacing - ANSWER_BUBBLE_RADIUS_PT - 5.8 - 2.0,
            )

        title = _short_text(_section_title(question).upper(), 22)

        # Section title only: black text, no divider line.
        pdf.setFillColor(black)
        left_x = base_x + 23
        pdf.setFont('Helvetica-Bold', 5.8)
        pdf.drawString(left_x, label_y + 1.0, title)

    pdf.setFillColor(black)
    pdf.setStrokeColor(black)


def _draw_registration_marks(pdf):
    pdf.setFillColor(black)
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


def _qr_payload(paper_token, page_number, total_pages):
    return (
        f'{ACADEMIC_QR_PREFIX}|'
        f'{paper_token}|'
        f'{int(page_number)}|'
        f'{int(total_pages)}'
    )


def _draw_qr(pdf, payload, width, height):
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=8,
        border=2,
    )
    qr.add_data(payload)
    qr.make(fit=True)
    image = qr.make_image(fill_color='black', back_color='white')

    buffer = BytesIO()
    image.save(buffer, format='PNG')
    buffer.seek(0)

    x = width - ACADEMIC_QR_RIGHT_PT - ACADEMIC_QR_SIZE_PT
    y = height - ACADEMIC_QR_TOP_PT - ACADEMIC_QR_SIZE_PT

    pdf.drawImage(
        ImageReader(buffer),
        x,
        y,
        width=ACADEMIC_QR_SIZE_PT,
        height=ACADEMIC_QR_SIZE_PT,
        preserveAspectRatio=True,
        mask='auto',
    )

    pdf.setFont('Helvetica-Bold', 5.6)
    pdf.drawCentredString(
        x + (ACADEMIC_QR_SIZE_PT / 2),
        y - 8,
        'EVALSMART OMR',
    )


def _draw_academic_page(
    pdf,
    *,
    paper,
    questions,
    page_number,
    total_pages,
    school_name='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    campus_name='Lucena City',
    accent_hex='#7A0019',
):
    width, height = A4
    test = paper.test
    subject = test.subject
    student = paper.student

    _draw_registration_marks(pdf)

    accent = HexColor(accent_hex or '#7A0019')

    # Header intentionally leaves the upper-right corner clear for the QR.
    pdf.setFillColor(accent)
    pdf.setFont('Helvetica-Bold', 13)
    pdf.drawString(50, height - 48, str(school_name))

    pdf.setFillColor(black)
    pdf.setFont('Helvetica', 8)
    if campus_name:
        pdf.drawString(50, height - 62, str(campus_name))

    exam_heading = (
        'BOARD EXAM PRACTICE ANSWER SHEET'
        if test.exam_mode == test.ExamMode.BOARD_PRACTICE
        else 'ACADEMIC EXAMINATION ANSWER SHEET'
    )

    pdf.setFont('Helvetica-Bold', 10.5)
    pdf.drawString(50, height - 83, exam_heading)

    pdf.setFont('Helvetica', 8.5)
    pdf.drawString(
        50,
        height - 101,
        f'Subject: {subject.code} - {subject.name}',
    )
    pdf.drawString(
        50,
        height - 116,
        f'Exam: {test.title}',
    )

    # Personalized student details. Username is currently the system's
    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(50, height - 143, 'Name:')
    pdf.setFont('Helvetica', 8.5)
    pdf.drawString(87, height - 143, _student_name(student))

    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(50, height - 160, 'Student No.:')
    pdf.setFont('Helvetica', 8.5)
    student_number = (student.student_number or student.username).strip()
    pdf.drawString(108, height - 160, student_number)

    # Section names are printed inline at the exact question where each
    # section begins, so there is no separate section summary in the header.
    pdf.setFont('Helvetica-Bold', 8.5)
    pdf.drawString(50, height - 177, 'Date:')
    pdf.line(78, height - 179, 205, height - 179)

    _draw_qr(
        pdf,
        _qr_payload(paper.paper_token, page_number, total_pages),
        width,
        height,
    )

    pdf.setFillColor(accent)
    pdf.setLineWidth(1.0)
    pdf.line(50, height - 196, width - 50, height - 196)

    pdf.setFillColor(black)
    pdf.setFont('Helvetica-Bold', 7.2)
    pdf.drawString(50, height - 211, 'Instructions:')
    pdf.setFont('Helvetica', 6.8)
    pdf.drawString(
        104,
        height - 211,
        'Shade one answer completely. Keep the QR and all four corner marks clean and visible.',
    )

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[page_start: page_start + OMR_ITEMS_PER_PAGE]

    # Print each section title at the exact item where that section starts.
    # The answer bubbles remain at their original scanner-safe coordinates.
    _draw_inline_section_breaks(
        pdf,
        all_questions=questions,
        page_questions=page_questions,
        page_start=page_start,
        accent=accent,
    )

    base_positions, _, _ = _academic_answer_page_layout(len(page_questions))
    for base_x in base_positions:
        _draw_answer_block_headers(pdf, base_x)

    for local_index, question in enumerate(page_questions):
        _draw_academic_question_answer_row(
            pdf,
            question,
            local_index,
            len(page_questions),
        )

    pdf.setFillColor(black)
    pdf.setFont('Helvetica', 6)
    pdf.drawString(50, 48, 'EvalSmart Academic OMR')
    pdf.drawRightString(
        width - 50,
        48,
        f'Page {page_number} of {total_pages}',
    )


def draw_academic_omr_pages(
    pdf,
    *,
    paper,
    questions,
    school_name='MANUEL S. ENVERGA UNIVERSITY FOUNDATION',
    campus_name='Lucena City',
    accent_hex='#7A0019',
):
    questions = list(questions)
    total_pages = total_omr_pages(len(questions))
    if total_pages <= 0:
        return 0

    for page_number in range(1, total_pages + 1):
        if page_number > 1:
            pdf.showPage()
        _draw_academic_page(
            pdf,
            paper=paper,
            questions=questions,
            page_number=page_number,
            total_pages=total_pages,
            school_name=school_name,
            campus_name=campus_name,
            accent_hex=accent_hex,
        )

    return total_pages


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
        # A dark desk can form an outer contour around the entire white page.
        # Keep its nested marker contours, then apply the same strict four-mark
        # shape/size/geometry checks below; the enclosing desk is not a marker.
        cv2.RETR_LIST,
        cv2.CHAIN_APPROX_SIMPLE,
    )

    height, width = gray.shape[:2]
    min_side = min(width, height)

    # A marker must be a solid quadrilateral, and the four selected squares
    # must have the sizes predicted by their shared page geometry. Selecting
    # each corner independently can accidentally pick a square on the desk.
    expected = {
        'tl': (0.0, 0.0),
        'tr': (1.0, 0.0),
        'bl': (0.0, 1.0),
        'br': (1.0, 1.0),
    }
    candidates = []

    for contour in contours:
        area = cv2.contourArea(contour)
        if area < 30:
            continue

        x, y, w, h = cv2.boundingRect(contour)
        if w <= 0 or h <= 0:
            continue

        ratio = w / float(h)
        if ratio < 0.65 or ratio > 1.45:
            continue

        size_ratio = max(w, h) / float(min_side)
        # Registration marks are small. This excludes the QR itself while
        # preserving the four printed corner squares across camera resolutions.
        if size_ratio < 0.006 or size_ratio > 0.055:
            continue

        polygon = cv2.approxPolyDP(
            contour, 0.035 * cv2.arcLength(contour, True), True,
        )
        if len(polygon) != 4 or not cv2.isContourConvex(polygon):
            continue
        if area / float(w * h) < 0.55:
            continue

        cx = x + (w / 2.0)
        cy = y + (h / 2.0)
        nx = cx / width
        ny = cy / height

        near_corner = (nx < 0.35 or nx > 0.65) and (ny < 0.35 or ny > 0.65)
        if not near_corner:
            continue

        candidates.append((cx, cy, nx, ny, area))

    if len(candidates) < 4:
        raise AcademicOMRScanError(
            'Could not detect all four corner markers. Keep the whole paper visible and retake the scan.',
            code='REGISTRATION_MARKS_NOT_FOUND',
        )

    groups = {}
    for key in ('tl', 'tr', 'br', 'bl'):
        tx, ty = expected[key]
        groups[key] = sorted(
            (candidate for candidate in candidates
             if (candidate[2] >= 0.5) == bool(tx)
             and (candidate[3] >= 0.5) == bool(ty)),
            key=lambda candidate: math.hypot(candidate[2] - tx, candidate[3] - ty),
        )[:6]
        if not groups[key]:
            raise AcademicOMRScanError(
                'One or more corner markers are outside the camera frame.',
                code='REGISTRATION_MARKS_INCOMPLETE',
            )

    marker_area_ratio = REG_MARK_SIZE_PT ** 2 / (
        (REG_RIGHT_X_PT - REG_LEFT_X_PT) * (REG_TOP_Y_PT - REG_BOTTOM_Y_PT)
    )
    best_points = None
    best_cost = float('inf')
    for group in product(*(groups[key] for key in ('tl', 'tr', 'br', 'bl'))):
        points = np.float32([[candidate[0], candidate[1]] for candidate in group])
        if not cv2.isContourConvex(points.reshape(-1, 1, 2)):
            continue
        if cv2.contourArea(points) < width * height * 0.15:
            continue

        ratios = []
        for index, candidate in enumerate(group):
            side_a = points[(index + 1) % 4] - points[index]
            side_b = points[(index - 1) % 4] - points[index]
            expected_area = abs(float(side_a[0] * side_b[1] - side_a[1] * side_b[0])) * marker_area_ratio
            ratios.append(candidate[4] / max(1.0, expected_area))
        if min(ratios) < 0.45 or max(ratios) > 2.2:
            continue

        size_cost = sum(abs(math.log(ratio)) for ratio in ratios) / 4
        top_edge = float(np.linalg.norm(points[1] - points[0]))
        bottom_edge = float(np.linalg.norm(points[2] - points[3]))
        left_edge = float(np.linalg.norm(points[3] - points[0]))
        right_edge = float(np.linalg.norm(points[2] - points[1]))
        shape_cost = abs(math.log(top_edge / bottom_edge)) + abs(math.log(left_edge / right_edge))
        cost = size_cost + shape_cost * 0.25
        if cost < best_cost:
            best_points, best_cost = points, cost

    if best_points is None:
        raise AcademicOMRScanError(
            'The four corner markers do not form a clear answer sheet. Keep the full paper visible and retake the scan.',
            code='REGISTRATION_MARKS_INCOMPLETE',
        )
    return best_points


def _warp_to_canonical(image, source=None):
    if source is None:
        source = _find_registration_centers(image)

    marker_half = REG_MARK_SIZE_PT / 2.0
    tl = _pt_to_px(REG_LEFT_X_PT + marker_half, REG_TOP_Y_PT + marker_half)
    tr = _pt_to_px(REG_RIGHT_X_PT + marker_half, REG_TOP_Y_PT + marker_half)
    br = _pt_to_px(REG_RIGHT_X_PT + marker_half, REG_BOTTOM_Y_PT + marker_half)
    bl = _pt_to_px(REG_LEFT_X_PT + marker_half, REG_BOTTOM_Y_PT + marker_half)

    destination = np.float32([tl, tr, br, bl])
    matrix = cv2.getPerspectiveTransform(source, destination)

    return cv2.warpPerspective(
        image,
        matrix,
        (OMR_CANONICAL_WIDTH, OMR_CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR,
        borderValue=(255, 255, 255),
    )


def _decode_qr(image):
    detector = cv2.QRCodeDetector()
    # A QR in the opposite corner means the page is upside down. Do not use
    # that alignment for answers even when the QR itself remains readable.
    height, width = image.shape[:2]
    roi = image[:int(height * 0.28), int(width * 0.60):]
    gray = cv2.cvtColor(roi, cv2.COLOR_BGR2GRAY)
    variants = [
        roi, gray,
        cv2.resize(gray, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC),
        cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8)).apply(gray),
    ]
    data = ''
    for variant in variants:
        padded = cv2.copyMakeBorder(
            variant, 32, 32, 32, 32, cv2.BORDER_CONSTANT,
            value=(255, 255, 255) if variant.ndim == 3 else 255,
        )
        data, _, _ = detector.detectAndDecode(padded)
        if data:
            break

    if not data:
        raise AcademicOMRScanError(
            'The QR code could not be read. Make sure the upper-right QR is fully visible and in focus.',
            code='QR_NOT_FOUND',
        )

    parts = data.strip().split('|')
    if len(parts) != 4 or parts[0] != ACADEMIC_QR_PREFIX:
        raise AcademicOMRScanError(
            'This is not a valid EvalSmart academic answer sheet.',
            code='QR_INVALID',
        )

    token = parts[1].strip()
    try:
        page_number = int(parts[2])
        total_pages = int(parts[3])
    except (TypeError, ValueError):
        raise AcademicOMRScanError(
            'The QR page information is invalid.',
            code='QR_INVALID',
        )

    return {
        'paper_token': token,
        'page_number': page_number,
        'total_pages': total_pages,
    }


def _registered_academic_image(image):
    """Find all four real markers and an upright QR, never guess alignment."""
    marker_error = None
    qr_error = None
    for turns in range(4):
        rotated = np.ascontiguousarray(np.rot90(image, turns))
        views = [(rotated, 0, 0)]
        try:
            _find_registration_centers(rotated)
        except AcademicOMRScanError as exc:
            marker_error = marker_error or exc
            # Search relative to an off-centre paper boundary. The four-square
            # shape, size and shared geometry requirements remain unchanged.
            try:
                from .standardized_omr import _paper_mask
                mask = _paper_mask(rotated)
                # Marker geometry, not proximity to the camera's edges, is
                # authoritative for academic sheets. A wider webcam frame
                # can place a perfectly complete paper far from its centre.
                x, y, w, h = cv2.boundingRect(cv2.findNonZero(mask))
                margin = max(12, int(min(w, h) * 0.025))
                right = min(rotated.shape[1], x + w + margin)
                bottom = min(rotated.shape[0], y + h + margin)
                x, y = max(0, x - margin), max(0, y - margin)
                views = [(rotated[y:bottom, x:right], x, y)]
            except Exception:
                continue
        for view, offset_x, offset_y in views:
            try:
                source = _find_registration_centers(view)
                warped = _warp_to_canonical(view, source)
                qr = _decode_qr(warped)
                full_source = source + np.float32([offset_x, offset_y])
                normalized = full_source / np.float32([
                    rotated.shape[1], rotated.shape[0],
                ])
                return warped, qr, normalized
            except AcademicOMRScanError as exc:
                if exc.code.startswith('QR'):
                    qr_error = exc
                else:
                    marker_error = marker_error or exc
    raise qr_error or marker_error or AcademicOMRScanError(
        'Keep the QR and all four corner marks visible.',
        code='REGISTRATION_MARKS_NOT_FOUND',
    )


def _academic_focus_score(warped):
    gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
    roi = gray[int(gray.shape[0] * 0.26):int(gray.shape[0] * 0.91)]
    roi = cv2.resize(roi, (900, int(roi.shape[0] * 900 / roi.shape[1])))
    return float(cv2.Laplacian(roi, cv2.CV_64F).var())


def scan_academic_omr_page(image_bytes, *, questions):
    questions = list(questions)
    expected_total_pages = total_omr_pages(len(questions))

    if expected_total_pages <= 0:
        raise AcademicOMRScanError(
            'This academic test has no questions.',
            code='NO_QUESTIONS',
        )

    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
    if image is None:
        raise AcademicOMRScanError(
            'The camera image could not be opened.',
            code='INVALID_IMAGE',
        )

    warped, qr, _ = _registered_academic_image(image)
    if _academic_focus_score(warped) < 28.0:
        raise AcademicOMRScanError(
            'The answer area is too blurry. Hold steady and focus on the paper.',
            code='ACADEMIC_IMAGE_BLURRY',
        )

    if qr['total_pages'] != expected_total_pages:
        raise AcademicOMRScanError(
            'The QR page count does not match the current exam. Regenerate the answer sheet.',
            code='PAPER_OUTDATED',
        )

    page_number = qr['page_number']
    if page_number < 1 or page_number > expected_total_pages:
        raise AcademicOMRScanError(
            'The QR contains an invalid page number.',
            code='INVALID_PAGE',
        )

    gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
    gray = cv2.GaussianBlur(gray, (3, 3), 0)

    page_start = (page_number - 1) * OMR_ITEMS_PER_PAGE
    page_questions = questions[page_start: page_start + OMR_ITEMS_PER_PAGE]

    answers = []
    issues = []
    page_score = 0

    # New papers use the stable 50-item grid. During rollout, instructors may
    # still have already-printed shorter papers that used the older responsive
    # geometry. Detect which grid actually matches the photographed sheet so a
    # 30-item legacy print does not become BLANK simply because the backend was
    # updated after it was printed.
    layout_candidate = _choose_academic_layout(gray, page_questions)
    thresholds = layout_candidate['thresholds']

    for local_index, question in enumerate(page_questions):
        detected = layout_candidate['rows'][local_index]
        is_correct = (
            detected['status'] == 'OK'
            and detected['selected_answer'] == question.correct_answer
        )
        if is_correct:
            page_score += 1

        section = getattr(question, 'section', None)
        answer = {
            'question': question.id,
            'order': question.order,
            'section': getattr(section, 'id', None),
            'section_title': getattr(section, 'title', '') if section is not None else '',
            'selected_answer': detected['selected_answer'],
            'correct_answer': question.correct_answer,
            'status': detected['status'],
            'confidence': detected['confidence'],
            'is_correct': is_correct,
            # Useful during testing/tuning; values are normalized fill scores,
            # not raw image pixels.
            'fill_ratios': detected.get('fill_ratios', {}),
        }
        answers.append(answer)

        if detected['status'] != 'OK':
            issues.append({
                'question': question.id,
                'order': question.order,
                'section': getattr(section, 'id', None),
                'section_title': getattr(section, 'title', '') if section is not None else '',
                'status': detected['status'],
            })

    return {
        **qr,
        'question_count': len(questions),
        'page_question_count': len(page_questions),
        'page_score': page_score,
        'answers': answers,
        'issues': issues,
        'detection': {
            'layout': layout_candidate['layout_name'],
            'matched_bubbles': layout_candidate['matched_bubbles'],
            'grid_support': round(layout_candidate['grid_support'], 3),
            'mark_threshold': round(thresholds['mark_threshold'], 3),
            'unclear_threshold': round(thresholds['unclear_threshold'], 3),
            'ok_count': layout_candidate['ok_count'],
            'unclear_count': layout_candidate['unclear_count'],
            'multiple_count': layout_candidate['multiple_count'],
        },
    }


def decode_academic_paper_qr(image_bytes):
    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
    if image is None:
        raise AcademicOMRScanError(
            'The camera image could not be opened.',
            code='INVALID_IMAGE',
        )

    _, qr, _ = _registered_academic_image(image)
    return qr
