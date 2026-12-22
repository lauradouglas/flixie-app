/// Limit concurrent requests for independent items. The caller decides how to
/// record per-item failures. Do not start another batch after leaving its scope.
Future<void> runRequestBatches<T>(
  List<T> items, {
  required bool Function() isCurrent,
  required Future<void> Function(T) run,
}) async {
  const batchSize = 4;
  for (var start = 0; start < items.length; start += batchSize) {
    if (!isCurrent()) return;
    await Future.wait(items.skip(start).take(batchSize).map(run));
  }
}
