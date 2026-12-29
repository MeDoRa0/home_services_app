import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import 'catalog_item.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => SupabaseCatalogRepository(Supabase.instance.client),
);

/// The active categories and areas, in no particular order: use [sortedByName]
/// for the current language. Methods throw only `DataFailure`.
abstract interface class CatalogRepository {
  Future<List<ServiceCategory>> getCategories();

  Future<List<ServiceArea>> getAreas();
}

class SupabaseCatalogRepository implements CatalogRepository {
  const SupabaseCatalogRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ServiceCategory>> getCategories() => guardRequest(() async {
    final rows = await _client
        .from('categories')
        .select('id, name_ar, name_en, icon')
        .eq('is_active', true);
    return rows.map(ServiceCategory.fromJson).toList();
  });

  @override
  Future<List<ServiceArea>> getAreas() => guardRequest(() async {
    final rows = await _client
        .from('areas')
        .select('id, name_ar, name_en')
        .eq('is_active', true);
    return rows.map(ServiceArea.fromJson).toList();
  });
}
