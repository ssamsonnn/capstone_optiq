import cv2
import numpy as np


CANONICAL_WIDTH = 1200
CANONICAL_HEIGHT = 1650

# The official DAT sheet already contains letters inside the bubbles. A blank
# bubble therefore contains some dark ink even when the applicant did not mark
# it. Detection is intentionally conservative: printed letters, circle outlines,
# shadows, dust, and tiny specks should remain BLANK; weak evidence becomes
# UNCLEAR instead of being guessed as an answer.
MARK_THRESHOLD_MIN = 0.42
MARK_THRESHOLD_MAX = 0.58
UNCLEAR_THRESHOLD_MIN = 0.20
MIN_MARK_MARGIN = 0.12

# Additional evidence required for a real mark. A filled/shaded bubble changes
# a meaningful part of the bubble centre, whereas the pre-printed option letter
# usually changes only thin strokes.
MIN_MEDIAN_DROP = 24.0
MIN_MEAN_DROP = 18.0
MIN_CLEAN_COVERAGE = 0.22

# Extremely blurry captures are rejected before answer extraction. The existing
# template-match guard remains the primary alignment check.
MIN_FOCUS_SCORE = 28.0

# Bubble-outline detection is used only to refine/snap the stored template
# coordinates after the photographed page has been perspective corrected.
BUBBLE_SNAP_DISTANCE = 18.0

# A page must align with enough printed bubble centres before any answers are
# accepted. This prevents a wrong DAT page, a sideways/upside-down sheet, or a
# badly cropped/blurred capture from being treated as a valid scan.
MIN_TEMPLATE_MATCH = 0.70
MIN_PAGE_MATCH_MARGIN = 0.08


class StandardizedOMRScanError(Exception):
    def __init__(self, message, code='STANDARDIZED_SCAN_ERROR'):
        super().__init__(message)
        self.message = message
        self.code = code


def _regular_labels(item_number, choice_count):
    if choice_count == 3:
        return ('A', 'B', 'C')
    if choice_count == 4:
        return (
            ('A', 'B', 'C', 'D')
            if item_number % 2 == 1
            else ('F', 'G', 'H', 'J')
        )
    if choice_count == 5:
        return (
            ('A', 'B', 'C', 'D', 'E')
            if item_number % 2 == 1
            else ('F', 'G', 'H', 'J', 'K')
        )
    return tuple(str(i + 1) for i in range(choice_count))


def _grid_block(start_item, count, xs, y_start, y_step, *, label_mode='regular'):
    return {
        'start_item': start_item,
        'count': count,
        'xs': tuple(float(x) for x in xs),
        'y_start': float(y_start),
        'y_step': float(y_step),
        'label_mode': label_mode,
    }


def _section(title, page_number, blocks):
    return {
        'title': title,
        'page_number': page_number,
        'blocks': blocks,
    }


# DAT Level 2, Form C answer-document template.
#
# The positions below are intentionally approximate "anchor" coordinates.
# After perspective correction the scanner searches for the printed bubble
# outline close to each anchor and snaps to the detected centre. This makes
# the scanner less sensitive to small camera/paper distortions while keeping
# the official standardized answer document unchanged.
#
# SAMPLE boxes are deliberately excluded from every block.
DAT_LEVEL_2_FORM_C = {
    'code': 'DAT_L2_FORM_C',
    'name': 'Differential Aptitude Tests - Level 2, Form C',
    'page_count': 2,
    'sections': [
        # PAGE 1 ----------------------------------------------------------
        _section('Verbal Reasoning', 1, [
            _grid_block(1, 5, (256, 279, 302, 324, 348), 241, 22.8),
            _grid_block(6, 7, (416, 439, 462, 484, 508), 198, 22.7),
            _grid_block(13, 7, (574, 597, 620, 642, 666), 201, 22.7),
            _grid_block(20, 7, (733, 756, 779, 801, 826), 205, 22.4),
            _grid_block(27, 7, (893, 915, 938, 961, 984), 209, 22.3),
            _grid_block(34, 7, (1049, 1071, 1093, 1115, 1138), 214, 22.3),
        ]),
        _section('Numerical Reasoning', 1, [
            _grid_block(1, 5, (250, 273, 296, 319, 343), 425.6, 23.3),
            _grid_block(6, 7, (411, 434, 458, 480, 504), 381.8, 23.4),
            _grid_block(13, 7, (571, 594, 617, 639, 663), 385.1, 23.5),
            _grid_block(20, 7, (731, 754, 777, 800, 824), 388.0, 23.4),
            _grid_block(27, 7, (893, 916, 939, 961, 985), 391.1, 23.3),
            _grid_block(34, 7, (1050, 1072, 1095, 1116, 1139), 395.2, 22.9),
        ]),
        _section('Abstract Reasoning', 1, [
            _grid_block(1, 5, (246, 269, 293, 316, 340), 613.3, 23.6),
            _grid_block(6, 7, (408, 432, 455, 478, 502), 571.0, 23.4),
            _grid_block(13, 7, (569, 592, 615, 637, 661), 573.7, 23.3),
            _grid_block(20, 7, (729, 752, 775, 797, 822), 577.0, 23.3),
            _grid_block(27, 7, (890, 914, 937, 960, 984), 578.9, 23.2),
            _grid_block(34, 7, (1049, 1072, 1095, 1117, 1141), 580.9, 23.2),
        ]),
        _section('Perceptual Speed and Accuracy - Part 2', 1, [
            _grid_block(1, 15, (77, 101, 124, 147, 171), 797, 48.2, label_mode='position'),
            _grid_block(16, 15, (239, 262, 286, 309, 333), 800, 48.3, label_mode='position'),
            _grid_block(31, 14, (399, 422, 445, 469, 492), 803, 48.4, label_mode='position'),
            _grid_block(45, 14, (558, 581, 604, 628, 651), 807, 48.4, label_mode='position'),
            _grid_block(59, 14, (717, 740, 764, 787, 810), 810, 48.2, label_mode='position'),
            _grid_block(73, 14, (877, 900, 924, 947, 970), 813, 48.2, label_mode='position'),
            _grid_block(87, 14, (1038, 1061, 1084, 1108, 1131), 815, 48.2, label_mode='position'),
        ]),

        # PAGE 2 ----------------------------------------------------------
        _section('Mechanical Reasoning', 2, [
            _grid_block(1, 10, (224, 247, 269), 332, 23.8),
            _grid_block(11, 10, (396, 418, 441), 331, 24.1),
            _grid_block(21, 10, (568, 591, 614), 333, 24.1),
            _grid_block(31, 10, (739, 761, 784), 331, 24.1),
            _grid_block(41, 10, (914, 936, 959), 332, 23.8),
            _grid_block(51, 10, (1082, 1105, 1126), 332, 23.5),
        ]),
        _section('Space Relations', 2, [
            _grid_block(1, 10, (235, 258, 282, 304), 665, 23.8),
            _grid_block(11, 10, (444, 467, 490, 512), 666, 23.8),
            _grid_block(21, 10, (647, 669, 692, 714), 666, 23.8),
            _grid_block(31, 10, (850, 873, 896, 919), 664, 23.8),
            _grid_block(41, 10, (1056, 1079, 1103, 1125), 663, 23.7),
        ]),
        _section('Spelling', 2, [
            _grid_block(1, 8, (237, 260, 282, 305), 998.3, 23.8),
            _grid_block(9, 8, (442, 465, 488, 510), 998.3, 23.8),
            _grid_block(17, 8, (645, 667, 689, 711), 998.3, 23.8),
            _grid_block(25, 8, (852, 875, 899, 921), 998.3, 23.8),
            _grid_block(33, 8, (1057, 1081, 1103, 1126), 998.3, 23.8),
        ]),
        _section('Language Usage', 2, [
            _grid_block(1, 8, (263, 285, 308, 330, 354), 1285.2, 23.8),
            _grid_block(9, 8, (458, 480, 503, 525, 549), 1285.2, 23.8),
            _grid_block(17, 8, (654, 676, 699, 721, 744), 1285.2, 23.8),
            _grid_block(25, 8, (847, 870, 893, 915, 939), 1285.2, 23.8),
            _grid_block(33, 8, (1041, 1062, 1085, 1107, 1130), 1285.2, 23.8),
        ]),
    ],
}


TEMPLATES = {
    DAT_LEVEL_2_FORM_C['code']: DAT_LEVEL_2_FORM_C,
}


def get_standardized_template(template_code):
    template = TEMPLATES.get(str(template_code or '').strip().upper())
    if template is None:
        raise StandardizedOMRScanError(
            'Unsupported standardized OMR template.',
            code='STANDARDIZED_TEMPLATE_NOT_FOUND',
        )
    return template


def _order_points(points):
    pts = np.asarray(points, dtype=np.float32)
    sums = pts.sum(axis=1)
    diffs = np.diff(pts, axis=1).reshape(-1)
    return np.float32([
        pts[np.argmin(sums)],
        pts[np.argmin(diffs)],
        pts[np.argmax(sums)],
        pts[np.argmax(diffs)],
    ])


def _robust_linear_fit(independent, dependent, *, iterations=5):
    x = np.asarray(independent, dtype=np.float64)
    y = np.asarray(dependent, dtype=np.float64)

    valid = np.isfinite(x) & np.isfinite(y)
    x = x[valid]
    y = y[valid]

    if x.size < 20:
        raise StandardizedOMRScanError(
            'The paper edges are not clear enough. Use a contrasting background.',
            code='PAPER_EDGE_UNCLEAR',
        )

    for _ in range(iterations):
        slope, intercept = np.polyfit(x, y, 1)
        residual = y - (slope * x + intercept)
        median = np.median(residual)
        mad = np.median(np.abs(residual - median)) + 1e-6
        tolerance = max(5.0, 3.5 * 1.4826 * mad)
        keep = np.abs(residual - median) <= tolerance

        if keep.sum() == x.size:
            break
        if keep.sum() < 20:
            break

        x = x[keep]
        y = y[keep]

    slope, intercept = np.polyfit(x, y, 1)
    return float(slope), float(intercept)


def _paper_mask(image):
    """
    Segment the light/neutral standardized answer sheet from the surrounding
    desk/background. A small downscaled image keeps this fast enough for
    webcam/mobile captures.
    """
    height, width = image.shape[:2]
    small_width = 384
    small_height = max(256, int(round(height * small_width / width)))

    small = cv2.resize(
        image,
        (small_width, small_height),
        interpolation=cv2.INTER_AREA,
    )

    hsv = cv2.cvtColor(small, cv2.COLOR_BGR2HSV)
    lab = cv2.cvtColor(small, cv2.COLOR_BGR2LAB)

    samples = lab.reshape((-1, 3)).astype(np.float32)
    criteria = (
        cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER,
        25,
        0.5,
    )

    # OpenCV k-means uses a random initializer. Without a fixed seed the
    # exact same captured sheet can occasionally produce a different paper
    # mask and therefore a different perspective warp. Keep this deterministic
    # so repeated scans of the same image align the same way.
    cv2.setRNGSeed(11)
    _, labels_flat, _ = cv2.kmeans(
        samples,
        5,
        None,
        criteria,
        2,
        cv2.KMEANS_PP_CENTERS,
    )
    labels = labels_flat.reshape((small_height, small_width))

    selected_clusters = []
    saturation = hsv[:, :, 1]
    brightness = hsv[:, :, 2]

    for cluster in range(5):
        pixels = labels == cluster
        if not np.any(pixels):
            continue

        mean_saturation = float(saturation[pixels].mean())
        mean_brightness = float(brightness[pixels].mean())

        # Cream/white paper remains relatively neutral even when a shadow is
        # cast over the page. Brown desks and coloured objects are excluded.
        if mean_saturation < 60 and mean_brightness > 105:
            selected_clusters.append(cluster)

    if not selected_clusters:
        raise StandardizedOMRScanError(
            'The answer sheet could not be separated from the background.',
            code='PAPER_NOT_FOUND',
        )

    mask = np.isin(labels, selected_clusters).astype(np.uint8) * 255
    mask = cv2.morphologyEx(
        mask,
        cv2.MORPH_CLOSE,
        np.ones((9, 9), np.uint8),
        iterations=2,
    )

    count, components, stats, _ = cv2.connectedComponentsWithStats(
        (mask > 0).astype(np.uint8),
        8,
    )

    if count <= 1:
        raise StandardizedOMRScanError(
            'The answer sheet could not be detected.',
            code='PAPER_NOT_FOUND',
        )

    largest = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    component = (components == largest).astype(np.uint8) * 255

    return cv2.resize(
        component,
        (width, height),
        interpolation=cv2.INTER_NEAREST,
    )


def _intersect_x_of_y_with_y_of_x(x_slope, x_intercept, y_slope, y_intercept):
    denominator = 1.0 - (x_slope * y_slope)
    if abs(denominator) < 1e-8:
        raise StandardizedOMRScanError(
            'The paper edges could not be aligned.',
            code='PAPER_EDGE_UNCLEAR',
        )

    x = (x_slope * y_intercept + x_intercept) / denominator
    y = y_slope * x + y_intercept
    return [x, y]


def _detect_page_quad_from_mask(image):
    mask = _paper_mask(image)
    height, width = mask.shape[:2]

    contours, _ = cv2.findContours(
        mask,
        cv2.RETR_EXTERNAL,
        cv2.CHAIN_APPROX_NONE,
    )
    if not contours:
        raise StandardizedOMRScanError(
            'The answer sheet could not be detected.',
            code='PAPER_NOT_FOUND',
        )

    contour = max(contours, key=cv2.contourArea)
    image_area = float(height * width)
    if cv2.contourArea(contour) < image_area * 0.45:
        raise StandardizedOMRScanError(
            'Move the camera back so the complete answer sheet is visible.',
            code='PAPER_TOO_SMALL',
        )

    points = contour[:, 0, :]

    top = points[
        (points[:, 1] < height * 0.16)
        & (points[:, 0] > width * 0.03)
        & (points[:, 0] < width * 0.95)
    ]
    bottom = points[
        (points[:, 1] > height * 0.82)
        & (points[:, 0] > width * 0.01)
        & (points[:, 0] < width * 0.98)
    ]
    left = points[
        (points[:, 0] < width * 0.12)
        & (points[:, 1] > height * 0.03)
        & (points[:, 1] < height * 0.98)
    ]
    right = points[
        (points[:, 0] > width * 0.80)
        & (points[:, 0] < width * 0.985)
        & (points[:, 1] > height * 0.04)
        & (points[:, 1] < height * 0.98)
    ]

    # top/bottom: y = a*x + b
    top_slope, top_intercept = _robust_linear_fit(top[:, 0], top[:, 1])
    bottom_slope, bottom_intercept = _robust_linear_fit(
        bottom[:, 0],
        bottom[:, 1],
    )

    # left/right: x = a*y + b
    left_slope, left_intercept = _robust_linear_fit(left[:, 1], left[:, 0])
    right_slope, right_intercept = _robust_linear_fit(
        right[:, 1],
        right[:, 0],
    )

    quad = np.float32([
        _intersect_x_of_y_with_y_of_x(
            left_slope,
            left_intercept,
            top_slope,
            top_intercept,
        ),
        _intersect_x_of_y_with_y_of_x(
            right_slope,
            right_intercept,
            top_slope,
            top_intercept,
        ),
        _intersect_x_of_y_with_y_of_x(
            right_slope,
            right_intercept,
            bottom_slope,
            bottom_intercept,
        ),
        _intersect_x_of_y_with_y_of_x(
            left_slope,
            left_intercept,
            bottom_slope,
            bottom_intercept,
        ),
    ])

    quad[:, 0] = np.clip(quad[:, 0], 0, width - 1)
    quad[:, 1] = np.clip(quad[:, 1], 0, height - 1)
    return quad


def _detect_page_quad_legacy(image):
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (7, 7), 0)
    edges = cv2.Canny(blurred, 45, 135)
    edges = cv2.dilate(edges, np.ones((5, 5), np.uint8), iterations=1)

    contours, _ = cv2.findContours(
        edges,
        cv2.RETR_LIST,
        cv2.CHAIN_APPROX_SIMPLE,
    )

    image_area = float(image.shape[0] * image.shape[1])
    for contour in sorted(contours, key=cv2.contourArea, reverse=True):
        area = cv2.contourArea(contour)
        if area < image_area * 0.30:
            continue

        perimeter = cv2.arcLength(contour, True)
        approx = cv2.approxPolyDP(contour, 0.02 * perimeter, True)
        if len(approx) == 4:
            return _order_points(approx.reshape(4, 2))

    raise StandardizedOMRScanError(
        'The complete answer sheet could not be detected. Keep all paper edges visible.',
        code='PAPER_NOT_FOUND',
    )


def _detect_page_quad(image):
    try:
        return _detect_page_quad_from_mask(image)
    except StandardizedOMRScanError:
        return _detect_page_quad_legacy(image)


def _warp_document(image):
    source = _detect_page_quad(image)
    destination = np.float32([
        [0, 0],
        [CANONICAL_WIDTH - 1, 0],
        [CANONICAL_WIDTH - 1, CANONICAL_HEIGHT - 1],
        [0, CANONICAL_HEIGHT - 1],
    ])

    matrix = cv2.getPerspectiveTransform(source, destination)
    return cv2.warpPerspective(
        image,
        matrix,
        (CANONICAL_WIDTH, CANONICAL_HEIGHT),
        flags=cv2.INTER_LINEAR,
        borderValue=(255, 255, 255),
    )


def _detect_bubble_centres(gray):
    blurred = cv2.GaussianBlur(gray, (3, 3), 0)
    circles = cv2.HoughCircles(
        blurred,
        cv2.HOUGH_GRADIENT,
        dp=1.10,
        minDist=10,
        param1=100,
        param2=16,
        minRadius=7,
        maxRadius=12,
    )

    if circles is None:
        return np.empty((0, 2), dtype=np.float32)

    return np.asarray(circles[0, :, :2], dtype=np.float32)


def _snap_bubble_centre(x, y, centres):
    if centres.size == 0:
        return float(x), float(y), False

    dx = centres[:, 0] - float(x)
    dy = centres[:, 1] - float(y)
    distances = np.sqrt((dx * dx) + (dy * dy))
    nearest = int(np.argmin(distances))

    if distances[nearest] <= BUBBLE_SNAP_DISTANCE:
        return (
            float(centres[nearest, 0]),
            float(centres[nearest, 1]),
            True,
        )

    return float(x), float(y), False


def _bubble_metrics(gray, x, y, *, radius=9):
    """
    Measure one standardized bubble while ignoring the printed option letter
    and the circle outline as much as possible.

    We combine:
      * local paper-to-centre contrast,
      * median/mean darkness change in the bubble centre,
      * cleaned dark-pixel coverage after morphology, and
      * the largest connected dark region.

    A printed A/B/C/D/F/G/H/J/K is thin, so it normally has a low median drop
    and low cleaned coverage. A genuinely shaded response darkens a much larger
    area and scores high on several independent signals.
    """
    x = int(round(x))
    y = int(round(y))
    radius = int(radius)

    background_radius = max(radius + 7, int(round(radius * 2.30)))
    bx1 = max(0, x - background_radius)
    bx2 = min(gray.shape[1], x + background_radius + 1)
    by1 = max(0, y - background_radius)
    by2 = min(gray.shape[0], y + background_radius + 1)
    background_roi = gray[by1:by2, bx1:bx2]

    empty = {
        'score': 0.0,
        'median_drop': 0.0,
        'mean_drop': 0.0,
        'clean_coverage': 0.0,
        'soft_coverage': 0.0,
        'largest_component': 0.0,
    }
    if background_roi.size == 0:
        return empty

    yy_bg, xx_bg = np.ogrid[
        :background_roi.shape[0],
        :background_roi.shape[1],
    ]
    bg_cx = (background_roi.shape[1] - 1) / 2.0
    bg_cy = (background_roi.shape[0] - 1) / 2.0
    bg_distance_sq = (
        (xx_bg - bg_cx) ** 2 + (yy_bg - bg_cy) ** 2
    )
    annulus = background_roi[
        (bg_distance_sq >= (radius * 1.25) ** 2)
        & (bg_distance_sq <= (background_radius * 0.95) ** 2)
    ]
    if annulus.size < 20:
        annulus = background_roi.reshape(-1)

    local_background = float(np.percentile(annulus, 88))

    x1 = max(0, x - radius)
    x2 = min(gray.shape[1], x + radius + 1)
    y1 = max(0, y - radius)
    y2 = min(gray.shape[0], y + radius + 1)
    roi = gray[y1:y2, x1:x2]
    if roi.size == 0:
        return empty

    yy, xx = np.ogrid[:roi.shape[0], :roi.shape[1]]
    cx = (roi.shape[1] - 1) / 2.0
    cy = (roi.shape[0] - 1) / 2.0

    # Ignore most of the printed circle outline. The option letter remains
    # inside this region, so morphology and median contrast are both used.
    core = (
        (xx - cx) ** 2 + (yy - cy) ** 2
        <= (radius * 0.70) ** 2
    )
    core_pixels = roi[core].astype(np.float32)
    if core_pixels.size == 0:
        return empty

    median_value = float(np.median(core_pixels))
    mean_value = float(np.mean(core_pixels))
    median_drop = max(0.0, local_background - median_value)
    mean_drop = max(0.0, local_background - mean_value)

    dark_threshold = max(
        45.0,
        min(210.0, local_background - 45.0),
    )
    dark = (
        (roi < dark_threshold).astype(np.uint8)
        * core.astype(np.uint8)
        * 255
    )

    # 3x3 retains lighter pencil shading. 5x5 aggressively removes thin
    # pre-printed letter strokes and is the stronger mark signal.
    opened_soft = cv2.morphologyEx(
        dark,
        cv2.MORPH_OPEN,
        np.ones((3, 3), np.uint8),
    )
    opened_clean = cv2.morphologyEx(
        dark,
        cv2.MORPH_OPEN,
        np.ones((5, 5), np.uint8),
    )

    denominator = int(core.sum())
    if denominator <= 0:
        return empty

    soft_coverage = float(
        np.count_nonzero(opened_soft) / denominator
    )
    clean_coverage = float(
        np.count_nonzero(opened_clean) / denominator
    )

    component_count, _, stats, _ = cv2.connectedComponentsWithStats(
        (opened_soft > 0).astype(np.uint8),
        8,
    )
    if component_count <= 1:
        largest_component = 0.0
    else:
        largest_component = float(
            stats[1:, cv2.CC_STAT_AREA].max() / denominator
        )

    median_score = min(1.0, median_drop / 95.0)
    mean_score = min(1.0, mean_drop / 85.0)

    # A true fill should score highly on multiple signals. Keeping the score
    # bounded to 0..1 also makes page-adaptive thresholds stable.
    score = (
        (median_score * 0.42)
        + (mean_score * 0.23)
        + (clean_coverage * 0.25)
        + (largest_component * 0.10)
    )

    return {
        'score': float(min(1.0, max(0.0, score))),
        'median_drop': median_drop,
        'mean_drop': mean_drop,
        'clean_coverage': clean_coverage,
        'soft_coverage': soft_coverage,
        'largest_component': largest_component,
    }


def _choice_metrics(gray, centres, xs, y):
    metrics = []
    snapped_count = 0

    for x in xs:
        sx, sy, snapped = _snap_bubble_centre(x, y, centres)
        snapped_count += int(snapped)

        # A tiny local search compensates for sub-pixel perspective/template
        # differences after snapping. We keep the strongest nearby candidate.
        candidates = []
        for dx, dy in (
            (0.0, 0.0),
            (-1.0, 0.0),
            (1.0, 0.0),
            (0.0, -1.0),
            (0.0, 1.0),
        ):
            candidates.append(
                _bubble_metrics(gray, sx + dx, sy + dy)
            )

        metrics.append(
            max(
                candidates,
                key=lambda row: (
                    row['score'],
                    row['median_drop'],
                    row['clean_coverage'],
                ),
            )
        )

    return metrics, snapped_count


def _metric_is_real_mark(metric, mark_threshold):
    strong_coverage = (
        metric['clean_coverage'] >= MIN_CLEAN_COVERAGE
        or metric['soft_coverage'] >= (MIN_CLEAN_COVERAGE + 0.10)
    )
    strong_contrast = (
        metric['median_drop'] >= MIN_MEDIAN_DROP
        and metric['mean_drop'] >= MIN_MEAN_DROP
    )

    # Allow a heavily scribbled/filled mark even when the centre median is
    # slightly affected by glare, but never accept contrast alone.
    return (
        metric['score'] >= mark_threshold
        and (
            (strong_contrast and strong_coverage)
            or (
                metric['clean_coverage'] >= 0.36
                and metric['mean_drop'] >= 26.0
            )
        )
    )


def _page_choice_thresholds(gray, centres, template, page_number):
    """
    Estimate the blank/noise ceiling from this exact captured page.

    A multiple-choice item can contain at most one intended answer, therefore
    most printed bubbles on a page are blank. The 70th percentile is a robust
    estimate of the page's blank/noise level and adapts to phone exposure,
    shadows, paper tone, and print darkness.
    """
    scores = []

    for section in template['sections']:
        if section['page_number'] != page_number:
            continue

        for block in section['blocks']:
            for offset in range(block['count']):
                y = block['y_start'] + (offset * block['y_step'])
                metrics, _ = _choice_metrics(
                    gray,
                    centres,
                    block['xs'],
                    y,
                )
                scores.extend(metric['score'] for metric in metrics)

    if not scores:
        return {
            'mark_threshold': MARK_THRESHOLD_MIN,
            'unclear_threshold': UNCLEAR_THRESHOLD_MIN,
            'margin': MIN_MARK_MARGIN,
            'blank_ceiling': 0.0,
        }

    blank_ceiling = float(np.percentile(scores, 70))
    mark_threshold = max(
        MARK_THRESHOLD_MIN,
        min(MARK_THRESHOLD_MAX, blank_ceiling + 0.16),
    )
    unclear_threshold = max(
        UNCLEAR_THRESHOLD_MIN,
        min(mark_threshold - 0.08, blank_ceiling + 0.07),
    )

    return {
        'mark_threshold': mark_threshold,
        'unclear_threshold': unclear_threshold,
        'margin': MIN_MARK_MARGIN,
        'blank_ceiling': blank_ceiling,
    }


def _read_choice(
    gray,
    centres,
    item_number,
    xs,
    y,
    label_mode,
    *,
    thresholds=None,
):
    if label_mode == 'position':
        labels = tuple(str(i + 1) for i in range(len(xs)))
    else:
        labels = _regular_labels(item_number, len(xs))

    metrics, snapped_count = _choice_metrics(
        gray,
        centres,
        xs,
        y,
    )
    scores = [metric['score'] for metric in metrics]

    thresholds = thresholds or {
        'mark_threshold': MARK_THRESHOLD_MIN,
        'unclear_threshold': UNCLEAR_THRESHOLD_MIN,
        'margin': MIN_MARK_MARGIN,
        'blank_ceiling': 0.0,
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
            selected = labels[selected_index]
            result_status = 'OK'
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
            result_status = 'UNCLEAR'
            confidence = max(
                0.0,
                min(0.49, selected_score - competing),
            )
    elif len(marked) > 1:
        selected = None
        result_status = 'MULTIPLE'
        confidence = 0.0
    else:
        best_metric = metrics[best_index]

        # Weak evidence is deliberately sent for review instead of guessed.
        # Thin pre-printed option letters generally fail the median/coverage
        # conditions below and remain BLANK.
        weak_evidence = (
            best >= unclear_threshold
            and (
                best_metric['median_drop'] >= 15.0
                or best_metric['clean_coverage'] >= 0.12
                or best_metric['soft_coverage'] >= 0.20
            )
        )

        if weak_evidence:
            selected = None
            result_status = 'UNCLEAR'
            confidence = max(0.0, min(0.49, best - second))
        else:
            selected = None
            result_status = 'BLANK'
            confidence = min(1.0, max(0.0, 1.0 - best))

    return {
        'item': item_number,
        'selected_answer': selected,
        'selected_index': (
            labels.index(selected) + 1
            if selected
            else None
        ),
        'status': result_status,
        'confidence': round(confidence, 3),
        'bubble_snap_count': snapped_count,
        'fill_scores': {
            labels[index]: round(scores[index], 3)
            for index in range(len(labels))
        },
        'mark_threshold': round(mark_threshold, 3),
    }


def _template_match_for_page(centres, template, page_number):
    total_expected = 0
    total_snapped = 0

    for section in template['sections']:
        if section['page_number'] != page_number:
            continue

        for block in section['blocks']:
            for offset in range(block['count']):
                y = block['y_start'] + (offset * block['y_step'])
                for x in block['xs']:
                    _, _, snapped = _snap_bubble_centre(x, y, centres)
                    total_expected += 1
                    total_snapped += int(snapped)

    if total_expected <= 0:
        return 0.0

    return float(total_snapped / total_expected)


def _detect_standardized_page(centres, template):
    matches = {
        page: _template_match_for_page(centres, template, page)
        for page in range(1, int(template['page_count']) + 1)
    }

    detected_page = max(matches, key=matches.get)
    return detected_page, matches



def _scan_focus_score(gray):
    """Return a simple sharpness score for the perspective-corrected page."""
    resized = gray
    if gray.shape[1] > 900:
        scale = 900.0 / gray.shape[1]
        resized = cv2.resize(
            gray,
            (
                int(round(gray.shape[1] * scale)),
                int(round(gray.shape[0] * scale)),
            ),
            interpolation=cv2.INTER_AREA,
        )

    return float(cv2.Laplacian(resized, cv2.CV_64F).var())


def _registered_standardized_image(image, template):
    """Try physical rotation without weakening the existing template guards."""
    best = None
    last_error = None
    for turns in range(4):
        rotated = np.ascontiguousarray(np.rot90(image, turns))
        try:
            source = _detect_page_quad(rotated)
            warped = _warp_document(rotated)
            gray = cv2.cvtColor(warped, cv2.COLOR_BGR2GRAY)
            focus = _scan_focus_score(gray)
            if focus < MIN_FOCUS_SCORE:
                last_error = StandardizedOMRScanError(
                    'The answer area is blurry. Hold steady and focus on the paper.',
                    code='STANDARDIZED_IMAGE_BLURRY',
                )
                continue
            centres = _detect_bubble_centres(gray)
            detected, matches = _detect_standardized_page(centres, template)
            candidate = (warped, gray, centres, detected, matches, focus,
                         source / np.float32([rotated.shape[1], rotated.shape[0]]))
            if best is None or matches[detected] > best[4][best[3]]:
                best = candidate
            if matches[detected] >= MIN_TEMPLATE_MATCH:
                return candidate
        except StandardizedOMRScanError as exc:
            last_error = exc
    if best is not None:
        return best
    raise last_error or StandardizedOMRScanError(
        'Keep all four paper corners visible.', code='DOCUMENT_NOT_FOUND',
    )


def scan_standardized_omr_page(
    image_bytes,
    *,
    template_code='DAT_L2_FORM_C',
    page_number,
):
    template = get_standardized_template(template_code)

    try:
        page_number = int(page_number)
    except (TypeError, ValueError):
        raise StandardizedOMRScanError(
            'Page number is required.',
            code='PAGE_NUMBER_REQUIRED',
        )

    if page_number < 1 or page_number > template['page_count']:
        raise StandardizedOMRScanError(
            'Invalid page number for this standardized answer sheet.',
            code='INVALID_STANDARDIZED_PAGE',
        )

    image_array = np.frombuffer(image_bytes, dtype=np.uint8)
    image = cv2.imdecode(image_array, cv2.IMREAD_COLOR)
    if image is None:
        raise StandardizedOMRScanError(
            'The uploaded image could not be opened.',
            code='INVALID_IMAGE',
        )

    warped, gray, centres, detected_page, page_matches, focus_score, _ = (
        _registered_standardized_image(image, template)
    )
    if focus_score < MIN_FOCUS_SCORE:
        raise StandardizedOMRScanError(
            (
                'The photo is too blurry for reliable OMR reading. '
                'Hold the phone steady, use the rear camera, tap to focus, '
                'and retake the complete page.'
            ),
            code='STANDARDIZED_IMAGE_BLURRY',
        )

    detected_match = page_matches.get(detected_page, 0.0)
    requested_match = page_matches.get(page_number, 0.0)

    if detected_match < MIN_TEMPLATE_MATCH:
        raise StandardizedOMRScanError(
            (
                'The answer sheet could not be matched reliably. Keep the '
                'complete page visible, upright in portrait orientation, '
                'and retake the image in good lighting.'
            ),
            code='LOW_TEMPLATE_MATCH',
        )

    if (
        detected_page != page_number
        and (detected_match - requested_match) >= MIN_PAGE_MATCH_MARGIN
    ):
        raise StandardizedOMRScanError(
            (
                f'This appears to be Page {detected_page}, not Page '
                f'{page_number}. Scan the correct page upright in portrait '
                'orientation.'
            ),
            code='WRONG_STANDARDIZED_PAGE',
        )

    if requested_match < MIN_TEMPLATE_MATCH:
        raise StandardizedOMRScanError(
            (
                f'Page {page_number} does not match the standardized '
                'template closely enough. Keep all four paper corners '
                'visible and retake the image.'
            ),
            code='LOW_TEMPLATE_MATCH',
        )

    thresholds = _page_choice_thresholds(
        gray,
        centres,
        template,
        page_number,
    )

    section_results = []
    all_issues = []
    total_items = 0
    total_expected_bubbles = 0
    total_snapped_bubbles = 0

    for section in template['sections']:
        if section['page_number'] != page_number:
            continue

        answers = []
        for block in section['blocks']:
            for offset in range(block['count']):
                item_number = block['start_item'] + offset
                y = block['y_start'] + (offset * block['y_step'])

                answer = _read_choice(
                    gray,
                    centres,
                    item_number,
                    block['xs'],
                    y,
                    block['label_mode'],
                    thresholds=thresholds,
                )
                answers.append(answer)

                total_expected_bubbles += len(block['xs'])
                total_snapped_bubbles += answer['bubble_snap_count']

                if answer['status'] in ('UNCLEAR', 'MULTIPLE'):
                    all_issues.append({
                        'section': section['title'],
                        'item': item_number,
                        'status': answer['status'],
                    })

        answers.sort(key=lambda row: row['item'])
        total_items += len(answers)

        section_results.append({
            'section': section['title'],
            'page_number': page_number,
            'item_count': len(answers),
            'marked_count': sum(1 for a in answers if a['status'] == 'OK'),
            'blank_count': sum(1 for a in answers if a['status'] == 'BLANK'),
            'review_count': sum(
                1
                for a in answers
                if a['status'] in ('UNCLEAR', 'MULTIPLE')
            ),
            'answers': answers,
        })

    snap_ratio = (
        total_snapped_bubbles / total_expected_bubbles
        if total_expected_bubbles
        else 0.0
    )

    return {
        'template_code': template['code'],
        'template_name': template['name'],
        'page_number': page_number,
        'detected_page_number': detected_page,
        'page_matches': {
            str(page): round(match, 3)
            for page, match in page_matches.items()
        },
        'total_pages': template['page_count'],
        'item_count_on_page': total_items,
        'template_match': round(snap_ratio, 3),
        'scan_quality': {
            'status': 'GOOD' if not all_issues else 'REVIEW',
            'focus_score': round(focus_score, 1),
            'mark_threshold': round(
                float(thresholds['mark_threshold']),
                3,
            ),
            'unclear_threshold': round(
                float(thresholds['unclear_threshold']),
                3,
            ),
            'blank_ceiling': round(
                float(thresholds['blank_ceiling']),
                3,
            ),
        },
        'sections': section_results,
        'issues': all_issues,
    }
