// The address of the API. The bundle for Google Play is built with no flag, so it always gets the real server. scripts/dev.sh passes the local one.
final apiUrl = Uri.parse(
  const String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://api-ludo.harrsh.com',
  ),
);
