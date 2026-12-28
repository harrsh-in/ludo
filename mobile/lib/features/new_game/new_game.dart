import 'package:ludo/engine/seat.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:ludo/features/new_game/bot_names.dart';

// One player of the game being set up.
class Player {
  const Player({
    required this.defaultName,
    required this.name,
    this.botName = '',
    this.isBot = false,
    this.color,
  });

  // Used when the name is left blank.
  final String defaultName;
  final String name;
  final String botName;
  final bool isBot;
  // What a person picked. A bot holds none: see NewGame.colorOf.
  final SeatColor? color;

  Player copyWith({required SeatColor? color, String? name, bool? isBot}) =>
      Player(
        defaultName: defaultName,
        name: name ?? this.name,
        botName: botName,
        isBot: isBot ?? this.isBot,
        color: color,
      );
}

// Who plays, before the game starts. The first player is the one of this phone and is never a bot.
class NewGame {
  const NewGame(this.players);

  // [botNames] gives the number of other players. All of them start as bots.
  factory NewGame.start(String playerName, List<String> botNames) => NewGame([
    Player(defaultName: playerName, name: playerName),
    for (final (index, botName) in botNames.indexed)
      Player(
        defaultName: 'Player ${index + 2}',
        name: 'Player ${index + 2}',
        botName: botName,
        isBot: true,
      ),
  ]);

  final List<Player> players;

  bool get canStart =>
      players.every((player) => player.isBot || player.color != null);

  String nameOf(int index) {
    final Player(:isBot, :botName, :name, :defaultName) = players[index];
    if (!isBot) return name.trim().isEmpty ? defaultName : name.trim();
    // A bot gives up its name only while a person has it, and then takes one that no other bot holds (user choice).
    final taken = {
      for (final (other, player) in players.indexed)
        if (!player.isBot) nameOf(other).toLowerCase(),
    };
    bool isFree(String candidate) => !taken.contains(candidate.toLowerCase());
    if (isFree(botName)) return botName;
    final held = {
      for (final player in players)
        if (player.isBot) player.botName,
    };
    final lostBefore = players
        .take(index)
        .where((other) => other.isBot && !isFree(other.botName))
        .length;
    return botNames
        .where((spare) => isFree(spare) && !held.contains(spare))
        .elementAt(lostBefore);
  }

  // The person who picked [color].
  int? ownerOf(SeatColor color) {
    final index = players.indexWhere((player) => player.color == color);
    return index < 0 ? null : index;
  }

  // A person has the color they picked. Bots get what is left, in turn order, once every person has picked.
  SeatColor? colorOf(int index) {
    final player = players[index];
    if (!player.isBot) return player.color;
    if (!canStart) return null;
    final botsBefore = players.take(index).where((other) => other.isBot).length;
    return SeatColor.values
        .where((color) => ownerOf(color) == null)
        .elementAt(botsBefore);
  }

  // The seats of the match. Only a game that can start has a color for everyone.
  List<Seat> get seats => [
    for (final (index, player) in players.indexed)
      if (colorOf(index) case final color?)
        Seat(color: color, name: nameOf(index), isBot: player.isBot),
  ];

  NewGame rename(int index, String name) => _replace(
    index,
    players[index].copyWith(name: name, color: players[index].color),
  );

  NewGame pick(int index, SeatColor? color) =>
      _replace(index, players[index].copyWith(color: color));

  // A change of hands frees the color.
  NewGame setBot(int index, {required bool isBot}) =>
      _replace(index, players[index].copyWith(isBot: isBot, color: null));

  NewGame _replace(int index, Player player) =>
      NewGame([...players]..[index] = player);
}
