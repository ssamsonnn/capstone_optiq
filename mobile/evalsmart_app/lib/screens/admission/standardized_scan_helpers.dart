// Shared by web and mobile so page selection and answer review stay consistent.
List<int> standardizedRequiredPages(List<String> sections, int pageCount) {
  final allPages = List<int>.generate(pageCount, (index) => index + 1);
  if (sections.isEmpty) return allPages;
  const sectionPages = {
    'VERBAL REASONING': 1,
    'NUMERICAL REASONING': 1,
    'ABSTRACT REASONING': 1,
    'PERCEPTUAL SPEED AND ACCURACY PART 2': 1,
    'MECHANICAL REASONING': 2,
    'SPACE RELATIONS': 2,
    'SPELLING': 2,
    'LANGUAGE USAGE': 2,
  };
  final pages = <int>{};
  for (final section in sections) {
    final title = section.toUpperCase().replaceAll('&', ' AND ')
        .replaceAll(RegExp(r'[^A-Z0-9]+'), ' ').trim();
    final page = sectionPages[title];
    if (page == null || page > pageCount) return allPages;
    pages.add(page);
  }
  return pages.toList()..sort();
}

String standardizedAnswerLabel(Map<String, dynamic> answer) {
  final item = answer['item']?.toString() ?? '?';
  final status = (answer['status']?.toString() ?? 'BLANK').toUpperCase();
  final selected = answer['selected_answer']?.toString();
  return '$item: ${status == 'OK' && selected != null ? selected : status}';
}

bool standardizedScanMatches(Map<String, dynamic> scan, {
  required int examId, required int scheduleId, required int applicantId,
  required int pageNumber,
}) {
  bool matches(String field, int expected) {
    final value = scan[field];
    return value is Map && value['id']?.toString() == expected.toString();
  }
  return matches('exam', examId) && matches('schedule', scheduleId) &&
      matches('applicant', applicantId) &&
      scan['page_number']?.toString() == pageNumber.toString();
}
