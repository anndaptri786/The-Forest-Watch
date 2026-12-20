import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../domain/account.dart';
import 'accounts_api.dart';

final accountsApiProvider = Provider<AccountsApi>(
  (ref) => AccountsApi(ref.watch(dioProvider)),
);

/// Semua akun (pending, aktif, nonaktif) — hanya untuk admin.
final accountsListProvider = FutureProvider<List<AccountRecord>>((ref) {
  return ref.watch(accountsApiProvider).list();
});

/// Jumlah pendaftar yang menunggu persetujuan admin.
final pendingAccountsCountProvider = Provider<int>((ref) {
  return ref
          .watch(accountsListProvider)
          .value
          ?.where((account) => account.isPending)
          .length ??
      0;
});
