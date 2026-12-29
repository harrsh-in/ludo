import { describe, expect, it } from 'vitest';

import assetLinks from '../../../../web/public/.well-known/assetlinks.json';
import { goodVerdict } from '../../test/verdict';
import { findProblem, playSigningFingerprints, toKeyHash } from './verdict';

const good = goodVerdict('hash');
const playHash = toKeyHash(playSigningFingerprints[0] ?? '');
const withDetails = (details: object) => ({
  ...good,
  requestDetails: { ...good.requestDetails, ...details },
});
const withApp = (details: object) => ({
  ...good,
  appIntegrity: { ...good.appIntegrity, ...details },
});
const withDevice = (details: object) => ({
  ...good,
  deviceIntegrity: { ...good.deviceIntegrity, ...details },
});
const withPhone = (details: object) => ({
  ...good,
  environmentDetails: { ...good.environmentDetails, ...details },
});
const withActivity = (deviceActivityLevel: string) =>
  withDevice({ recentDeviceActivity: { deviceActivityLevel } });
const withScreenApps = (...appsDetected: string[]) =>
  withPhone({ appAccessRiskVerdict: { appsDetected } });

describe('findProblem', () => {
  it.each([
    ['', good],
    [
      ' with a padded certificate',
      withApp({ certificateSha256Digest: [`${playHash}=`] }),
    ],
    [
      ' where Play Protect has not scanned yet',
      withPhone({ playProtectVerdict: 'NO_DATA' }),
    ],
    [' with an overlay from Google Play', withScreenApps('KNOWN_OVERLAYS')],
    [' with up to 25 proofs an hour', withActivity('LEVEL_2')],
    [
      ' with a screen recorder from Google Play',
      withScreenApps('KNOWN_CAPTURING'),
    ],
    [
      ' where screen apps are not evaluated',
      withPhone({ appAccessRiskVerdict: {} }),
    ],
  ])(
    'finds nothing in a real app from Google Play on a real phone%s',
    (_name, payload) => {
      expect(findProblem(payload, 'hash')).toBeUndefined();
    },
  );

  it.each([
    ['a token Google did not make', null, 'token'],
    [
      'a token of another app',
      withDetails({ requestPackageName: 'other' }),
      'requestDetails.requestPackageName',
    ],
    ['another request', withDetails({ requestHash: 'other' }), 'requestHash'],
    [
      'a token older than 5 minutes',
      withDetails({ timestampMillis: String(Date.now() - 301_000) }),
      'age',
    ],
    [
      'an app Google Play does not know',
      withApp({ appRecognitionVerdict: 'UNRECOGNIZED_VERSION' }),
      'appIntegrity.appRecognitionVerdict',
    ],
    [
      'another package',
      withApp({ packageName: 'com.example.app' }),
      'appIntegrity.packageName',
    ],
    [
      'another certificate, such as the upload key',
      withApp({ certificateSha256Digest: ['other'] }),
      'appIntegrity.certificateSha256Digest',
    ],
    [
      'a weak device',
      withDevice({ deviceRecognitionVerdict: ['MEETS_BASIC_INTEGRITY'] }),
      'deviceIntegrity.deviceRecognitionVerdict',
    ],
    [
      'an app not licensed by Google Play',
      { ...good, accountDetails: { appLicensingVerdict: 'UNLICENSED' } },
      'accountDetails.appLicensingVerdict',
    ],
  ])('refuses %s', (_name, payload, field) => {
    expect(findProblem(payload, 'hash')).toEqual({
      code: 'INTEGRITY_FAILED',
      field,
    });
  });

  it.each([
    [
      'an emulator of a PC',
      withDevice({ deviceRecognitionVerdict: ['MEETS_VIRTUAL_INTEGRITY'] }),
      'PHONE_ONLY',
    ],
    [
      'Play Protect turned off',
      withPhone({ playProtectVerdict: 'POSSIBLE_RISK' }),
      'PLAY_PROTECT',
    ],
    [
      'harmful apps that Play Protect found',
      withPhone({ playProtectVerdict: 'MEDIUM_RISK' }),
      'PLAY_PROTECT',
    ],
    [
      'an unknown app that covers the screen',
      withScreenApps('UNKNOWN_OVERLAYS'),
      'OVERLAY_APP',
    ],
    [
      'no Android version',
      withDevice({ deviceAttributes: {} }),
      'INTEGRITY_UNAVAILABLE',
    ],
    [
      'an unknown app that sees the screen',
      withScreenApps('UNKNOWN_CAPTURING'),
      'RISKY_APP',
    ],
    [
      'an unknown app that controls the phone',
      withScreenApps('UNKNOWN_CONTROLLING'),
      'RISKY_APP',
    ],
    ['more than 25 proofs an hour', withActivity('LEVEL_3'), 'TOO_MANY_CHECKS'],
    [
      'no count of proofs',
      withActivity('UNEVALUATED'),
      'INTEGRITY_UNAVAILABLE',
    ],
    [
      'no Play Protect verdict',
      withPhone({ playProtectVerdict: 'UNEVALUATED' }),
      'INTEGRITY_UNAVAILABLE',
    ],
    [
      'no screen apps verdict, as when it is off in Play Console',
      withPhone({ appAccessRiskVerdict: undefined }),
      'INTEGRITY_UNAVAILABLE',
    ],
  ])('answers %s with %s', (_name, payload, code) => {
    expect(findProblem(payload, 'hash')).toMatchObject({ code });
  });

  const onAndroid = (sdkVersion: number, ...labels: string[]) =>
    withDevice({
      deviceRecognitionVerdict: ['MEETS_DEVICE_INTEGRITY', ...labels],
      deviceAttributes: { sdkVersion },
    });

  it.each([
    ['a new phone', onAndroid(33, 'MEETS_STRONG_INTEGRITY'), undefined],
    ['Android 12, whatever its updates', onAndroid(32), undefined],
    ['an Android 13 with old updates', onAndroid(33), 'OLD_SECURITY_UPDATE'],
  ])('asks strong integrity to erase a profile: %s', (_name, payload, code) => {
    expect(findProblem(payload, 'hash', true)?.code).toBe(code);
  });

  it('takes only keys that the app links know too', () => {
    const links = JSON.stringify(assetLinks);

    for (const fingerprint of playSigningFingerprints) {
      expect(links).toContain(fingerprint);
    }
  });
});
