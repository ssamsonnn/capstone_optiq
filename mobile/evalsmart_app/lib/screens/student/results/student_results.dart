part of '../student_dashboard.dart';

extension _StudentResultsActions on _StudentDashboardState {
  Widget _buildMobileResults() {
    return RefreshIndicator(
      onRefresh:
          _loadAcademicCalendar,
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _mobilePageHeader(
              title:
                  'Results',
              subtitle:
                  'Your processed academic test scores',
              icon: Icons
                  .bar_chart_outlined,
            ),
            const SizedBox(
              height: 22,
            ),
            if (_isLoadingCalendar)
              const Padding(
                padding:
                    EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Center(
                  child:
                      CircularProgressIndicator(),
                ),
              )
            else if (_calendarError != null)
              _mobileEmptyCard(
                icon:
                    Icons.error_outline,
                title:
                    'Unable to load results',
                subtitle:
                    _calendarError!,
              )
            else if (_availableResults.isEmpty)
              _mobileEmptyCard(
                icon: Icons
                    .bar_chart_outlined,
                title:
                    'No results yet',
                subtitle:
                    'Scores will appear here after your answer sheet is processed.',
              )
            else
              ..._availableResults.map(
                (test) =>
                    Padding(
                  padding:
                      const EdgeInsets
                          .only(
                    bottom: 12,
                  ),
                  child:
                      _mobileExamCard(
                    test,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    return _simplePage(
      title: 'Results',
      subtitle: 'View processed scores from your completed academic tests',
      child: _isLoadingCalendar
          ? const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          : _calendarError != null
              ? _calendarErrorBox()
              : _availableResults.isEmpty
                  ? _placeholderBox(
                      icon: Icons.bar_chart_outlined,
                      title: 'No results yet',
                      subtitle: 'Scores will appear here after your answer sheet is scanned and processed.',
                    )
                  : Column(
                      children: _availableResults.map(_examCard).toList(),
                    ),
    );
  }

}
