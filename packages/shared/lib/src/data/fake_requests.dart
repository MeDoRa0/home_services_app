import 'dart:async';

import 'data_failure.dart';

/// What every fake data repository can do in a test: fail, or stay loading.
mixin FakeRequests {
  /// When set, requests fail with it.
  DataFailure? failure;

  /// When set, requests wait for it, as on a slow network.
  Completer<void>? pending;

  Future<void> request() async {
    await pending?.future;
    if (failure case final failure?) throw failure;
  }
}
