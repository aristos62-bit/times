/// Provider του προσχεδίου καλαθιού (#5 · 02-01-2027).
///
/// NON-autoDispose singleton — ζει όσο η εφαρμογή, πάνω στο προφορτωμένο
/// `sharedPreferencesProvider` (ίδιο pattern με `settingsRepositoryProvider`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/cart_draft_repository.dart';
import '../repositories/cart_draft_repository_impl.dart';
import 'settings_providers.dart';

final cartDraftRepositoryProvider = Provider<CartDraftRepository>(
  (ref) => CartDraftRepositoryImpl(ref.watch(sharedPreferencesProvider)),
);
