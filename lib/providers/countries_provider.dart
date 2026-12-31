import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../models/country.dart';

part 'countries_provider.g.dart';

/// The countries stations can be filtered by. Empty if they cannot be fetched,
/// which the repository already covers, so there is nothing to retry.
@Riverpod(retry: _never)
Future<List<Country>> countries(Ref ref) =>
    ref.watch(stationRepositoryProvider).getCountries();

Duration? _never(int retryCount, Object error) => null;
