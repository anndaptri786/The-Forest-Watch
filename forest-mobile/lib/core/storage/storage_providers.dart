import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'token_storage.dart';

/// Akses aman token JWT.
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
