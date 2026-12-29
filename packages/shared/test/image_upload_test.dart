import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:shared/shared.dart';

import 'helpers/mock_supabase.dart';

const _addRpc = 'POST /rest/v1/rpc/add_portfolio_image';
const _deleteRpc = 'POST /rest/v1/rpc/delete_portfolio_image';
const _submitRpc = 'POST /rest/v1/rpc/submit_provider_profile';
const _removeFile = 'DELETE /storage/v1/object/portfolio';

/// Upload of a file whose path passes the checks in the migrations.
Matcher _uploadTo(String bucket) => matches(
  '^POST /storage/v1/object/$bucket/$userId/'
  r'[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.jpg$',
);

/// The path of an uploaded file inside its bucket.
String _pathOf(Request upload) => upload.url.pathSegments.skip(4).join('/');

Response _storageAnswer(Request request) =>
    json(request.method == 'DELETE' ? <Object>[] : {'Key': 'key', 'Id': 'id'});

/// Answers Storage requests with success, and RPCs with [rpc].
Response Function(Request) _answerRpc(Response Function() rpc) =>
    (request) =>
        request.url.path.contains('/rpc/') ? rpc() : _storageAnswer(request);

final _limitReached = throwsA(
  isA<DataFailure>().having((e) => e.code, 'code', 'LIMIT_REACHED'),
);
final _invalidInput = throwsA(
  isA<DataFailure>().having((e) => e.code, 'code', 'INVALID_INPUT'),
);
final _noConnection = throwsA(
  isA<DataFailure>().having((e) => e.isNoConnection, 'offline', isTrue),
);

void main() {
  late MockSupabase supabase;
  late ProviderAccountRepository repository;

  Future<void> setUpWith(Response Function(Request) answer) async {
    supabase = await signedIn(answer);
    repository = SupabaseProviderAccountRepository(supabase.client);
  }

  Future<void> submit({Uint8List? front, Uint8List? back}) => repository.submit(
    fullName: 'كريم',
    bio: 'سباك',
    categoryIds: ['c1'],
    areaIds: ['a1'],
    idFront: front ?? jpeg,
    idBack: back ?? jpeg,
  );

  test('adding an image uploads it as JPEG, then saves its path', () async {
    await setUpWith(_answerRpc(() => json('image-1')));

    final image = await repository.addPortfolioImage(jpeg);

    expect(supabase.calls, [_uploadTo('portfolio'), _addRpc]);
    final [upload, rpc] = supabase.requests;
    expect(upload.headers['x-upsert'], 'false');
    expect(latin1.decode(upload.bodyBytes), contains('image/jpeg'));
    expect(latin1.decode(upload.bodyBytes), contains(latin1.decode(jpeg)));
    expect(image.id, 'image-1');
    expect(image.path, _pathOf(upload));
    expect(jsonDecode(rpc.body), {'p_path': image.path});
  });

  test('a refused image is removed, and the first error is kept', () async {
    for (final canRemove in [true, false]) {
      await setUpWith(
        (request) => request.method == 'DELETE' && !canRemove
            ? throw const SocketException('Failed host lookup')
            : _answerRpc(() => raised('LIMIT_REACHED'))(request),
      );

      await expectLater(repository.addPortfolioImage(jpeg), _limitReached);

      expect(supabase.calls, [_uploadTo('portfolio'), _addRpc, _removeFile]);
      expect(jsonDecode(supabase.requests.last.body), {
        'prefixes': [_pathOf(supabase.requests.first)],
      });
    }
  });

  test('the file stays when the answer to adding it is lost', () async {
    await setUpWith(
      _answerRpc(() => throw const SocketException('Connection reset')),
    );

    await expectLater(repository.addPortfolioImage(jpeg), _noConnection);

    expect(supabase.calls, [_uploadTo('portfolio'), _addRpc]);
  });

  test('deleting an image removes its file last', () async {
    const image = PortfolioImage(id: 'image-1', path: '$userId/one.jpg');
    for (final canRemove in [true, false]) {
      await setUpWith(
        (request) => request.method == 'DELETE' && !canRemove
            ? json({'message': 'Technical details'}, status: 500)
            : _answerRpc(() => noContent)(request),
      );

      await repository.deletePortfolioImage(image);

      expect(supabase.calls, [_deleteRpc, _removeFile]);
      expect(jsonDecode(supabase.requests.last.body), {
        'prefixes': [image.path],
      });
    }
  });

  test('the file stays when the image is not deleted', () async {
    await setUpWith(_answerRpc(() => raised('LIMIT_REACHED')));

    await expectLater(
      repository.deletePortfolioImage(
        const PortfolioImage(id: 'image-1', path: '$userId/one.jpg'),
      ),
      _limitReached,
    );

    expect(supabase.calls, [_deleteRpc]);
  });

  test('registration uploads both ID images, then submits', () async {
    await setUpWith(_answerRpc(() => noContent));

    await submit();

    expect(supabase.calls, [
      _uploadTo('identity'),
      _uploadTo('identity'),
      _submitRpc,
    ]);
    final [front, back, rpc] = supabase.requests;
    expect(_pathOf(front), isNot(_pathOf(back)));
    expect(
      jsonDecode(rpc.body),
      allOf(
        containsPair('p_id_front_path', _pathOf(front)),
        containsPair('p_id_back_path', _pathOf(back)),
      ),
    );
  });

  test('bad images are refused without a request', () async {
    const maxBytes = 5 * 1024 * 1024;
    Uint8List jpegOf(int length) => Uint8List(length)..setAll(0, jpeg);
    final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);
    await setUpWith(_answerRpc(() => json('image-1')));

    for (final bytes in [Uint8List(0), png, jpegOf(maxBytes + 1)]) {
      await expectLater(repository.addPortfolioImage(bytes), _invalidInput);
      await expectLater(submit(front: bytes), _invalidInput);
      await expectLater(submit(back: bytes), _invalidInput);
    }
    expect(supabase.requests, isEmpty);

    await repository.addPortfolioImage(jpegOf(maxBytes));
    expect(supabase.requests, hasLength(2));
  });
}
