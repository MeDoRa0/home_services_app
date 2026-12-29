import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

final categoriesProvider = FutureProvider.autoDispose<List<ServiceCategory>>(
  (ref) => ref.watch(catalogRepositoryProvider).getCategories(),
  // The error view has its own retry button.
  retry: (_, _) => null,
);

/// The picture for `ServiceCategory.icon`. A name this version does not know
/// gets a general one.
IconData categoryIcon(String name) => switch (name) {
  'plumbing' => Icons.plumbing,
  'electrical' => Icons.electrical_services,
  'painting' => Icons.format_paint,
  'cleaning' => Icons.cleaning_services,
  'carpentry' => Icons.carpenter,
  'air_conditioning' => Icons.ac_unit,
  'appliances' => Icons.kitchen,
  _ => Icons.home_repair_service,
};
