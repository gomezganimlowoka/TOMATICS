import 'disease_info.dart';
import 'scan_record.dart';

/// Aggregated statistics derived from locally stored [ScanRecord] entries.
class ScanStats {
  final int totalScans;
  final int healthyCount;
  final int diseasedCount;
  final int activeIssueCount;
  final int bookmarkedCount;
  final int scansLast7Days;
  final String? mostCommonDiseaseLabel;

  /// Creates an aggregate of saved scan counts.
  const ScanStats({
    required this.totalScans,
    required this.healthyCount,
    required this.diseasedCount,
    required this.activeIssueCount,
    required this.bookmarkedCount,
    required this.scansLast7Days,
    this.mostCommonDiseaseLabel,
  });

  static const ScanStats empty = ScanStats(
    totalScans: 0,
    healthyCount: 0,
    diseasedCount: 0,
    activeIssueCount: 0,
    bookmarkedCount: 0,
    scansLast7Days: 0,
  );

  /// Returns the share of scans classified as healthy, or zero with no scans.
  double get healthyRate => totalScans == 0 ? 0 : healthyCount / totalScans;

  /// Summarizes disease, bookmark, resolution, and recency counts for scans.
  factory ScanStats.fromRecords(List<ScanRecord> records, {DateTime? now}) {
    if (records.isEmpty) return ScanStats.empty;
    final currentTime = now ?? DateTime.now();
    final weekAgo = currentTime.subtract(const Duration(days: 7));

    var healthy = 0;
    var diseased = 0;
    var activeIssues = 0;
    var bookmarked = 0;
    var last7Days = 0;
    final diseaseCounts = <String, int>{};

    for (final record in records) {
      final info = DiseaseCatalog.byLabel(record.topLabel);
      if (info.isHealthy) {
        healthy++;
      } else if (!info.isUnknown) {
        diseased++;
        if (!record.isResolved) {
          activeIssues++;
        }
        diseaseCounts[record.topLabel] =
            (diseaseCounts[record.topLabel] ?? 0) + 1;
      }

      if (record.isBookmarked) bookmarked++;
      if (!record.createdAt.isBefore(weekAgo)) last7Days++;
    }

    String? topDisease;
    var maxCount = 0;
    diseaseCounts.forEach((label, count) {
      if (count > maxCount) {
        maxCount = count;
        topDisease = label;
      }
    });

    return ScanStats(
      totalScans: records.length,
      healthyCount: healthy,
      diseasedCount: diseased,
      activeIssueCount: activeIssues,
      bookmarkedCount: bookmarked,
      scansLast7Days: last7Days,
      mostCommonDiseaseLabel: topDisease,
    );
  }
}
