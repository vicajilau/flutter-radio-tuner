import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'history_revision_provider.g.dart';

/// Counts the changes made to the playback history, so that whoever shows it
/// knows when to read it again.
@Riverpod(keepAlive: true)
class HistoryRevision extends _$HistoryRevision {
  @override
  int build() => 0;

  /// Reports that the stored history changed.
  void bump() => state++;
}
