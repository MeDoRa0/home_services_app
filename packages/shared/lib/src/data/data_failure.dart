/// The only error the data repositories throw. `failureMessage` turns it into
/// text for the user.
class DataFailure implements Exception {
  const DataFailure([this.code]) : isNoConnection = false;

  const DataFailure.noConnection() : code = null, isNoConnection = true;

  /// An error code of the contract, such as `INVALID_INPUT`. Null when the
  /// request failed for a reason that the user cannot act on.
  final String? code;

  /// Whether the server could not be reached. The request may still have been
  /// carried out if the connection was lost while waiting for the answer.
  final bool isNoConnection;

  @override
  String toString() =>
      'DataFailure(${isNoConnection ? 'no connection' : code})';
}
