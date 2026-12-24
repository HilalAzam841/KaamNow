import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Ticks whenever something new arrives for the signed-in user over the live connection (a new
/// notification, or the connection coming back). Lists such as the worker's offers, the job feed
/// and the bookings listen to it and reload, so nobody has to refresh by hand.
final liveRefresh = ValueNotifier<int>(0);

/// Ticks when the user has seen their alerts (opened the Alerts page), so the bell drops its number.
final alertsSeen = ValueNotifier<int>(0);

/// Replaced in tests to stand in for the live connection.
WebSocketChannel Function(Uri)? liveSocketConnector;
