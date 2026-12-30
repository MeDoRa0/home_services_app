import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/mock_supabase.dart';

/// All migrations in order. Tests run in `packages/shared`.
String _readMigrations() {
  final files =
      Directory('../../supabase/migrations')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.sql'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return files.map((file) => file.readAsStringSync()).join('\n');
}

void main() {
  final sql = _readMigrations();

  final terms = Terms(
    pricePiasters: 50000,
    arrivalAt: DateTime.utc(2026, 3, 1, 10),
    depositPiasters: 10000,
  );
  const termsParams = {
    'p_price_piasters': 50000,
    'p_arrival_at': '2026-03-01T10:00:00.000Z',
    'p_deposit_piasters': 10000,
  };

  /// Argument names of each public function. A later definition wins.
  final sqlArguments = {
    for (final match in RegExp(
      r'create (?:or replace )?function public\.(\w+)\(([^)]*)\)',
    ).allMatches(sql))
      match[1]!: {
        for (final name in RegExp(r'\bp_\w+').allMatches(match[2]!)) name[0]!,
      },
  };

  final calls =
      <
        String,
        (Future<Object?> Function(SupabaseClient), Map<String, Object?>)
      >{
        'complete_profile': (
          (client) => SupabaseProfileRepository(client).completeProfile('منى'),
          {'p_full_name': 'منى'},
        ),
        'submit_provider_profile': (
          (client) => SupabaseProviderAccountRepository(client).submit(
            fullName: 'كريم',
            bio: 'سباك',
            categoryIds: ['c1'],
            areaIds: ['a1'],
            idFront: jpeg,
            idBack: jpeg,
          ),
          {
            'p_full_name': 'كريم',
            'p_bio': 'سباك',
            'p_category_ids': ['c1'],
            'p_area_ids': ['a1'],
            'p_id_front_path': startsWith('$userId/'),
            'p_id_back_path': startsWith('$userId/'),
          },
        ),
        'update_provider_profile': (
          (client) =>
              SupabaseProviderAccountRepository(client)
                  .update(bio: 'سباك', categoryIds: ['c1'], areaIds: ['a1']),
          {
            'p_bio': 'سباك',
            'p_category_ids': ['c1'],
            'p_area_ids': ['a1'],
          },
        ),
        'add_portfolio_image': (
          (client) =>
              SupabaseProviderAccountRepository(client).addPortfolioImage(jpeg),
          {'p_path': startsWith('$userId/')},
        ),
        'delete_portfolio_image': (
          (client) => SupabaseProviderAccountRepository(client)
              .deletePortfolioImage(
                const PortfolioImage(id: 'i1', path: '$userId/one.jpg'),
              ),
          {'p_id': 'i1'},
        ),
        // The functions have no default values, so null is sent too.
        'list_providers': (
          (client) =>
              SupabaseProviderDirectoryRepository(client)
                  .listProviders(categoryId: 'c1'),
          {'p_category_id': 'c1', 'p_area_id': null},
        ),
        'get_provider_public': (
          (client) =>
              SupabaseProviderDirectoryRepository(client).getProvider('p1'),
          {'p_provider_id': 'p1'},
        ),
        'get_request': (
          (client) => SupabaseRequestRepository(client).getRequest('r1'),
          {'p_request_id': 'r1'},
        ),
        'set_default_address': (
          (client) => SupabaseAddressRepository(client).setDefault('d1'),
          {'p_address_id': 'd1'},
        ),
        'create_request': (
          (client) => SupabaseRequestRepository(client).create(
            categoryId: 'c1',
            description: 'حنفية',
            address: const Address(
              areaId: 'a1',
              street: ' شارع 9 ',
              building: '12',
              floor: ' ',
              pin: (lat: 30, lng: 31.5),
            ),
            windowStart: DateTime.utc(2026, 3, 1, 10),
            windowEnd: DateTime.utc(2026, 3, 1, 12),
            images: [jpeg],
          ),
          {
            'p_category_id': 'c1',
            'p_description': 'حنفية',
            'p_address': {
              'area_id': 'a1',
              'street': 'شارع 9',
              'building': '12',
              'floor': null,
              'apartment': null,
              'landmark': null,
              'lat': 30,
              'lng': 31.5,
            },
            'p_window_start': '2026-03-01T10:00:00.000Z',
            'p_window_end': '2026-03-01T12:00:00.000Z',
            'p_media_paths': [startsWith('$userId/')],
          },
        ),
        'cancel_request': (
          (client) =>
              SupabaseRequestRepository(client)
                  .cancel('r1', CustomerCancelReason.other, note: 'سافرت'),
          {'p_request_id': 'r1', 'p_reason': 'other', 'p_note': 'سافرت'},
        ),
        'reschedule_request': (
          (client) => SupabaseRequestRepository(client).reschedule(
            'r1',
            windowStart: DateTime.utc(2026, 3, 1, 10),
            windowEnd: DateTime.utc(2026, 3, 1, 12),
          ),
          {
            'p_request_id': 'r1',
            'p_window_start': '2026-03-01T10:00:00.000Z',
            'p_window_end': '2026-03-01T12:00:00.000Z',
          },
        ),
        'list_available_requests': (
          (client) => SupabaseRequestRepository(client).getAvailableRequests(),
          {},
        ),
        'mark_notifications_read': (
          (client) =>
              SupabaseNotificationRepository(client)
                  .markAllRead(NotificationAudience.customer),
          {'p_audience': 'customer', 'p_ids': null},
        ),
        'list_offers': (
          (client) => SupabaseOfferRepository(client).getReceivedOffers('r1'),
          {'p_request_id': 'r1'},
        ),
        'submit_offer': (
          (client) =>
              SupabaseOfferRepository(client)
                  .submit('r1', terms, cancellationFeePiasters: 5000),
          {
            'p_request_id': 'r1',
            ...termsParams,
            'p_cancellation_fee_piasters': 5000,
          },
        ),
        'withdraw_offer': (
          (client) => SupabaseOfferRepository(client).withdraw('o1'),
          {'p_offer_id': 'o1'},
        ),
        'start_negotiation': (
          (client) => SupabaseNegotiationRepository(client).start('o1'),
          {'p_offer_id': 'o1'},
        ),
        'propose': (
          (client) =>
              SupabaseNegotiationRepository(client).propose('n1', terms),
          {'p_negotiation_id': 'n1', ...termsParams},
        ),
        'accept_proposal': (
          (client) => SupabaseNegotiationRepository(client).accept('n1', 2),
          {'p_negotiation_id': 'n1', 'p_version': 2},
        ),
        'end_negotiation': (
          (client) => SupabaseNegotiationRepository(client).end('n1'),
          {'p_negotiation_id': 'n1'},
        ),
        'send_message': (
          (client) =>
              SupabaseChatRepository(client)
                  .send('n1', body: 'أهلًا', image: jpeg),
          {
            'p_negotiation_id': 'n1',
            'p_body': 'أهلًا',
            'p_image_path': startsWith('$userId/'),
          },
        ),
        'confirm_booking': (
          (client) => SupabaseBookingRepository(client)
              .confirm('n1', version: 2, paymentMethod: PaymentMethod.instapay),
          {
            'p_negotiation_id': 'n1',
            'p_version': 2,
            'p_payment_method': 'instapay',
          },
        ),
        'issue_arrival_code': (
          (client) => SupabaseBookingRepository(client).issueArrivalCode('b1'),
          {'p_booking_id': 'b1'},
        ),
        'start_trip': (
          (client) => SupabaseBookingRepository(client).startTrip('b1'),
          {'p_booking_id': 'b1'},
        ),
        'confirm_arrival': (
          (client) =>
              SupabaseBookingRepository(client).confirmArrival('b1', '123'),
          {'p_booking_id': 'b1', 'p_code': '123'},
        ),
        'start_work': (
          (client) => SupabaseBookingRepository(client).startWork('b1'),
          {'p_booking_id': 'b1'},
        ),
        'request_completion': (
          (client) => SupabaseBookingRepository(client).requestCompletion('b1'),
          {'p_booking_id': 'b1'},
        ),
        'resume_work': (
          (client) => SupabaseBookingRepository(client).resumeWork('b1'),
          {'p_booking_id': 'b1'},
        ),
        'respond_completion': (
          (client) =>
              SupabaseBookingRepository(client)
                  .answerCompletion('b1', isDone: false),
          {'p_booking_id': 'b1', 'p_done': false},
        ),
        'cancel_booking': (
          (client) => SupabaseBookingRepository(client).cancelAsCustomer(
            'b1',
            CustomerCancelReason.foundFaster,
            note: 'سافرت',
          ),
          {'p_booking_id': 'b1', 'p_reason': 'found_faster', 'p_note': 'سافرت'},
        ),
        'submit_review': (
          (client) => SupabaseReviewRepository(client).submit(
            'b1',
            const ReviewRatings(
              overall: 4,
              quality: 5,
              punctuality: 3,
              professionalism: 1,
            ),
            comment: 'ممتاز',
          ),
          {
            'p_booking_id': 'b1',
            'p_overall': 4,
            'p_quality': 5,
            'p_punctuality': 3,
            'p_professionalism': 1,
            'p_comment': 'ممتاز',
          },
        ),
        'reply_review': (
          (client) => SupabaseReviewRepository(client).reply('v1', 'شكرًا'),
          {'p_review_id': 'v1', 'p_body': 'شكرًا'},
        ),
        'settle_debt_demo': (
          (client) => SupabaseWalletRepository(client).settleDebtDemo(),
          {},
        ),
        'get_wallet': (
          (client) => SupabaseWalletRepository(client).getWallet(),
          {},
        ),
      };
  calls.forEach((function, call) {
    final (run, arguments) = call;
    test('$function gets the arguments of its SQL definition', () async {
      final supabase = await signedIn(
        (request) => request.url.path.contains('/rpc/')
            ? raised('FORBIDDEN') // Only the request matters here.
            : json({'Key': 'key', 'Id': 'id'}),
      );

      await expectLater(run(supabase.client), throwsA(isA<DataFailure>()));

      final request = supabase.requests.singleWhere(
        (request) => request.url.path.contains('/rpc/'),
      );
      // A function without arguments is called with a null body.
      final body = jsonDecode(request.body) as Map<String, dynamic>? ?? {};
      expect(request.url.path, '/rest/v1/rpc/$function');
      expect(body, arguments);
      expect(body.keys.toSet(), sqlArguments[function]);
    });
  });

  test('markRead sends the chosen ids', () async {
    final supabase = await signedIn((_) => noContent);

    await SupabaseNotificationRepository(supabase.client)
        .markRead(NotificationAudience.provider, ['n1']);

    expect(jsonDecode(supabase.requests.single.body), {
      'p_audience': 'provider',
      'p_ids': ['n1'],
    });
  });

  test('a provider cancels a booking with another set of reasons', () async {
    final supabase = await signedIn((_) => noContent);

    await SupabaseBookingRepository(supabase.client)
        .cancelAsProvider('b1', ProviderCancelReason.customerAbsent);

    expect(jsonDecode(supabase.requests.single.body), {
      'p_booking_id': 'b1',
      'p_reason': 'customer_absent',
      'p_note': null,
    });
  });

  test('the statuses and cancel reasons are those of the database', () {
    Set<String> valuesOf(String table, String column) {
      final definition = RegExp(
        'create table public\\.$table \\((.*?)\\n\\);',
        dotAll: true,
      ).firstMatch(sql)![1]!;
      final values = RegExp(
        '$column in \\((.*?)\\)',
        dotAll: true,
      ).firstMatch(definition)![1]!;
      return {
        for (final match in RegExp("'(\\w+)'").allMatches(values)) match[1]!,
      };
    }

    // The table has one list of reasons for each side.
    for (final (side, reasons) in [
      ('customer', {for (final item in CustomerCancelReason.values) item.code}),
      ('provider', {for (final item in ProviderCancelReason.values) item.code}),
    ]) {
      final values = RegExp(
        "when '$side' then\\s+cancel_reason in \\((.*?)\\)",
        dotAll: true,
      ).firstMatch(sql)![1]!;
      expect({
        for (final match in RegExp("'(\\w+)'").allMatches(values)) match[1],
      }, reasons);
    }
    expect(valuesOf('commission_entries', 'kind'), {
      for (final kind in WalletEntryKind.values) kind.name,
    });
    expect(valuesOf('service_requests', 'status'), {
      for (final status in RequestStatus.values) status.name,
    });
    expect(valuesOf('service_requests', 'cancel_reason'), {
      for (final reason in CustomerCancelReason.values) reason.code,
    });
    expect(valuesOf('offers', 'status'), {
      for (final status in OfferStatus.values) status.name,
    });
    expect(valuesOf('negotiations', 'status'), {
      for (final status in NegotiationStatus.values) status.name,
    });
    expect(valuesOf('bookings', 'status'), {
      for (final status in BookingStatus.values) status.code,
    });
    expect(valuesOf('bookings', 'payment_method'), {
      for (final method in PaymentMethod.values) method.name,
    });
  });

  test('every notification type of the database is known', () {
    final table = RegExp(
      r'create table public\.notifications \((.*?)\n\);',
      dotAll: true,
    ).firstMatch(sql)![1]!;
    // Types have an underscore, unlike the audiences.
    final types = {
      for (final match in RegExp("'([a-z]+(?:_[a-z]+)+)'").allMatches(table))
        match[1],
    };

    expect(types, {for (final type in NotificationType.values) ?type.code});
  });
}
