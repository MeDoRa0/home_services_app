import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

import 'helpers/mock_supabase.dart';

const _plumbing = {'id': 'c1', 'name_ar': 'سباكة', 'name_en': 'Plumbing'};
const _maadi = {'id': 'a1', 'name_ar': 'المعادي', 'name_en': 'Maadi'};

const _provider = {
  'provider_id': 'p1',
  'full_name': 'كريم',
  'bio': 'سباك',
  'categories': [_plumbing],
  'rating': null,
  'reviews_count': 0,
  'completed_count': 0,
  'is_new': true,
};

Map<String, Object?> _notification(
  String type, {
  String? readAt,
  Map<String, Object?> data = const {},
}) => {
  'id': 'n1',
  'audience': 'provider',
  'type': type,
  'data': data,
  'read_at': readAt,
  'created_at': '2026-03-01T12:00:00.123456+02:00',
};

void main() {
  /// The path and query of the only request.
  void expectQuery(
    MockSupabase supabase,
    String table,
    Map<String, String> query, {
    String method = 'GET',
  }) {
    expect(supabase.calls, ['$method /rest/v1/$table']);
    expect(supabase.requests.single.url.queryParameters, query);
  }

  group('profile', () {
    const query = {'select': 'id,full_name,phone,is_admin', 'id': 'eq.$userId'};

    test('reads the own row', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            'id': userId,
            'full_name': 'منى',
            'phone': '201012345678',
            'is_admin': false,
          },
        ]),
      );

      final profile = await SupabaseProfileRepository(supabase.client)
          .getOwnProfile();

      expectQuery(supabase, 'profiles', query);
      expect(profile!.id, userId);
      expect(profile.fullName, 'منى');
      expect(profile.phone, '201012345678');
      expect(profile.isAdmin, isFalse);
    });

    test('is null before the name is saved', () async {
      final supabase = await signedIn((_) => json(<Object>[]));

      expect(
        await SupabaseProfileRepository(supabase.client).getOwnProfile(),
        isNull,
      );
    });
  });

  group('catalog', () {
    test('reads active categories', () async {
      final supabase = await signedIn(
        (_) => json([
          {..._plumbing, 'icon': 'plumbing'},
        ]),
      );

      final categories = await SupabaseCatalogRepository(supabase.client)
          .getCategories();

      expectQuery(supabase, 'categories', {
        'select': 'id,name_ar,name_en,icon',
        'is_active': 'eq.true',
      });
      expect(categories.single.id, 'c1');
      expect(categories.single.icon, 'plumbing');
      expect(categories.single.nameIn(const Locale('ar')), 'سباكة');
      expect(categories.single.nameIn(const Locale('en')), 'Plumbing');
    });

    test('reads active areas', () async {
      final supabase = await signedIn((_) => json([_maadi]));

      final areas = await SupabaseCatalogRepository(supabase.client).getAreas();

      expectQuery(supabase, 'areas', {
        'select': 'id,name_ar,name_en',
        'is_active': 'eq.true',
      });
      expect(areas.single.nameEn, 'Maadi');
    });

    test('sorts by the name in the given language', () {
      const items = [
        ServiceArea(id: '1', nameAr: 'ب', nameEn: 'cairo'),
        ServiceArea(id: '2', nameAr: 'ت', nameEn: 'Agouza'),
        ServiceArea(id: '3', nameAr: 'أ', nameEn: 'Boulaq'),
      ];
      List<String> ids(String language) => [
        for (final item in sortedByName(items, Locale(language))) item.id,
      ];

      expect(ids('ar'), ['3', '1', '2']);
      expect(ids('en'), ['2', '3', '1']);
    });
  });

  group('provider account', () {
    test('reads the own registration', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            'id': userId,
            'bio': 'سباك',
            'status': 'rejected',
            'rejection_reason': 'الصورة غير واضحة',
            'provider_categories': [
              {'category_id': 'c1'},
              {'category_id': 'c2'},
            ],
            'provider_areas': [
              {'area_id': 'a1'},
            ],
          },
        ]),
      );

      final profile = await SupabaseProviderAccountRepository(supabase.client)
          .getOwnProfile();

      expectQuery(supabase, 'provider_profiles', {
        'select':
            'id,bio,status,rejection_reason,'
            'provider_categories(category_id),provider_areas(area_id)',
        'id': 'eq.$userId',
      });
      expect(profile!.id, userId);
      expect(profile.bio, 'سباك');
      expect(profile.status, ProviderStatus.rejected);
      expect(profile.rejectionReason, 'الصورة غير واضحة');
      expect(profile.categoryIds, ['c1', 'c2']);
      expect(profile.areaIds, ['a1']);
    });

    test('is null before registration', () async {
      final supabase = await signedIn((_) => json(<Object>[]));

      expect(
        await SupabaseProviderAccountRepository(supabase.client)
            .getOwnProfile(),
        isNull,
      );
    });

    test('reads the own portfolio, oldest first', () async {
      final supabase = await signedIn(
        (_) => json([
          {'id': 'i1', 'path': '$userId/one.jpg'},
        ]),
      );

      final images = await SupabaseProviderAccountRepository(supabase.client)
          .getPortfolio();

      expectQuery(supabase, 'portfolio_images', {
        'select': 'id,path',
        'provider_id': 'eq.$userId',
        'order': 'created_at.asc.nullslast,id.asc.nullslast',
      });
      expect(images.single.id, 'i1');
      expect(images.single.path, '$userId/one.jpg');
    });

    test('reads the portfolio limit', () async {
      final supabase = await signedIn((_) => json({'value': 6}));

      final limit = await SupabaseProviderAccountRepository(supabase.client)
          .getPortfolioLimit();

      expectQuery(supabase, 'settings', {
        'select': 'value',
        'key': 'eq.max_portfolio_images',
      });
      expect(limit, 6);
    });
  });

  group('provider directory', () {
    test('parses a new provider without a rating', () async {
      final supabase = await signedIn((_) => json([_provider]));

      final provider = (await SupabaseProviderDirectoryRepository(
        supabase.client,
      ).listProviders()).single;

      expect(provider.id, 'p1');
      expect(provider.fullName, 'كريم');
      expect(provider.bio, 'سباك');
      expect(provider.categories.single.nameEn, 'Plumbing');
      expect(provider.rating, isNull);
      expect(provider.reviewsCount, 0);
      expect(provider.completedCount, 0);
      expect(provider.isNew, isTrue);
    });

    test('parses an empty list', () async {
      final supabase = await signedIn((_) => json(<Object>[]));

      expect(
        await SupabaseProviderDirectoryRepository(supabase.client)
            .listProviders(),
        isEmpty,
      );
    });

    test('parses public details', () async {
      final supabase = await signedIn(
        (_) => json({
          ..._provider,
          // PostgreSQL sends a whole number without a decimal point.
          'rating': 4,
          'areas': [_maadi],
          'portfolio': [
            {'id': 'i1', 'path': 'p1/one.jpg'},
          ],
        }),
      );
      final repository = SupabaseProviderDirectoryRepository(supabase.client);

      final provider = await repository.getProvider('p1');

      expect(provider.fullName, 'كريم');
      expect(provider.rating, 4.0);
      expect(provider.areas.single.nameAr, 'المعادي');
      expect(
        repository.imageUrl(provider.portfolio.single),
        'https://example.supabase.co/storage/v1/object/public/portfolio/'
        'p1/one.jpg',
      );
    });
  });

  group('notifications', () {
    const firstPage = {
      'select': 'id,audience,type,data,read_at,created_at',
      'user_id': 'eq.$userId',
      'audience': 'eq.provider',
      'order': 'created_at.desc.nullslast,id.desc.nullslast',
      'limit': '20',
    };

    test('reads a page, and the next one after its last item', () async {
      final supabase = await signedIn(
        (_) => json([
          _notification('review_received', data: {'booking_id': 'b1'}),
        ]),
      );
      final repository = SupabaseNotificationRepository(supabase.client);

      final item = (await repository.getPage(NotificationAudience.provider))
          .single;

      expectQuery(supabase, 'notifications', firstPage);
      expect(item.id, 'n1');
      expect(item.audience, NotificationAudience.provider);
      expect(item.type, NotificationType.reviewReceived);
      expect(item.data, {'booking_id': 'b1'});
      expect(item.isRead, isFalse);
      expect(item.createdAt, DateTime.utc(2026, 3, 1, 10, 0, 0, 123, 456));

      supabase.requests.clear();
      await repository.getPage(NotificationAudience.provider, last: item);

      const time = '"2026-03-01T10:00:00.123456Z"';
      expectQuery(supabase, 'notifications', {
        ...firstPage,
        'or': '(created_at.lt.$time,and(created_at.eq.$time,id.lt.n1))',
      });
    });

    test('keeps a notification of an unknown type', () async {
      final supabase = await signedIn(
        (_) => json([
          _notification('added_next_year', readAt: '2026-03-02T10:00:00+00:00'),
        ]),
      );

      final item = (await SupabaseNotificationRepository(
        supabase.client,
      ).getPage(NotificationAudience.provider)).single;

      expect(item.type, NotificationType.unknown);
      expect(item.isRead, isTrue);
    });

    test('counts the unread ones', () async {
      final supabase = await signedIn((_) => json(null));
      supabase.answer = (_) => json(null)..headers['content-range'] = '*/3';

      final count = await SupabaseNotificationRepository(supabase.client)
          .getUnreadCount(NotificationAudience.customer);

      expectQuery(supabase, 'notifications', {
        'user_id': 'eq.$userId',
        'audience': 'eq.customer',
        'read_at': 'is.null',
      }, method: 'HEAD');
      expect(supabase.requests.single.headers['Prefer'], 'count=exact');
      expect(count, 3);
    });
  });
}
