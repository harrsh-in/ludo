// The server of online play. A build against a local server sets API_ADDRESS (scripts/dev.sh --local-api).
const apiAddress = String.fromEnvironment(
  'API_ADDRESS',
  defaultValue: 'https://api-ludo.harrsh.com',
);
