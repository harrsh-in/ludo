// The code of an online game (docs/ONLINE.md): digits as text, as it can start with 0.
const codeLength = 6;
// Its name in the address of a link to a game.
const codeParameter = 'code';
final _code = RegExp('^[0-9]{$codeLength}\$');

bool isGameCode(String code) => _code.hasMatch(code);
