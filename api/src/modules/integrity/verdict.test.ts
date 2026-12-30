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

describe('findProblem', () => {
  it.each([
    ['', good],
    [
      ' with a padded certificate',
      withApp({ certificateSha256Digest: [`${playHash}=`] }),
    ],
    [
      ', whatever else Google says about the phone',
      {
        ...good,
        accountDetails: { appLicensingVerdict: 'UNLICENSED' },
        environmentDetails: {
          playProtectVerdict: 'POSSIBLE_RISK',
          appAccessRiskVerdict: { appsDetected: ['UNKNOWN_CONTROLLING'] },
        },
      },
    ],
  ])('finds nothing in a real app on a certified phone%s', (_name, payload) => {
    expect(findProblem(payload, 'hash')).toBeUndefined();
  });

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
      {
        ...good,
        deviceIntegrity: {
          deviceRecognitionVerdict: ['MEETS_BASIC_INTEGRITY'],
        },
      },
      'deviceIntegrity.deviceRecognitionVerdict',
    ],
  ])('refuses %s', (_name, payload, field) => {
    expect(findProblem(payload, 'hash')).toEqual({
      code: 'INTEGRITY_FAILED',
      field,
    });
  });

  it('takes only keys that the app links know too', () => {
    const links = JSON.stringify(assetLinks);

    for (const fingerprint of playSigningFingerprints) {
      expect(links).toContain(fingerprint);
    }
  });
});
