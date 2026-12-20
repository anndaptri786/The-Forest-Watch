/// Status sinkronisasi sebuah laporan (mendukung F-07/F-08).
enum SyncStatus {
  draft,
  pending,
  syncing,
  synced,
  failed;

  /// Label Bahasa Indonesia untuk UI.
  String get label => switch (this) {
        SyncStatus.draft => 'Draf',
        SyncStatus.pending => 'Menunggu sinkronisasi',
        SyncStatus.syncing => 'Mengirim...',
        SyncStatus.synced => 'Tersinkron',
        SyncStatus.failed => 'Gagal terkirim',
      };
}
