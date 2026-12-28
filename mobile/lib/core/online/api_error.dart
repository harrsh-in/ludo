// Something online that did not work, named by the code of docs/ONLINE.md.
class ApiError implements Exception {
  const ApiError(this.code);

  // No answer of the server that can be read.
  static const noNetwork = 'NO_NETWORK';
  static const signedOut = 'SIGNED_OUT';
  static const updateRequired = 'UPDATE_REQUIRED';
  static const tooManyRequests = 'TOO_MANY_REQUESTS';
  static const inAMatch = 'IN_A_MATCH';
  static const removed = 'REMOVED';
  static const matchNotFound = 'MATCH_NOT_FOUND';
  // Not of the server: the close code of a socket that another one replaced.
  static const replaced = 'REPLACED';

  final String code;
}
