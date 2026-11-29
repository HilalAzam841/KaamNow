import 'package:url_launcher/url_launcher.dart';

/// Opens the phone app with [number] filled in. The call itself is an ordinary phone call: the
/// number is only shown to the other side of an active booking (see `contact` on bookings).
typedef PhoneDialer = Future<bool> Function(Uri uri);

/// Replaced in tests.
PhoneDialer phoneDialer = (uri) => launchUrl(uri);

Uri telUri(String number) => Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^0-9+]'), ''));

Future<bool> callNumber(String number) => phoneDialer(telUri(number));
