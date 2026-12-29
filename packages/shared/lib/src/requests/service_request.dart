import '../addresses/address.dart';

enum RequestStatus { open, booked, completed, cancelled, expired }

/// Why a customer cancels a request or a booking.
enum CustomerCancelReason {
  scheduleChanged('schedule_changed'),
  problemSolved('problem_solved'),
  foundFaster('found_faster'),
  other('other');

  const CustomerCancelReason(this.code);

  /// The value in the database.
  final String code;
}

/// A request without its address and images. Times are in UTC.
class ServiceRequest {
  const ServiceRequest({
    required this.id,
    required this.customerId,
    required this.categoryId,
    required this.description,
    required this.areaId,
    required this.windowStart,
    required this.windowEnd,
    this.status = RequestStatus.open,
    this.renewalDeadline,
    required this.createdAt,
  });

  ServiceRequest.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      customerId = json['customer_id'] as String,
      categoryId = json['category_id'] as String,
      description = json['description'] as String,
      areaId = json['area_id'] as String,
      windowStart = _time(json['window_start']),
      windowEnd = _time(json['window_end']),
      status = RequestStatus.values.byName(json['status'] as String),
      renewalDeadline = switch (json['renewal_deadline']) {
        null => null,
        final value => _time(value),
      },
      createdAt = _time(json['created_at']);

  final String id;
  final String customerId;
  final String categoryId;
  final String description;
  final String areaId;

  /// The provider arrives between [windowStart] and [windowEnd].
  final DateTime windowStart;
  final DateTime windowEnd;
  final RequestStatus status;

  /// Until when the customer can choose a new window, after the provider
  /// cancelled. Null otherwise.
  final DateTime? renewalDeadline;
  final DateTime createdAt;
}

/// A request with what only its customer and the providers who can see it read.
class RequestDetails {
  const RequestDetails({
    required this.request,
    required this.customerName,
    required this.address,
    this.mediaPaths = const [],
  });

  RequestDetails.fromJson(Map<String, dynamic> json)
    : request = ServiceRequest.fromJson(json),
      customerName = json['customer_name'] as String,
      address = Address.fromJson(json['address'] as Map<String, dynamic>),
      mediaPaths = (json['media_paths'] as List).cast<String>();

  final ServiceRequest request;
  final String customerName;
  final Address address;

  /// Private files. `RequestRepository.getMediaUrls` makes links to them.
  final List<String> mediaPaths;
}

/// An open request that suits the signed-in provider. Times are in UTC.
class AvailableRequest {
  const AvailableRequest({
    required this.id,
    required this.customerName,
    required this.categoryId,
    required this.areaId,
    required this.description,
    required this.windowStart,
    required this.windowEnd,
    required this.createdAt,
    this.hasMyOffer = false,
  });

  AvailableRequest.fromJson(Map<String, dynamic> json)
    : id = json['request_id'] as String,
      customerName = json['customer_name'] as String,
      categoryId = json['category_id'] as String,
      areaId = json['area_id'] as String,
      description = json['description'] as String,
      windowStart = _time(json['window_start']),
      windowEnd = _time(json['window_end']),
      createdAt = _time(json['created_at']),
      hasMyOffer = json['has_my_offer'] as bool;

  final String id;
  final String customerName;
  final String categoryId;
  final String areaId;
  final String description;
  final DateTime windowStart;
  final DateTime windowEnd;
  final DateTime createdAt;
  final bool hasMyOffer;
}

DateTime _time(Object? value) => DateTime.parse(value! as String).toUtc();
