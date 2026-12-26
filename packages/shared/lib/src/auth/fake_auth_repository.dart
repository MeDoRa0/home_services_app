import 'dart:async';

import 'auth_repository.dart';

/// An in-memory [AuthRepository] for tests. Like the demo server, it only
/// knows the numbers in [accounts], a map from phone to code.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.accounts = const {}, this.isSignedIn = false});

  final Map<String, String> accounts;

  @override
  bool isSignedIn;

  /// Every phone passed to [sendCode], in order.
  final sentTo = <String>[];

  /// Every code passed to [verifyCode], in order.
  final triedCodes = <String>[];

  /// When set, requests wait for it, as on a slow network.
  Completer<void>? pending;

  /// When set, [sendCode] fails for this reason.
  AuthFailureReason? sendFailure;

  final _changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> get signedInChanges => _changes.stream;

  @override
  Future<void> sendCode(String phone) async {
    sentTo.add(phone);
    await pending?.future;
    if (sendFailure case final reason?) throw AuthFailure(reason);
    if (!accounts.containsKey(phone)) {
      throw const AuthFailure(AuthFailureReason.cannotReceiveCode);
    }
  }

  @override
  Future<void> verifyCode({required String phone, required String code}) async {
    triedCodes.add(code);
    await pending?.future;
    if (accounts[phone] != code) {
      throw const AuthFailure(AuthFailureReason.invalidCode);
    }
    _setSignedIn(true);
  }

  @override
  Future<void> signOut() async => _setSignedIn(false);

  void _setSignedIn(bool value) {
    isSignedIn = value;
    _changes.add(value);
  }
}
