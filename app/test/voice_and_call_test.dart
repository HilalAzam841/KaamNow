import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/core/dialer.dart';
import 'package:kaamnow/core/voice.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/bookings/booking_detail_screen.dart';
import 'package:kaamnow/ui/bookings/chat_screen.dart';
import 'package:kaamnow/ui/customer/new_request_screen.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_test.dart' show paged;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'promos_test.dart' show pumpScreen;

final m4a = Uint8List.fromList([0, 0, 0, 0x18, ...ascii.encode('ftypM4A '), 0, 0, 0, 0]);

class FakeRecorder implements VoiceRecorder {
  bool allowed = true;
  int starts = 0;
  @override
  Future<bool> start() async {
    starts++;
    return allowed;
  }

  @override
  Future<VoiceClip?> stop(int seconds) async => VoiceClip(bytes: m4a, filename: 'voice.m4a', seconds: 7);
  @override
  Future<void> cancel() async {}
  @override
  void dispose() {}
}

class FakePlayer implements VoicePlayer {
  static final played = <(Uint8List, String)>[];
  final _done = StreamController<void>.broadcast();
  @override
  Future<void> play(Uint8List bytes, String contentType) async => played.add((bytes, contentType));
  @override
  Future<void> stop() async {}
  @override
  Stream<void> get onComplete => _done.stream;
  @override
  void dispose() => _done.close();
}

Map<String, dynamic> voiceJson(String url) => {'seconds': 7, 'content_type': 'audio/mp4', 'url': url};

void main() {
  late FakeRecorder recorder;
  final dialed = <Uri>[];
  setUpAll(() => initializeDateFormatting());
  setUp(() {
    recorder = FakeRecorder();
    makeVoiceRecorder = () => recorder;
    makeVoicePlayer = FakePlayer.new;
    FakePlayer.played.clear();
    dialed.clear();
    phoneDialer = (uri) async {
      dialed.add(uri);
      return true;
    };
  });

  test('voice note info parses on bookings and requests', () {
    final b = Booking.fromJson({...bookingJson(), 'voice_note': voiceJson('/api/v1/bookings/21/voice-note/')});
    expect((b.voiceNote!.seconds, b.voiceNote!.contentType), (7, 'audio/mp4'));
    expect(Booking.fromJson(bookingJson()).voiceNote, isNull);
    final r = ServiceRequest.fromJson({...requestJson(), 'voice_note': voiceJson('/api/v1/requests/11/voice-note/')});
    expect(r.voiceNote!.url, '/api/v1/requests/11/voice-note/');
    expect(telUri('+92 300-1234567').toString(), 'tel:+923001234567');
  });

  testWidgets('the customer records a voice note and it is sent after the job is posted', (tester) async {
    tall(tester);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    String iso(int hour) => DateTime(tomorrow.year, tomorrow.month, tomorrow.day, hour).toUtc().toIso8601String();
    final h = await pumpScreen(tester, const NewRequestScreen(workerId: 7, initialPin: LatLng(31.51, 74.34)),
        setup: (h) {
      h.backend.on('GET /services/categories/', (_) => ok(paged([])));
      h.backend.on('GET /workers/7/', (_) => ok(workerJson()));
      h.backend.on('GET /workers/7/slots/', (_) => ok([{'start': iso(12), 'end': iso(14), 'free': true}]));
      h.backend.on('POST /requests/', (_) => ok({...requestJson(id: 30), 'matched_workers_count': 1}, status: 201));
      h.backend.on('POST /requests/30/voice-note/',
          (_) => ok(voiceJson('/api/v1/requests/30/voice-note/'), status: 201));
      h.backend.on('GET /requests/30/', (_) => ok(requestJson(id: 30)));
      h.backend.on('GET /requests/30/offers/', (_) => ok(paged([])));
    });
    await tester.pumpAndSettle();
    expect(find.text('Only the worker you book will hear your voice note.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('voice-record')));
    await tester.tap(find.byKey(const Key('voice-record')));
    await tester.pump();
    expect(find.byKey(const Key('voice-recording')), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Recording… 0:03'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-stop')));
    await tester.pumpAndSettle();
    expect(find.text('Voice note (0:07)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-play')));
    await tester.pump();
    expect(FakePlayer.played.single.$2, 'audio/mp4');

    await tester.tap(find.byKey(const Key('worker-slot-12')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('req-title')), 'Fan repair again');
    await tester.enterText(find.byKey(const Key('req-description')), 'Same fan is making noise again.');
    await tester.enterText(find.byKey(const Key('req-address')), 'House 1, Street 2, Gulberg');
    await tester.ensureVisible(find.byKey(const Key('req-submit')));
    await tester.tap(find.byKey(const Key('req-submit')));
    await tester.pumpAndSettle();

    final post = h.backend.callsTo('POST /requests/30/voice-note/').single;
    final body = latin1.decode(post.bodyBytes);
    expect(body, contains('name="seconds"\r\n\r\n7'));
    expect(body, contains('name="audio"; filename="voice.m4a"'));
    expect(body, contains('ftypM4A'));
  });

  testWidgets('without the microphone the customer is told and nothing records', (tester) async {
    tall(tester);
    recorder.allowed = false;
    await pumpScreen(tester, const NewRequestScreen(workerId: 7, initialPin: LatLng(31.51, 74.34)), setup: (h) {
      h.backend.on('GET /services/categories/', (_) => ok(paged([])));
      h.backend.on('GET /workers/7/', (_) => ok(workerJson()));
      h.backend.on('GET /workers/7/slots/', (_) => ok([]));
    });
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('voice-record')));
    await tester.tap(find.byKey(const Key('voice-record')));
    await tester.pumpAndSettle();
    expect(find.text('Allow the microphone to record a voice note.'), findsOneWidget);
    expect(find.byKey(const Key('voice-recording')), findsNothing);
  });

  void bookingCommon(Harness h, Map<String, dynamic> booking) {
    h.backend.on('GET /bookings/21/', (_) => ok(booking));
    h.backend.on('GET /bookings/21/messages/', (_) => ok(paged([])));
    h.backend.on('POST /bookings/21/messages/read/', (_) => ok({}));
    h.backend.on('GET /payments/', (_) => ok(paged([])));
    h.backend.on('GET /requests/11/', (_) => ok(requestJson(bookingId: 21)));
  }

  testWidgets('the booked worker plays the voice note and calls the customer', (tester) async {
    tall(tester);
    final h = await pumpScreen(tester, const BookingDetailScreen(id: 21), role: 'worker', setup: (h) {
      bookingCommon(h, {
        ...bookingJson(status: 'confirmed'),
        'contact': {'customer_phone': '+923001234567', 'address': 'House 1, Gulberg'},
        'voice_note': voiceJson('/api/v1/bookings/21/voice-note/'),
      });
      h.backend.on('GET /bookings/21/voice-note/',
          (_) => http.Response.bytes(m4a, 200, headers: {'content-type': 'audio/mp4'}));
    });
    await tester.pumpAndSettle();
    expect(find.text("Customer's voice note"), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-note-toggle')));
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('GET /bookings/21/voice-note/'), hasLength(1), reason: 'downloaded with the login');
    expect(FakePlayer.played.single.$1, m4a);

    await tester.ensureVisible(find.byKey(const Key('booking-call')));
    await tester.tap(find.byKey(const Key('booking-call')));
    await tester.pumpAndSettle();
    expect(dialed.single.toString(), 'tel:+923001234567');
  });

  testWidgets('chat has a call button while the booking is active', (tester) async {
    await pumpScreen(tester, const ChatScreen(bookingId: 21), setup: (h) {
      bookingCommon(h, {...bookingJson(status: 'on_the_way'), 'contact': {'worker_phone': '+923009876543'}});
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-call')));
    await tester.pumpAndSettle();
    expect(dialed.single.toString(), 'tel:+923009876543');
  });

  testWidgets('no call button once the booking is over', (tester) async {
    await pumpScreen(tester, const ChatScreen(bookingId: 21), setup: (h) {
      bookingCommon(h, {...bookingJson(status: 'completed'), 'contact': null});
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-call')), findsNothing);
  });
}
