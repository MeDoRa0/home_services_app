// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'shared_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SharedLocalizationsEn extends SharedLocalizations {
  SharedLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get otherLanguageName => 'العربية';

  @override
  String get loading => 'Loading';

  @override
  String get retry => 'Try again';

  @override
  String get photoOpen => 'Open photo';

  @override
  String get photoClose => 'Close';

  @override
  String get priceLabel => 'Price';

  @override
  String get arrivalLabel => 'Arrival time';

  @override
  String get depositLabel => 'Deposit';

  @override
  String get cancellationFeeLabel => 'Call-out fee';

  @override
  String get proposalMine => 'Your proposal';

  @override
  String proposalFrom(String name) {
    return 'Proposal from $name';
  }

  @override
  String get chatEmpty => 'Start the chat with a message or a photo';

  @override
  String get chatMessage => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAddImage => 'Send a photo';

  @override
  String get chatOlder => 'Show older messages';

  @override
  String get configMissing =>
      'The app settings are incomplete. Add these values:';

  @override
  String price(String amount) {
    return 'EGP $amount';
  }

  @override
  String dateWithTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String ratingValue(String value) {
    return 'Rated $value out of 5';
  }

  @override
  String ratingStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get stepDone => 'Done';

  @override
  String get stepCurrent => 'Current step';

  @override
  String get stepUpcoming => 'Not started yet';

  @override
  String get signInPrompt =>
      'Enter your mobile number and we will send you a login code.';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get sendCode => 'Send code';

  @override
  String get tryDemo => 'Try the demo';

  @override
  String get codeSentTo => 'We sent a 6-digit code to:';

  @override
  String get codeLabel => 'Login code';

  @override
  String get confirmCode => 'Confirm';

  @override
  String get changePhone => 'Change number';

  @override
  String get resendCode => 'Resend code';

  @override
  String resendCodeIn(String time) {
    return 'Resend in $time';
  }

  @override
  String get signOut => 'Log out';

  @override
  String get notificationsEmpty => 'No notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationsMore => 'Show more';

  @override
  String get notificationUnread => 'Unread';

  @override
  String get notificationOfferReceived =>
      'You have a new offer on your request.';

  @override
  String get notificationRequestNeedsNewTime =>
      'The provider cancelled. Choose a new time before the deadline.';

  @override
  String get notificationRequestExpiredNoOffers =>
      'Your request ended without offers. You can create a new one.';

  @override
  String get notificationRequestExpiredNoAgreement =>
      'Your request ended without a confirmed booking. You can create a new one.';

  @override
  String get notificationRequestExpiredNoNewTime =>
      'The time to reschedule your request is over. You can create a new one.';

  @override
  String get notificationBookingStatusChanged =>
      'The status of your booking has changed.';

  @override
  String get notificationCompletionRequested =>
      'The provider has finished the work. Is the service done?';

  @override
  String get notificationBookingCancelled => 'The booking was cancelled.';

  @override
  String get notificationRequestAvailable =>
      'There is a new request that suits you.';

  @override
  String get notificationOfferClosed =>
      'Your offer on a request is no longer available.';

  @override
  String get notificationRequestReopened =>
      'A request that suits you is open for offers again.';

  @override
  String get notificationBookingConfirmed =>
      'The customer confirmed the booking.';

  @override
  String get notificationCustomerNotDone =>
      'The customer says the service is not done yet.';

  @override
  String get notificationAccountVerified =>
      'Your account is approved. You can receive requests now.';

  @override
  String get notificationAccountRejected =>
      'Your account was not approved. See the reason and send it again.';

  @override
  String get notificationReviewReceived => 'You have a new review.';

  @override
  String get notificationDebtLimitReached =>
      'You have reached the debt limit. Pay it to send new offers.';

  @override
  String get notificationProposalReceived =>
      'You have a new proposal in a negotiation.';

  @override
  String get notificationProposalAccepted => 'Your proposal was accepted.';

  @override
  String get notificationNegotiationEnded => 'The negotiation has ended.';

  @override
  String get notificationMessageReceived => 'You have a new message.';

  @override
  String get notificationUnknown => 'You have a new update.';

  @override
  String get errorPhoneInvalid =>
      'Enter a valid Egyptian mobile number, such as 01012345678.';

  @override
  String get errorLoginCode =>
      'The code is wrong or has expired. Check it or ask for a new one.';

  @override
  String get errorNoSms =>
      'This is a demo version that sends no real SMS, so this number cannot log in.';

  @override
  String get errorNoSmsUseDemo =>
      'This is a demo version that sends no real SMS. Tap \"Try the demo\" to log in with a demo account.';

  @override
  String get errorTooManyAttempts =>
      'Too many attempts. Wait a minute, then try again.';

  @override
  String get errorNoConnection =>
      'Could not connect. Check your internet, then try again.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get errorNotAuthenticated => 'Your session has ended. Log in again.';

  @override
  String get errorForbidden => 'Your account is not allowed to do this.';

  @override
  String get errorNotFound =>
      'What you are looking for no longer exists. Go back and refresh the page.';

  @override
  String get errorInvalidInput =>
      'Some of the details are not valid. Check them and try again.';

  @override
  String get errorInvalidTransition =>
      'The status has changed, so this step is not possible now. Refresh the page to see the latest status.';

  @override
  String get errorProviderNotVerified =>
      'The provider\'s account is not approved yet. Wait for the approval.';

  @override
  String get errorProviderBlocked =>
      'New offers and bookings with this provider are paused because of unpaid commission. The provider can pay it from the wallet.';

  @override
  String get errorRequestNotOpen =>
      'This request is no longer open. Refresh the page to see its latest status.';

  @override
  String get errorOfferExists =>
      'You already have an offer on this request. Withdraw it to send a new one.';

  @override
  String get errorNegotiationActive =>
      'A negotiation is already open. Finish it or end it first.';

  @override
  String get errorNotYourTurn =>
      'It is not your turn. Wait for the other side to reply.';

  @override
  String get errorTermsChanged =>
      'The terms have changed. Review the latest proposal, then try again.';

  @override
  String get errorNotAgreed =>
      'The terms are not agreed yet. The latest proposal must be accepted first.';

  @override
  String get errorArrivalPassed =>
      'The arrival time has passed. Agree on a new time.';

  @override
  String get errorOutsideWindow =>
      'This time is outside the period the customer chose. Pick a time within it.';

  @override
  String get errorProviderTimeConflict =>
      'The provider has another booking close to this time. Pick another time.';

  @override
  String get errorCodeInvalid =>
      'The code is not correct. Check it and try again.';

  @override
  String get errorCodeExpired =>
      'The code has expired. Ask the customer for a new one.';

  @override
  String get errorTooEarly =>
      'It is too early to do this. Wait a little, then try again.';

  @override
  String get errorChatClosed =>
      'This chat is closed, so new messages cannot be sent.';

  @override
  String get errorAlreadyReviewed =>
      'You have already sent your review, and it cannot be changed.';

  @override
  String get errorAlreadyReplied =>
      'You have already replied to this review, and the reply cannot be changed.';

  @override
  String get errorLimitReached =>
      'You have reached the limit. Delete an old item to add a new one.';
}
