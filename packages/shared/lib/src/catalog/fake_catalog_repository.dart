import '../data/fake_requests.dart';
import 'catalog_item.dart';
import 'catalog_repository.dart';

/// An in-memory [CatalogRepository] for tests.
class FakeCatalogRepository with FakeRequests implements CatalogRepository {
  FakeCatalogRepository({this.categories = const [], this.areas = const []});

  List<ServiceCategory> categories;
  List<ServiceArea> areas;

  @override
  Future<List<ServiceCategory>> getCategories() async {
    await request();
    return categories;
  }

  @override
  Future<List<ServiceArea>> getAreas() async {
    await request();
    return areas;
  }
}
