import 'dart:convert';

final Map<String, (int, int)> _samples = <String, (int, int)>{};

Stopwatch profileStart() => Stopwatch()..start();

void profileEnd(String stage, Stopwatch stopwatch, {int count = 1}) {
  stopwatch.stop();
  final (int oldCount, int total) = _samples[stage] ?? (0, 0);
  _samples[stage] = (oldCount + count, total + stopwatch.elapsedMicroseconds);
}

Future<T> profileAsync<T>(String stage, Future<T> Function() body) async {
  final Stopwatch watch = profileStart();
  try {
    return await body();
  } finally {
    profileEnd(stage, watch);
  }
}

void printProfile() {
  print('GRIDVIEW_TEST_PROFILE ${jsonEncode(_samples.map(
    (String key, (int, int) value) => MapEntry<String, List<int>>(key, <int>[value.$1, value.$2]),
  ))}');
}
