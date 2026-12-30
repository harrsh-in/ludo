import {
  appPackage,
  playSigningFingerprints,
  toKeyHash,
} from '../modules/integrity/verdict';

// What Google says of a real app, for a request with [requestHash]. No strong integrity, so a phone with no security update passes.
export const goodVerdict = (requestHash: string) => ({
  requestDetails: {
    requestPackageName: appPackage,
    requestHash,
    timestampMillis: String(Date.now()),
  },
  appIntegrity: {
    appRecognitionVerdict: 'PLAY_RECOGNIZED',
    packageName: appPackage,
    certificateSha256Digest: playSigningFingerprints.map(toKeyHash),
  },
  deviceIntegrity: { deviceRecognitionVerdict: ['MEETS_DEVICE_INTEGRITY'] },
});
