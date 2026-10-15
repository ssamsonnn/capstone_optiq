"""Read-only camera preflight. Never extracts answers or saves a grade."""
import cv2
import numpy as np
from io import BytesIO
from PIL import Image

from .academic_omr import (
    AcademicOMRScanError, _registered_academic_image, _academic_focus_score,
)
from .standardized_omr import (
    StandardizedOMRScanError, get_standardized_template,
    _registered_standardized_image, MIN_TEMPLATE_MATCH, MIN_PAGE_MATCH_MARGIN,
)

def check_capture(image_bytes, *, mode, page_number=1, template_code='DAT_L2_FORM_C'):
    try:
        with Image.open(BytesIO(image_bytes)) as header:
            if header.width * header.height > 14_000_000:
                raise ValueError('The preview is too large.')
    except ValueError:
        raise
    except Exception as exc:
        raise ValueError('The preview image could not be opened.') from exc
    image = cv2.imdecode(np.frombuffer(image_bytes, dtype=np.uint8), cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError('The preview image could not be opened.')
    if image.shape[0] * image.shape[1] > 14_000_000:
        raise ValueError('The preview is too large.')
    if max(image.shape[:2]) > 1800:
        scale = 1800 / max(image.shape[:2])
        image = cv2.resize(image, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    try:
        if mode == 'academic':
            warped, qr, corners = _registered_academic_image(image)
            focus = _academic_focus_score(warped)
            if focus < 28:
                return {'ready': False, 'message': 'Hold steady; the answer area is blurry.',
                        'code': 'ACADEMIC_IMAGE_BLURRY', 'corners_found': 4}
            key = f"{qr['paper_token']}:{qr['page_number']}"
            details = {'qr_found': True, 'page_number': qr['page_number']}
        elif mode == 'standardized':
            template = get_standardized_template(template_code)
            page_number = int(page_number)
            if not 1 <= page_number <= template['page_count']:
                raise ValueError('Invalid standardized page.')
            _, _, _, detected, matches, focus, corners = (
                _registered_standardized_image(image, template)
            )
            if matches[detected] < MIN_TEMPLATE_MATCH:
                return {'ready': False, 'message': 'Show the complete standardized page.',
                        'code': 'LOW_TEMPLATE_MATCH', 'corners_found': 4}
            if detected != page_number and matches[detected] - matches[page_number] >= MIN_PAGE_MATCH_MARGIN:
                return {'ready': False, 'message': f'Show Page {page_number}; Page {detected} detected.',
                        'code': 'WRONG_STANDARDIZED_PAGE', 'corners_found': 4}
            if matches[page_number] < MIN_TEMPLATE_MATCH:
                return {'ready': False, 'message': 'Move closer and focus on the answer bubbles.',
                        'code': 'LOW_TEMPLATE_MATCH', 'corners_found': 4}
            key = f'{template_code}:{page_number}'
            details = {'page_number': page_number, 'template_match': matches[page_number]}
        else:
            raise ValueError('Invalid capture mode.')
        return {'ready': True, 'message': 'Paper detected. Hold steady.',
                'capture_key': key, 'corners_found': 4,
                'corners': corners.round(5).tolist(), 'focus_score': round(focus, 2),
                **details}
    except (AcademicOMRScanError, StandardizedOMRScanError) as exc:
        return {'ready': False, 'code': exc.code, 'message': exc.message,
                'corners_found': 4 if exc.code.startswith('QR') else None,
                'qr_found': False if exc.code.startswith('QR') else None}
