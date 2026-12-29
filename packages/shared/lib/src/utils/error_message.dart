import '../data/data_failure.dart';
import '../l10n/shared_localizations.dart';

/// The user-facing message for an error thrown by a data repository.
String failureMessage(SharedLocalizations l10n, Object error) =>
    switch (error) {
      DataFailure(isNoConnection: true) => l10n.errorNoConnection,
      DataFailure(:final code) => errorMessage(l10n, code),
      _ => l10n.errorGeneric,
    };

/// The user-facing message for an error [code] raised by the database.
String errorMessage(SharedLocalizations l10n, String? code) => switch (code) {
  'NOT_AUTHENTICATED' => l10n.errorNotAuthenticated,
  'FORBIDDEN' => l10n.errorForbidden,
  'NOT_FOUND' => l10n.errorNotFound,
  'INVALID_INPUT' => l10n.errorInvalidInput,
  'INVALID_TRANSITION' => l10n.errorInvalidTransition,
  'PROVIDER_NOT_VERIFIED' => l10n.errorProviderNotVerified,
  'PROVIDER_BLOCKED' => l10n.errorProviderBlocked,
  'REQUEST_NOT_OPEN' => l10n.errorRequestNotOpen,
  'OFFER_EXISTS' => l10n.errorOfferExists,
  'NEGOTIATION_ACTIVE' => l10n.errorNegotiationActive,
  'NOT_YOUR_TURN' => l10n.errorNotYourTurn,
  'TERMS_CHANGED' => l10n.errorTermsChanged,
  'NOT_AGREED' => l10n.errorNotAgreed,
  'ARRIVAL_PASSED' => l10n.errorArrivalPassed,
  'OUTSIDE_WINDOW' => l10n.errorOutsideWindow,
  'PROVIDER_TIME_CONFLICT' => l10n.errorProviderTimeConflict,
  'CODE_INVALID' => l10n.errorCodeInvalid,
  'CODE_EXPIRED' => l10n.errorCodeExpired,
  'TOO_EARLY' => l10n.errorTooEarly,
  'CHAT_CLOSED' => l10n.errorChatClosed,
  'ALREADY_REVIEWED' => l10n.errorAlreadyReviewed,
  'ALREADY_REPLIED' => l10n.errorAlreadyReplied,
  'LIMIT_REACHED' => l10n.errorLimitReached,
  _ => l10n.errorGeneric,
};
