import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridview/features/settings/domain/release_history.dart';

/// The repository-owned release history is data that people edit at every
/// release. These tests are its schema: they fail the moment an entry is
/// malformed, out of order, untranslated or claims a release that has not
/// shipped.
void main() {
  final RegExp semver = RegExp(r'^\d+\.\d+\.\d+$');
  final RegExp isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  List<ReleaseNote> published() => releaseHistory
      .where((ReleaseNote n) => n.status == ReleaseStatus.published)
      .toList();

  List<int> parts(String v) => v.split('.').map(int.parse).toList();

  int compare(String a, String b) {
    final List<int> x = parts(a);
    final List<int> y = parts(b);
    for (int i = 0; i < 3; i++) {
      if (x[i] != y[i]) return x[i].compareTo(y[i]);
    }
    return 0;
  }

  test('published releases carry a semantic version', () {
    expect(published(), isNotEmpty);
    for (final ReleaseNote note in published()) {
      expect(note.version, isNotNull);
      expect(note.version, matches(semver));
    }
  });

  test('releases are newest first and never repeat a version', () {
    final List<String> versions = published()
        .map((ReleaseNote n) => n.version!)
        .toList();
    expect(versions.toSet(), hasLength(versions.length));
    for (int i = 1; i < versions.length; i++) {
      expect(
        compare(versions[i - 1], versions[i]),
        greaterThan(0),
        reason: '${versions[i - 1]} must come before ${versions[i]}',
      );
    }
  });

  test('an upcoming draft has neither version nor date and comes first', () {
    final List<ReleaseNote> drafts = releaseHistory
        .where((ReleaseNote n) => n.status == ReleaseStatus.upcoming)
        .toList();
    expect(drafts.length, lessThanOrEqualTo(1));
    for (final ReleaseNote draft in drafts) {
      expect(draft.version, isNull, reason: 'a draft claims no version');
      expect(draft.date, isNull, reason: 'a draft claims no date');
      expect(releaseHistory.first, same(draft));
    }
  });

  test('a date is a real calendar day and never in the future', () {
    for (final ReleaseNote note in releaseHistory) {
      final String? date = note.date;
      if (date == null) continue;
      expect(date, matches(isoDate));
      final DateTime? parsed = note.parsedDate;
      expect(parsed, isNotNull);
      expect(
        '${parsed!.year.toString().padLeft(4, '0')}-'
        '${parsed.month.toString().padLeft(2, '0')}-'
        '${parsed.day.toString().padLeft(2, '0')}',
        date,
        reason: 'no rolled-over day such as 2025-02-31',
      );
      expect(parsed.isAfter(DateTime.now()), isFalse);
    }
  });

  test('dates never run backwards through the history', () {
    DateTime? newer;
    for (final ReleaseNote note in published()) {
      final DateTime? date = note.parsedDate;
      if (date == null) continue;
      if (newer != null) expect(date.isAfter(newer), isFalse);
      newer = date;
    }
  });

  test('every entry has changes, in both languages, as plain sentences', () {
    for (final ReleaseNote note in releaseHistory) {
      expect(note.changes, isNotEmpty, reason: '${note.version}');
      final List<ReleaseText> all = <ReleaseText>[?note.title, ...note.changes];
      for (final ReleaseText text in all) {
        for (final String language in <String>[text.en, text.es]) {
          expect(language.trim(), isNotEmpty);
          expect(language, equals(language.trim()));
        }
        // A translation is a translation, not a copy of the English.
        expect(text.es, isNot(text.en));
      }
    }
  });

  test('text resolves to Spanish for es and English for everything else', () {
    const ReleaseText text = ReleaseText(en: 'Hello', es: 'Hola');
    expect(text.resolve(const Locale('es')), 'Hola');
    expect(text.resolve(const Locale('es', 'MX')), 'Hola');
    expect(text.resolve(const Locale('en')), 'Hello');
    expect(text.resolve(const Locale('fr')), 'Hello');
  });
}
