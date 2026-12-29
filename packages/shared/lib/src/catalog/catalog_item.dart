import 'dart:ui';

/// A category or an area with its name in both languages.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  CatalogItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      nameAr = json['name_ar'] as String,
      nameEn = json['name_en'] as String;

  final String id;
  final String nameAr;
  final String nameEn;

  String nameIn(Locale locale) => locale.languageCode == 'ar' ? nameAr : nameEn;
}

class ServiceCategory extends CatalogItem {
  const ServiceCategory({
    required super.id,
    required super.nameAr,
    required super.nameEn,
    required this.icon,
  });

  ServiceCategory.fromJson(super.json)
    : icon = json['icon'] as String,
      super.fromJson();

  /// The name of the icon. The app chooses the picture for it.
  final String icon;
}

class ServiceArea extends CatalogItem {
  const ServiceArea({
    required super.id,
    required super.nameAr,
    required super.nameEn,
  });

  ServiceArea.fromJson(super.json) : super.fromJson();
}

/// [items] in the alphabetical order of their names in [locale].
List<T> sortedByName<T extends CatalogItem>(Iterable<T> items, Locale locale) =>
    items.toList()..sort(
      (a, b) => a
          .nameIn(locale)
          .toLowerCase()
          .compareTo(b.nameIn(locale).toLowerCase()),
    );
