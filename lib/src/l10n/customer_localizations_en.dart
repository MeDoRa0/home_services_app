// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'customer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CustomerLocalizationsEn extends CustomerLocalizations {
  CustomerLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'bytktmam';

  @override
  String get tabHome => 'Home';

  @override
  String get tabRequests => 'My requests';

  @override
  String get tabNotifications => 'Notifications';

  @override
  String get tabAccount => 'Account';

  @override
  String get nameTitle => 'What is your name?';

  @override
  String get namePrompt =>
      'Providers see your name when you request a service.';

  @override
  String get nameLabel => 'Name';

  @override
  String get nameRequired => 'Enter your name first.';

  @override
  String get nameContinue => 'Continue';

  @override
  String get nameEditTitle => 'Edit name';

  @override
  String get nameSave => 'Save';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homePrompt =>
      'Request a home service, compare offers, and choose the provider that suits you.';

  @override
  String get requestService => 'Request a service';

  @override
  String get categoriesTitle => 'Services';

  @override
  String get categoriesEmpty => 'No services are available right now';

  @override
  String get newRequestTitle => 'New request';

  @override
  String get requestsCurrent => 'Current';

  @override
  String get requestsPast => 'Past';

  @override
  String get requestsEmpty => 'No current requests';

  @override
  String get requestsPastEmpty => 'No past requests';

  @override
  String get requestUnknownCategory => 'Home service';

  @override
  String get requestStatusOpen => 'Open';

  @override
  String get requestStatusBooked => 'Booked';

  @override
  String get requestStatusCompleted => 'Completed';

  @override
  String get requestStatusCancelled => 'Cancelled';

  @override
  String get requestStatusExpired => 'Expired';

  @override
  String requestWindowValue(String date, String from, String to) {
    return '$date, $from to $to';
  }

  @override
  String get requestDetailsTitle => 'Request details';

  @override
  String get requestOpenHint =>
      'Suitable providers can see your request. Their offers will arrive here.';

  @override
  String get requestCreatedAt => 'Requested on';

  @override
  String get requestCancel => 'Cancel request';

  @override
  String get requestCancelReason => 'Why do you want to cancel the request?';

  @override
  String get requestCancelNote => 'Details (optional)';

  @override
  String get requestCancelConfirm => 'Confirm cancellation';

  @override
  String get requestCancelled => 'The request was cancelled.';

  @override
  String get cancelReasonScheduleChanged => 'My schedule changed';

  @override
  String get cancelReasonProblemSolved => 'The problem is solved';

  @override
  String get cancelReasonFoundFaster => 'I found someone faster';

  @override
  String get cancelReasonOther => 'Another reason';

  @override
  String get directoryTitle => 'Browse providers';

  @override
  String get directoryEmpty => 'No providers here yet';

  @override
  String get directoryEmptyHint =>
      'Request the service now, and any suitable provider who joins before your time will see it.';

  @override
  String get directoryAll => 'All';

  @override
  String get providerTitle => 'Provider profile';

  @override
  String get providerNew => 'New';

  @override
  String providerReviews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
      zero: 'No reviews yet',
    );
    return '$_temp0';
  }

  @override
  String providerCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completed requests',
      one: '1 completed request',
      zero: 'No completed requests yet',
    );
    return '$_temp0';
  }

  @override
  String get providerAbout => 'About';

  @override
  String get providerAreas => 'Areas';

  @override
  String get providerPortfolio => 'Photos of work';

  @override
  String get providerPortfolioEmpty => 'No photos of work yet.';

  @override
  String get language => 'Language';

  @override
  String get listSeparator => ', ';

  @override
  String get keep => 'Go back';

  @override
  String get addressesTitle => 'My addresses';

  @override
  String get addressesEmpty => 'No saved addresses';

  @override
  String get addressesEmptyHint =>
      'Save your address to request a service faster.';

  @override
  String get addressAdd => 'Add an address';

  @override
  String get addressEdit => 'Edit address';

  @override
  String get addressSave => 'Save address';

  @override
  String get addressDelete => 'Delete';

  @override
  String addressDeleteQuestion(String label) {
    return 'Delete the address \"$label\"?';
  }

  @override
  String get addressDefault => 'Default address';

  @override
  String get addressMakeDefault => 'Make default';

  @override
  String get addressLabel => 'Address name';

  @override
  String get addressLabelHint => 'Such as: Home';

  @override
  String get addressLabelRequired => 'Enter a name for the address.';

  @override
  String get addressArea => 'Area';

  @override
  String get addressAreaRequired => 'Choose the area.';

  @override
  String get addressStreet => 'Street';

  @override
  String get addressStreetRequired => 'Enter the street.';

  @override
  String get addressBuilding => 'Building number or name';

  @override
  String get addressBuildingRequired => 'Enter the building number or name.';

  @override
  String get addressFloor => 'Floor';

  @override
  String get addressApartment => 'Apartment';

  @override
  String get addressLandmark => 'Landmark (optional)';

  @override
  String addressBuildingNumber(String value) {
    return 'Building $value';
  }

  @override
  String addressFloorNumber(String value) {
    return 'Floor $value';
  }

  @override
  String addressApartmentNumber(String value) {
    return 'Apartment $value';
  }

  @override
  String get pinTitle => 'Place on the map';

  @override
  String get pinHint => 'Tap your place, or drag the marker to adjust it.';

  @override
  String get pinConfirm => 'Confirm place';

  @override
  String get pinAdd => 'Set the place on the map (optional)';

  @override
  String get pinChange => 'Place set. Change it?';

  @override
  String get pinRemove => 'Remove the place';

  @override
  String get photosTitle => 'Photos of the problem';

  @override
  String photosHint(int count) {
    return 'Optional, up to $count photos.';
  }

  @override
  String get photoFromCamera => 'Camera';

  @override
  String get photoFromGallery => 'Gallery';

  @override
  String get photoRemove => 'Remove photo';

  @override
  String get photoFailed =>
      'Could not open the photo. Allow the app to use the camera and photos, or choose another one.';

  @override
  String get windowFrom => 'From';

  @override
  String get windowTo => 'To';

  @override
  String get requestCategory => 'Service';

  @override
  String get requestCategoryRequired => 'Choose the service.';

  @override
  String get requestDescription => 'Describe the problem';

  @override
  String get requestDescriptionHint => 'Such as: the kitchen tap is leaking.';

  @override
  String get requestDescriptionRequired => 'Describe the problem.';

  @override
  String get requestAddress => 'Address';

  @override
  String get requestOtherAddress => 'Another address';

  @override
  String get requestAddressNote => 'Changes here apply to this request only.';

  @override
  String get requestWindow => 'When the provider arrives';

  @override
  String get requestWindowOver =>
      'The arrival time has passed. Choose another one.';

  @override
  String get requestIncomplete => 'Complete the required details first.';

  @override
  String get requestSend => 'Send request';

  @override
  String get requestSent => 'Your request was sent.';

  @override
  String get backToRequest => 'Back to the request';

  @override
  String get offersTitle => 'Offers';

  @override
  String get offersOldest => 'Oldest';

  @override
  String get offersCheapest => 'Lowest price';

  @override
  String get offersEarliest => 'Earliest arrival';

  @override
  String get offerAccept => 'Accept offer';

  @override
  String get offerNegotiate => 'Negotiate';

  @override
  String get negotiationTitle => 'Negotiation';

  @override
  String get negotiationTerms => 'Terms';

  @override
  String get negotiationChat => 'Chat';

  @override
  String negotiationOpenWith(String name) {
    return 'You are negotiating with $name';
  }

  @override
  String negotiationAgreedWith(String name) {
    return 'You agreed with $name';
  }

  @override
  String get negotiationOpenHint =>
      'To choose another offer, end this negotiation first.';

  @override
  String get negotiationOpen => 'Open the negotiation';

  @override
  String negotiationFee(String amount) {
    return 'Call-out fee: $amount. It is not negotiable.';
  }

  @override
  String negotiationWaiting(String name) {
    return 'Waiting for $name to reply.';
  }

  @override
  String get negotiationEnd => 'End negotiation';

  @override
  String get negotiationEndQuestion => 'End the negotiation?';

  @override
  String get negotiationEndHint =>
      'The chat will close, and you can then choose any available offer.';

  @override
  String get negotiationEndConfirm => 'End';

  @override
  String get negotiationEnded => 'The negotiation has ended';

  @override
  String get negotiationEndedHint =>
      'You can see the available offers on the request page.';

  @override
  String get proposalAccept => 'Accept proposal';

  @override
  String get proposeOther => 'Propose other terms';

  @override
  String get proposePrice => 'Price in pounds';

  @override
  String get proposePriceInvalid => 'Enter a valid price, such as 450.';

  @override
  String proposePriceBelowFee(String amount) {
    return 'The price cannot be less than the call-out fee ($amount).';
  }

  @override
  String get proposeDeposit => 'Deposit in pounds (optional)';

  @override
  String get proposeDepositInvalid =>
      'Enter a valid deposit, or leave it empty.';

  @override
  String get proposeDepositAbovePrice =>
      'The deposit cannot be more than the price.';

  @override
  String get proposeArrivalRequired => 'Choose the arrival time.';

  @override
  String get proposeNoTimes =>
      'The period you chose for the arrival is over, so it has no times left.';

  @override
  String get proposeSend => 'Send proposal';

  @override
  String get bookingContinue => 'Continue to confirm';

  @override
  String get bookingConfirmTitle => 'Review the booking';

  @override
  String get bookingConfirm => 'Confirm booking';

  @override
  String get bookingConfirmed => 'The booking is confirmed';

  @override
  String get bookingTermsChanged =>
      'The terms have changed. Review the new ones before you confirm.';

  @override
  String get bookingDepositNote =>
      'The deposit is paid directly to the provider. The app does not hold it or guarantee its return.';

  @override
  String get bookingPayment => 'Payment method';

  @override
  String get paymentCash => 'Cash';

  @override
  String get paymentInstapay => 'InstaPay';

  @override
  String bookingFeeAgreement(String amount) {
    return 'I agree to pay the call-out fee ($amount) if I cancel after the provider arrives.';
  }

  @override
  String get bookingTitle => 'Your booking';

  @override
  String bookingWith(String name) {
    return 'Your booking with $name';
  }

  @override
  String get bookingFollow => 'Follow the booking';

  @override
  String get bookingDetails => 'Booking details';

  @override
  String get backToBooking => 'Back to the booking';

  @override
  String get bookingOnTheWay => 'The provider is on the way';

  @override
  String get bookingArrived => 'The provider has arrived';

  @override
  String get bookingInProgress => 'Work in progress';

  @override
  String get bookingAwaitingConfirmation => 'The provider finished the work';

  @override
  String get bookingCompleted => 'The service is completed';

  @override
  String get bookingCancelled => 'The booking was cancelled';

  @override
  String bookingAppointment(String time) {
    return 'Appointment: $time';
  }

  @override
  String bookingPaymentValue(String method) {
    return 'Paid directly to the provider: $method';
  }

  @override
  String get bookingChat => 'Chat with the provider';

  @override
  String get bookingCancel => 'Cancel booking';

  @override
  String get bookingCancelReason => 'Why do you want to cancel the booking?';

  @override
  String get bookingCancelFree =>
      'There is no call-out fee if you cancel before the provider arrives.';

  @override
  String bookingCancelFee(String amount) {
    return 'The provider has arrived, so if you cancel now you pay them the call-out fee ($amount) directly.';
  }

  @override
  String get bookingCancelledByCustomer =>
      'You cancelled this booking, and the request is closed.';

  @override
  String get bookingCancelledByProvider =>
      'The provider cancelled this booking. Your request is open again for offers from others.';

  @override
  String get bookingCancelledAbsent =>
      'The provider cancelled this booking because they did not find you at the appointment. The request is closed.';

  @override
  String get arrivalCodePrompt =>
      'When the provider arrives, show them the code to confirm their arrival.';

  @override
  String get arrivalCodeShow => 'Show arrival code';

  @override
  String get arrivalCodeTitle => 'Arrival code';

  @override
  String get arrivalCodeHint =>
      'The provider scans this code with their app, or types its digits. Do not show it before they arrive.';

  @override
  String arrivalCodeRenews(String time) {
    return 'The code renews automatically in $time';
  }

  @override
  String get completionQuestion => 'Is the service done?';

  @override
  String completionTimeLeft(String time) {
    return 'The booking closes automatically in $time';
  }

  @override
  String get completionClosing =>
      'The time is up. The booking will close in a moment.';

  @override
  String get completionNotDoneHint =>
      '\"No\" tells the provider, but does not stop the automatic closing.';

  @override
  String get completionNotDoneSent =>
      'We told the provider that the service is not done. Contact them in the chat before the booking closes.';

  @override
  String get completionYes => 'Yes, it is done';

  @override
  String get completionNo => 'No, not yet';

  @override
  String get newTimeTitle => 'Choose a new time';

  @override
  String newTimeHint(String deadline) {
    return 'The provider cancelled, and the period you chose is over. Choose a new time before $deadline to show your request to providers again.';
  }

  @override
  String get newTimeSend => 'Confirm time';

  @override
  String get newTimeSent =>
      'The time was changed, and providers can see your request again.';

  @override
  String get providerReviewsTitle => 'Reviews';

  @override
  String get reviewPrompt =>
      'How was the service? Your review helps other customers choose.';

  @override
  String get reviewWrite => 'Rate the provider';

  @override
  String get reviewTitle => 'Rate the service';

  @override
  String get reviewHint => 'Choose from 1 to 5 stars for every item.';

  @override
  String get reviewOverall => 'Overall';

  @override
  String get reviewQuality => 'Quality of work';

  @override
  String get reviewPunctuality => 'Punctuality';

  @override
  String get reviewProfessionalism => 'Professionalism';

  @override
  String reviewStars(String label, int stars) {
    return '$label: $stars/5';
  }

  @override
  String get reviewComment => 'Comment (optional)';

  @override
  String get reviewFinal =>
      'Everyone can see your review without your name, and you cannot change it after you send it.';

  @override
  String get reviewSend => 'Send review';

  @override
  String get reviewSent => 'Thank you, your review was sent.';

  @override
  String get reviewOwn => 'Your review';

  @override
  String get reviewReply => 'The provider\'s reply';
}
