import 'dart:convert';
import 'dart:typed_data';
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

  group('addresses', () {
    const columns =
        'id,label,area_id,street,building,floor,apartment,landmark,lat,lng,'
        'is_default';
    const row = {
      'id': 'd1',
      'label': 'المنزل',
      'area_id': 'a1',
      'street': 'شارع 9',
      'building': '12',
      'floor': '3',
      'apartment': null,
      'landmark': null,
      // PostgreSQL sends a whole number without a decimal point.
      'lat': 30,
      'lng': 31.25,
      'is_default': true,
    };
    const written = {
      'label': 'المنزل',
      'area_id': 'a1',
      'street': 'شارع 9',
      'building': '12',
      'floor': '3',
      'apartment': null,
      'landmark': null,
      'lat': null,
      'lng': null,
    };
    const address = Address(
      areaId: 'a1',
      street: ' شارع 9',
      building: '12 ',
      floor: '3',
      apartment: '',
    );

    test('reads the own ones, the default first', () async {
      final supabase = await signedIn(
        (_) => json([
          row,
          {...row, 'id': 'd2', 'lat': null, 'lng': null, 'is_default': false},
        ]),
      );

      final [first, second] = await SupabaseAddressRepository(supabase.client)
          .getAddresses();

      expectQuery(supabase, 'addresses', {
        'select': columns,
        'user_id': 'eq.$userId',
        'order':
            'is_default.desc.nullslast,created_at.asc.nullslast,'
            'id.asc.nullslast',
      });
      expect(first.label, 'المنزل');
      expect(first.isDefault, isTrue);
      expect(first.address.floor, '3');
      expect(first.address.pin, (lat: 30.0, lng: 31.25));
      expect(second.address.pin, isNull);
    });

    test('adds and changes one, with trimmed texts', () async {
      final supabase = await signedIn(
        (request) => json(request.method == 'PATCH' ? [row] : row),
      );
      final repository = SupabaseAddressRepository(supabase.client);

      await repository.add(label: ' المنزل', address: address);
      await repository.update('d1', label: 'المنزل ', address: address);

      expect(supabase.calls, [
        'POST /rest/v1/addresses',
        'PATCH /rest/v1/addresses',
      ]);
      expect(supabase.requests.last.url.queryParameters['id'], 'eq.d1');
      for (final request in supabase.requests) {
        expect(jsonDecode(request.body), written);
      }
    });

    test('changing one that was deleted is NOT_FOUND', () async {
      final supabase = await signedIn((_) => json(<Object>[]));

      await expectLater(
        SupabaseAddressRepository(supabase.client)
            .update('d1', label: 'المنزل', address: address),
        throwsA(isA<DataFailure>().having((e) => e.code, 'code', 'NOT_FOUND')),
      );
    });

    test('deletes by id', () async {
      final supabase = await signedIn((_) => noContent);

      await SupabaseAddressRepository(supabase.client).delete('d1');

      expectQuery(supabase, 'addresses', {'id': 'eq.d1'}, method: 'DELETE');
    });
  });

  group('requests', () {
    const row = {
      'id': 'r1',
      'customer_id': userId,
      'category_id': 'c1',
      'description': 'حنفية',
      'area_id': 'a1',
      'window_start': '2026-03-01T12:00:00+02:00',
      'window_end': '2026-03-01T14:00:00+02:00',
      'status': 'open',
      'renewal_deadline': null,
      'created_at': '2026-02-28T10:00:00+00:00',
    };

    test('reads the own ones that did not expire', () async {
      final supabase = await signedIn(
        (_) => json([
          row,
          {...row, 'renewal_deadline': '2026-03-02T10:00:00+00:00'},
        ]),
      );

      final [first, second] = await SupabaseRequestRepository(supabase.client)
          .getOwnRequests();

      expectQuery(supabase, 'service_requests', {
        'select':
            'id,customer_id,category_id,description,area_id,window_start,'
            'window_end,status,renewal_deadline,created_at',
        'customer_id': 'eq.$userId',
        'status': 'neq.expired',
        'order': 'created_at.desc.nullslast,id.desc.nullslast',
      });
      expect(first.status, RequestStatus.open);
      expect(first.windowStart, DateTime.utc(2026, 3, 1, 10));
      expect(first.windowEnd, DateTime.utc(2026, 3, 1, 12));
      expect(first.renewalDeadline, isNull);
      expect(second.renewalDeadline, DateTime.utc(2026, 3, 2, 10));
    });

    test('parses the details', () async {
      final supabase = await signedIn(
        (_) => json({
          ...row,
          'customer_name': 'منى',
          'address': {
            'area_id': 'a1',
            'street': 'شارع 9',
            'building': '12',
            'floor': null,
            'apartment': null,
            'landmark': 'أمام المدرسة',
            'lat': 29.96,
            'lng': 31.25,
          },
          'media_paths': ['$userId/one.jpg'],
        }),
      );

      final details = await SupabaseRequestRepository(supabase.client)
          .getRequest('r1');

      expect(details.request.id, 'r1');
      expect(details.customerName, 'منى');
      expect(details.address.landmark, 'أمام المدرسة');
      expect(details.address.pin, (lat: 29.96, lng: 31.25));
      expect(details.mediaPaths, ['$userId/one.jpg']);
    });

    test('parses the ones available to a provider', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            'request_id': 'r1',
            'customer_name': 'منى',
            'category_id': 'c1',
            'area_id': 'a1',
            'description': 'حنفية',
            'window_start': row['window_start'],
            'window_end': row['window_end'],
            'created_at': row['created_at'],
            'has_my_offer': true,
          },
        ]),
      );

      final request = (await SupabaseRequestRepository(
        supabase.client,
      ).getAvailableRequests()).single;

      expect(request.id, 'r1');
      expect(request.customerName, 'منى');
      expect(request.windowEnd, DateTime.utc(2026, 3, 1, 12));
      expect(request.hasMyOffer, isTrue);
    });

    test('makes links to images, and leaves out a missing one', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            'path': 'u/one.jpg',
            'signedURL': '/object/sign/request-media/u/one.jpg?token=t',
            'error': null,
          },
          {'path': 'u/two.jpg', 'signedURL': null, 'error': 'Not found'},
        ]),
      );
      final repository = SupabaseRequestRepository(supabase.client);

      expect(await repository.getMediaUrls([]), isEmpty);
      expect(supabase.requests, isEmpty);

      final urls = await repository.getMediaUrls(['u/one.jpg', 'u/two.jpg']);
      expect(supabase.calls, ['POST /storage/v1/object/sign/request-media']);
      expect(urls, [
        'https://example.supabase.co/storage/v1/object/sign/request-media/'
            'u/one.jpg?token=t',
      ]);
    });

    test('checks every image before it uploads one', () async {
      final supabase = await signedIn((_) => json('r1'));

      await expectLater(
        SupabaseRequestRepository(supabase.client).create(
          categoryId: 'c1',
          description: 'حنفية',
          address: const Address(areaId: 'a1', street: 's', building: '1'),
          windowStart: DateTime.utc(2026, 3, 1, 10),
          windowEnd: DateTime.utc(2026, 3, 1, 12),
          images: [
            jpeg,
            Uint8List.fromList([1, 2, 3, 4]),
          ],
        ),
        throwsA(
          isA<DataFailure>().having((e) => e.code, 'code', 'INVALID_INPUT'),
        ),
      );
      expect(supabase.requests, isEmpty);
    });
  });

  const terms = {
    'price_piasters': 50000,
    'arrival_at': '2026-03-01T12:00:00+02:00',
    'deposit_piasters': 10000,
    'created_at': '2026-02-28T10:00:00+00:00',
  };

  group('offers', () {
    test('parses the received ones', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            ...terms,
            'offer_id': 'o1',
            'provider_id': 'p1',
            'provider_name': 'كريم',
            // PostgreSQL sends a whole number without a decimal point.
            'rating': 4,
            'reviews_count': 2,
            'completed_count': 3,
            'is_new': false,
            'cancellation_fee_piasters': 5000,
            'status': 'active',
          },
        ]),
      );

      final offer = (await SupabaseOfferRepository(
        supabase.client,
      ).getReceivedOffers('r1')).single;

      expect(offer.id, 'o1');
      expect(offer.providerId, 'p1');
      expect(offer.providerName, 'كريم');
      expect(offer.rating, 4.0);
      expect(offer.reviewsCount, 2);
      expect(offer.completedCount, 3);
      expect(offer.isNew, isFalse);
      expect(offer.terms.pricePiasters, 50000);
      expect(offer.terms.arrivalAt, DateTime.utc(2026, 3, 1, 10));
      expect(offer.terms.depositPiasters, 10000);
      expect(offer.cancellationFeePiasters, 5000);
      expect(offer.status, OfferStatus.active);
    });

    test('reads the ones of the signed-in provider', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            ...terms,
            'id': 'o1',
            'request_id': 'r1',
            'category_id': 'c1',
            'area_id': 'a1',
            'cancellation_fee_piasters': 0,
            'status': 'closed',
          },
        ]),
      );

      final offer = (await SupabaseOfferRepository(
        supabase.client,
      ).getOwnOffers()).single;

      expectQuery(supabase, 'offers', {
        'select':
            'id,request_id,category_id,area_id,price_piasters,arrival_at,'
            'deposit_piasters,cancellation_fee_piasters,status,created_at',
        'provider_id': 'eq.$userId',
        'order': 'created_at.desc.nullslast,id.desc.nullslast',
      });
      expect(offer.id, 'o1');
      expect(offer.requestId, 'r1');
      expect(offer.categoryId, 'c1');
      expect(offer.areaId, 'a1');
      expect(offer.status, OfferStatus.closed);
    });
  });

  group('negotiations', () {
    const columns =
        'id,request_id,offer_id,provider_id,customer_name,provider_name,'
        'status,offers(cancellation_fee_piasters),'
        'proposals(version,author_id,price_piasters,arrival_at,'
        'deposit_piasters,created_at)';
    const row = {
      'id': 'n1',
      'request_id': 'r1',
      'offer_id': 'o1',
      'provider_id': 'p1',
      'customer_name': 'منى',
      'provider_name': 'كريم',
      'status': 'agreed',
      'offers': {'cancellation_fee_piasters': 5000},
      // In no particular order.
      'proposals': [
        {...terms, 'version': 2, 'author_id': userId},
        {...terms, 'version': 1, 'author_id': 'p1'},
      ],
    };

    test('reads one with its proposals in order', () async {
      final supabase = await signedIn((_) => json([row]));

      final negotiation = await SupabaseNegotiationRepository(supabase.client)
          .getNegotiation('n1');

      expectQuery(supabase, 'negotiations', {'select': columns, 'id': 'eq.n1'});
      expect(negotiation.customerName, 'منى');
      expect(negotiation.providerName, 'كريم');
      expect(negotiation.status, NegotiationStatus.agreed);
      expect(negotiation.isOpen, isTrue);
      expect(negotiation.cancellationFeePiasters, 5000);
      expect(
        [for (final item in negotiation.proposals) (item.version, item.isMine)],
        [(1, false), (2, true)],
      );
      expect(negotiation.latest.version, 2);
      expect(negotiation.latest.terms.arrivalAt, DateTime.utc(2026, 3, 1, 10));
    });

    test('one that cannot be read is NOT_FOUND', () async {
      final supabase = await signedIn((_) => json(<Object>[]));

      await expectLater(
        SupabaseNegotiationRepository(supabase.client).getNegotiation('n1'),
        throwsA(isA<DataFailure>().having((e) => e.code, 'code', 'NOT_FOUND')),
      );
    });

    test('finds the open one of a request, or none', () async {
      final supabase = await signedIn((_) => json([row]));
      final repository = SupabaseNegotiationRepository(supabase.client);

      expect((await repository.getOpenForRequest('r1'))?.id, 'n1');
      expectQuery(supabase, 'negotiations', {
        'select': columns,
        'status': 'in.("active","agreed")',
        'request_id': 'eq.r1',
      });

      supabase.answer = (_) => json(<Object>[]);
      expect(await repository.getOpenForRequest('r1'), isNull);
    });

    test('reads the open ones where the user is the provider', () async {
      final supabase = await signedIn((_) => json([row]));

      final negotiations = await SupabaseNegotiationRepository(supabase.client)
          .getOpenAsProvider();

      expectQuery(supabase, 'negotiations', {
        'select': columns,
        'status': 'in.("active","agreed")',
        'provider_id': 'eq.$userId',
        'order': 'created_at.desc.nullslast,id.desc.nullslast',
      });
      expect(negotiations.single.id, 'n1');
    });
  });

  group('bookings', () {
    const columns =
        'id,request_id,negotiation_id,category_id,area_id,provider_id,'
        'customer_name,provider_name,price_piasters,appointment_at,'
        'deposit_piasters,cancellation_fee_piasters,payment_method,status,'
        'completion_requested_at,customer_said_done,cancelled_by,'
        'cancel_reason';
    const row = {
      'id': 'b1',
      'request_id': 'r1',
      'negotiation_id': 'n1',
      'category_id': 'c1',
      'area_id': 'a1',
      'provider_id': 'p1',
      'customer_name': 'منى',
      'provider_name': 'كريم',
      'price_piasters': 50000,
      'appointment_at': '2026-03-01T12:00:00+02:00',
      'deposit_piasters': 10000,
      'cancellation_fee_piasters': 5000,
      'payment_method': 'instapay',
      'status': 'awaiting_confirmation',
      'completion_requested_at': '2026-03-01T14:00:00+02:00',
      'customer_said_done': false,
      'cancelled_by': null,
      'cancel_reason': null,
    };

    test('reads one', () async {
      final supabase = await signedIn((_) => json([row]));

      final booking = await SupabaseBookingRepository(supabase.client)
          .getBooking('b1');

      expectQuery(supabase, 'bookings', {'select': columns, 'id': 'eq.b1'});
      expect(booking.negotiationId, 'n1');
      expect(booking.providerName, 'كريم');
      expect(booking.terms.pricePiasters, 50000);
      expect(booking.terms.arrivalAt, DateTime.utc(2026, 3, 1, 10));
      expect(booking.terms.depositPiasters, 10000);
      expect(booking.cancellationFeePiasters, 5000);
      expect(booking.paymentMethod, PaymentMethod.instapay);
      expect(booking.status, BookingStatus.awaitingConfirmation);
      expect(booking.completionRequestedAt, DateTime.utc(2026, 3, 1, 12));
      expect(booking.customerSaidDone, isFalse);
      expect(booking.cancelledBy, isNull);
      expect(booking.isEnded, isFalse);
    });

    test('finds the last one of a request, or none', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            ...row,
            'status': 'cancelled',
            'cancelled_by': 'provider',
            'cancel_reason': 'customer_absent',
          },
        ]),
      );
      final repository = SupabaseBookingRepository(supabase.client);

      final booking = await repository.getLatestForRequest('r1');

      expectQuery(supabase, 'bookings', {
        'select': columns,
        'request_id': 'eq.r1',
        'order': 'created_at.desc.nullslast',
        'limit': '1',
      });
      expect(booking!.status, BookingStatus.cancelled);
      expect(booking.cancelledBy, BookingSide.provider);
      expect(booking.cancelReason, ProviderCancelReason.customerAbsent.code);
      expect(booking.isEnded, isTrue);

      supabase.answer = (_) => json(<Object>[]);
      expect(await repository.getLatestForRequest('r1'), isNull);
    });

    test('reads the waiting times', () async {
      final supabase = await signedIn(
        (_) => json([
          {'key': 'absent_wait_minutes', 'value': 15},
          {'key': 'completion_timeout_minutes', 'value': 60},
          {'key': 'arrival_code_ttl_seconds', 'value': 120},
        ]),
      );

      final rules = await SupabaseBookingRepository(supabase.client).getRules();

      expectQuery(supabase, 'settings', {
        'select': 'key,value',
        'key':
            'in.("completion_timeout_minutes","absent_wait_minutes",'
            '"arrival_code_ttl_seconds")',
      });
      expect(rules.completionTimeout, const Duration(hours: 1));
      expect(rules.absentWait, const Duration(minutes: 15));
      expect(rules.arrivalCodeLifetime, const Duration(minutes: 2));
    });

    test('one that cannot be read is NOT_FOUND', () async {
      final supabase = await signedIn((_) => json(<Object>[]));

      await expectLater(
        SupabaseBookingRepository(supabase.client).getBooking('b1'),
        throwsA(isA<DataFailure>().having((e) => e.code, 'code', 'NOT_FOUND')),
      );
    });

    test('reads the ones where the user is the provider', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            ...row,
            'status': 'confirmed',
            'completion_requested_at': null,
            'customer_said_done': null,
          },
        ]),
      );

      final booking = (await SupabaseBookingRepository(
        supabase.client,
      ).getOwnAsProvider()).single;

      expectQuery(supabase, 'bookings', {
        'select': columns,
        'provider_id': 'eq.$userId',
        'order': 'appointment_at.desc.nullslast,id.desc.nullslast',
      });
      expect(booking.completionRequestedAt, isNull);
      expect(booking.customerSaidDone, isNull);
    });

    test('parses an arrival code', () async {
      final supabase = await signedIn(
        (_) => json({
          'code': '00123456',
          'expires_at': '2026-03-01T12:02:00+02:00',
        }),
      );

      final code = await SupabaseBookingRepository(supabase.client)
          .issueArrivalCode('b1');

      expect(code.code, '00123456');
      expect(code.expiresAt, DateTime.utc(2026, 3, 1, 10, 2));
    });

    test('a code that the server refuses is a failure', () async {
      final supabase = await signedIn(
        (_) => json({'ok': false, 'error': 'CODE_EXPIRED'}),
      );
      final repository = SupabaseBookingRepository(supabase.client);

      await expectLater(
        repository.confirmArrival('b1', '123'),
        throwsA(
          isA<DataFailure>().having((e) => e.code, 'code', 'CODE_EXPIRED'),
        ),
      );
      supabase.answer = (_) => json({'ok': true, 'error': null});
      await repository.confirmArrival('b1', '123');
    });
  });

  group('chat', () {
    test('reads the last messages', () async {
      final supabase = await signedIn(
        (_) => json([
          {
            'id': 'm2',
            'sender_id': userId,
            'body': null,
            'image_path': '$userId/one.jpg',
            'created_at': '2026-03-01T12:01:00+02:00',
          },
          {
            'id': 'm1',
            'sender_id': 'p1',
            'body': 'أهلًا',
            'image_path': null,
            'created_at': '2026-03-01T12:00:00+02:00',
          },
        ]),
      );

      final [last, first] = await SupabaseChatRepository(supabase.client)
          .getMessages('n1', limit: 50);

      expectQuery(supabase, 'chat_messages', {
        'select': 'id,sender_id,body,image_path,created_at',
        'negotiation_id': 'eq.n1',
        'order': 'created_at.desc.nullslast,id.desc.nullslast',
        'limit': '50',
      });
      expect(
        (last.isMine, last.body, last.imagePath),
        (true, null, '$userId/one.jpg'),
      );
      expect(
        (first.isMine, first.body, first.imagePath),
        (false, 'أهلًا', null),
      );
      expect(first.createdAt, DateTime.utc(2026, 3, 1, 10));
    });

    test('makes a link to an image', () async {
      final supabase = await signedIn(
        (_) => json({'signedURL': '/object/sign/chat-media/u/one.jpg?token=t'}),
      );

      expect(
        await SupabaseChatRepository(supabase.client).getImageUrl('u/one.jpg'),
        'https://example.supabase.co/storage/v1/object/sign/chat-media/'
        'u/one.jpg?token=t',
      );
    });
  });

  test('parses the wallet', () async {
    final supabase = await signedIn(
      (_) => json({
        'debt_piasters': 5000,
        'limit_piasters': 5000,
        'is_blocked': true,
      }),
    );

    final wallet = await SupabaseWalletRepository(supabase.client).getWallet();

    expect((wallet.debtPiasters, wallet.limitPiasters), (5000, 5000));
    expect(wallet.isBlocked, isTrue);
  });

  test('reads the own changes of the debt', () async {
    final supabase = await signedIn(
      (_) => json([
        {
          'id': 'e1',
          'kind': 'settlement',
          'amount_piasters': -5000,
          'created_at': '2026-03-01T12:00:00+02:00',
        },
      ]),
    );

    final entry = (await SupabaseWalletRepository(
      supabase.client,
    ).getEntries()).single;

    expectQuery(supabase, 'commission_entries', {
      'select': 'id,kind,amount_piasters,created_at',
      'provider_id': 'eq.$userId',
      'order': 'created_at.desc.nullslast,id.desc.nullslast',
    });
    expect(entry.kind, WalletEntryKind.settlement);
    expect(entry.amountPiasters, -5000);
    expect(entry.createdAt, DateTime.utc(2026, 3, 1, 10));
  });

  group('reviews', () {
    const columns =
        'id,booking_id,provider_id,overall,quality,punctuality,'
        'professionalism,comment,reply,created_at';
    const row = {
      'id': 'v1',
      'booking_id': 'b1',
      'provider_id': 'p1',
      'overall': 4,
      'quality': 5,
      'punctuality': 3,
      'professionalism': 1,
      'comment': 'ممتاز',
      'reply': null,
      'created_at': '2026-03-01T12:00:00+02:00',
    };

    test('reads the ones of a provider', () async {
      final supabase = await signedIn((_) => json([row]));

      final review = (await SupabaseReviewRepository(
        supabase.client,
      ).getForProvider('p1')).single;

      expectQuery(supabase, 'reviews', {
        'select': columns,
        'provider_id': 'eq.p1',
        'order': 'created_at.desc.nullslast,id.desc.nullslast',
      });
      expect(review.id, 'v1');
      final ReviewRatings(:overall, :quality, :punctuality, :professionalism) =
          review.ratings;
      expect((overall, quality, punctuality, professionalism), (4, 5, 3, 1));
      expect((review.comment, review.reply), ('ممتاز', null));
      expect(review.createdAt, DateTime.utc(2026, 3, 1, 10));
    });

    test('finds the one of a booking, or none', () async {
      final supabase = await signedIn((_) => json([row]));
      final repository = SupabaseReviewRepository(supabase.client);

      expect((await repository.getForBooking('b1'))?.bookingId, 'b1');
      expectQuery(supabase, 'reviews', {
        'select': columns,
        'booking_id': 'eq.b1',
      });

      supabase.answer = (_) => json(<Object>[]);
      expect(await repository.getForBooking('b1'), isNull);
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
