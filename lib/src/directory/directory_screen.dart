import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../home/categories.dart';
import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import '../widgets/refreshable_list.dart';
import 'directory_providers.dart';
import 'provider_reputation.dart';

/// Service providers, only to look at: a booking always starts from a request.
class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key});

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  /// Null shows all.
  String? _categoryId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = directoryProvider(_categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.directoryTitle)),
      body: SafeArea(
        child: Column(
          children: [
            _CategoryFilter(
              selectedId: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            Expanded(
              child: AsyncView(
                value: ref.watch(provider),
                onRetry: () => ref
                  ..invalidate(categoriesProvider)
                  ..invalidate(provider),
                builder: (providers) => RefreshableList(
                  onRefresh: () => ref.refresh(provider.future),
                  empty: EmptyView(
                    icon: Icons.engineering_outlined,
                    title: l10n.directoryEmpty,
                    message: l10n.directoryEmptyHint,
                  ),
                  children: [
                    for (final item in providers)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          bottom: AppSpacing.md,
                        ),
                        child: _ProviderCard(provider: item),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilter extends ConsumerWidget {
  const _CategoryFilter({required this.selectedId, required this.onChanged});

  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    Widget chip(String? id, String label) => ChoiceChip(
      label: Text(label),
      selected: id == selectedId,
      onSelected: (_) => onChanged(id),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          chip(null, context.l10n.directoryAll),
          for (final category in sortedByName(categories, locale))
            chip(category.id, category.nameIn(locale)),
        ],
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({required this.provider});

  final ProviderSummary provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    return AppCard(
      onTap: () => context.push(AppRoutes.provider(provider.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(provider.fullName, style: theme.textTheme.titleMedium),
          Text(
            sortedByName(provider.categories, locale)
                .map((item) => item.nameIn(locale))
                .join(context.l10n.listSeparator),
            style: TextStyle(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(provider.bio, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ProviderReputation(provider: provider),
          ),
        ],
      ),
    );
  }
}
