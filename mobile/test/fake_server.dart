import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ludo/core/online/api_client.dart';
import 'package:ludo/core/online/online_socket.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/engine/ludo_match.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/engine/turn_phase.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';

const matchId = 'match-1';
// This phone, and the friend it plays with.
const me = 'me';
const friend = 'friend';

// A phone that already has an online profile.
const signedIn = {
  'online_session': '{"token":"secret","playerId":"me","name":"Kabir"}',
};

// What the server says of the open game of this phone.
Map<String, Object?> openMatch({bool isStarted = true, bool isHost = true}) => {
  'matchId': matchId,
  'isStarted': isStarted,
  'isHost': isHost,
};

// The server of online play as a test runs it: what it answers to requests, and its sockets.
class FakeServer {
  FakeServer() {
    httpClient = MockClient(_answer);
    openSocket = (address, token) {
      final socket = FakeSocket(address, token);
      sockets.add(socket);
      return socket;
    };
    readPlayGamesCode = () async => playGamesCode;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('ludo/integrity'), (
          call,
        ) async {
          integrityCalls.add(call);
          return integrityAnswer();
        });
  }

  // What Google Play was asked for, and what it answers to each.
  final integrityCalls = <MethodCall>[];
  String? Function() integrityAnswer = () => 'proof';

  // Null while the phone is not signed in to Play Games.
  String? playGamesCode;

  // What was asked, as "METHOD /path", with the body of each.
  final requests = <String>[];
  final bodies = <Object?>[];
  // The proof that came with each request, if one did.
  final proofs = <String?>[];
  final sockets = <FakeSocket>[];
  // No network: every request fails.
  var isDown = false;
  // How long an answer takes, by request.
  final delays = <String, Duration>{};
  // The answer to each request, taken in turn when there are more than one. The last one stays.
  final answers = <String, List<(int, Object?)>>{
    'POST /players': [
      (
        201,
        {
          'token': 'secret',
          'player': {'id': me, 'name': 'Kabir', 'hasPlayGames': false},
        },
      ),
    ],
    'POST /matches': [
      (201, {'matchId': matchId}),
    ],
    'POST /matches/join': [
      (200, {'matchId': matchId}),
    ],
    'GET /matches/current': [(200, openMatch())],
    'PATCH /players/me': [(200, <String, Object?>{})],
  };

  FakeSocket get socket => sockets.last;

  void answer(String request, int status, [Object? body]) =>
      answers[request] = [(status, body)];

  void refuse(String request, int status, String code) =>
      answer(request, status, {'code': code, 'message': 'No'});

  Future<http.Response> _answer(http.Request request) async {
    final asked = '${request.method} ${request.url.path}';
    requests.add(asked);
    proofs.add(request.headers['x-integrity-token']);
    bodies.add(request.body.isEmpty ? null : jsonDecode(request.body));
    if (isDown) throw http.ClientException('no network');
    if (delays[asked] case final delay?) await Future<void>.delayed(delay);
    final queue = answers[asked] ?? [(404, null)];
    final (status, body) = queue.length > 1 ? queue.removeAt(0) : queue.first;
    return http.Response(
      body == null
          ? ''
          : body is String
          ? body
          : jsonEncode(body),
      status,
    );
  }
}

class FakeSocket implements OnlineSocket {
  FakeSocket(this.address, this.token);

  final String address;
  final String token;
  // What the phone sent.
  final sent = <Object?>[];
  var isClosed = false;
  final _messages = StreamController<Object?>();

  @override
  Stream<Object?> get messages => _messages.stream;

  @override
  int? closeCode;

  @override
  void send(String message) => sent.add(jsonDecode(message));

  @override
  void close() {
    isClosed = true;
    unawaited(_messages.close());
  }

  void say(Object? message) => _messages.add(jsonEncode(message));

  // The server, or the network, ends it.
  void end([int? code]) {
    closeCode = code;
    unawaited(_messages.close());
  }

  void fail() {
    _messages.addError(Exception('lost'));
    end();
  }
}

Map<String, Object?> person(
  String id,
  String name, {
  SeatColor? color,
  bool isOnline = true,
}) => {
  'playerId': id,
  'name': name,
  'color': color?.code,
  'isOnline': isOnline,
};

Map<String, Object?> lobby(
  List<Map<String, Object?>> people, {
  String hostId = me,
  String code = '012345',
}) => {'type': 'lobby', 'code': code, 'hostId': hostId, 'people': people};

// This phone plays Red and the friend Green, unless given.
final twoPeople = [
  person(me, 'Kabir', color: SeatColor.red),
  person(friend, 'Rohan', color: SeatColor.green),
];

Map<String, Object?> turn(
  LudoMatch match, {
  TurnPhase phase = TurnPhase.waitingForRoll,
  int version = 1,
  LudoMatch? after,
  int? token,
  int? die,
  int? waitMs,
  int? timeLeftMs,
  bool isBotPlaying = false,
  String hostId = me,
  List<Map<String, Object?>>? people,
}) => {
  'type': 'turn',
  'version': version,
  'phase': phase.name,
  'match': match,
  'after': after,
  'token': token,
  'die': die ?? match.die,
  'waitMs': waitMs,
  'timeLeftMs': timeLeftMs,
  'isBotPlaying': isBotPlaying,
  'hostId': hostId,
  'people': people ?? twoPeople,
};

// The server says [message], and the screen shows it.
Future<void> hear(
  WidgetTester tester,
  FakeServer server,
  Object? message,
) async {
  server.socket.say(message);
  await tester.pumpAndSettle();
}

// The app opened on an online game, through the card on Home, with [first] as what the server says.
Future<FakeServer> openOnline(
  WidgetTester tester,
  Object? first, {
  Size screen = const Size(360, 640),
  bool isStill = true,
}) async {
  final server = FakeServer();
  useStorage(savedName, signedIn);
  await startApp(tester, screen: screen, isStill: isStill);
  await tester.ensureVisible(find.byTooltip('Continue'));
  // Not tap, as the spinner of the screen never settles with animations on.
  await tester.tap(find.byTooltip('Continue'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  if (first != null) {
    server.socket.say(first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  return server;
}

// Closes the app, so no timer of it is left.
Future<void> closeApp(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox());
