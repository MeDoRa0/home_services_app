import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../profile/own_profile.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import 'categories.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final name = ref.watch(ownProfileProvider).value?.fullName ?? '';
    void retry() => ref.invalidate(categoriesProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
          children: [
            Text(
              l10n.homeGreeting(name),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.homePrompt),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.requestService,
              icon: Icons.add,
              onPressed: () => context.push(AppRoutes.newRequest),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.directoryTitle,
              icon: Icons.engineering_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push(AppRoutes.directory),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(l10n.categoriesTitle, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            AsyncView(
              value: ref.watch(categoriesProvider),
              onRetry: retry,
              builder: (categories) => categories.isEmpty
                  ? EmptyView(
                      icon: Icons.home_repair_service_outlined,
                      title: l10n.categoriesEmpty,
                      actionLabel: SharedLocalizations.of(context).retry,
                      onAction: retry,
                    )
                  : _CategoryGrid(categories: categories),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories});

  final List<ServiceCategory> categories;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        // The icon and the spacing, then two lines of text at the user's size.
        mainAxisExtent: 72 + MediaQuery.textScalerOf(context).scale(44),
      ),
      children: [
        for (final category in sortedByName(categories, locale))
          _CategoryTile(category: category),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final ServiceCategory category;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
      onTap: () => context.push(AppRoutes.newRequestIn(category.id)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            categoryIcon(category.icon),
            size: 32,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            category.nameIn(Localizations.localeOf(context)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
