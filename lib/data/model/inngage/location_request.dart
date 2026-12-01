import 'dart:convert';

import 'subscription_request.dart' show stripAbsentValues;

String locationRequestToJson(LocationRequest data) =>
    json.encode(data.toJson());

/// Body of `POST /v4/subscription/location`.
///
/// Records the position of an existing subscriber **without any session side
/// effect**: the subscriber data, sessions, installs and `lastAccess` are
/// left untouched. The API answers 404 for a subscriber that was not
/// registered yet, and 200 with `recorded: false` when it skips a repeated
/// position (both a success for the SDK's purposes).
class LocationRequest {
  const LocationRequest({
    required this.appToken,
    required this.lat,
    required this.long,
    this.identifier,
    this.registration,
  });

  final String appToken;

  /// Latitude, -90 to 90.
  final double lat;

  /// Longitude, -180 to 180.
  final double long;

  /// Looked up first by the API.
  final String? identifier;

  /// Push token: identifies anonymous subscribers and also stores the
  /// position on this device.
  final String? registration;

  Map<String, dynamic> toJson() => stripAbsentValues({
        'app_token': appToken,
        'identifier': identifier,
        'registration': registration,
        'lat': lat,
        'long': long,
      });
}
