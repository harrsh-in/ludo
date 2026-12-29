import {
  appPackage,
  minVersionCode,
  playSigningFingerprints,
  toKeyHash,
} from '../modules/integrity/verdict';

// What Google says of a real app, for a request with [requestHash].
export const goodVerdict = (requestHash: string) => ({
  requestDetails: {
    requestPackageName: appPackage,
    requestHash,
    timestampMillis: String(Date.now()),
  },
  appIntegrity: {
    appRecognitionVerdict: 'PLAY_RECOGNIZED',
    packageName: appPackage,
    versionCode: String(minVersionCode),
    certificateSha256Digest: playSigningFingerprints.map(toKeyHash),
  },
  deviceIntegrity: {
    deviceRecognitionVerdict: [
      'MEETS_DEVICE_INTEGRITY',
      'MEETS_STRONG_INTEGRITY',
    ],
    recentDeviceActivity: { deviceActivityLevel: 'LEVEL_1' },
  },
  accountDetails: { appLicensingVerdict: 'LICENSED' },
  environmentDetails: {
    playProtectVerdict: 'NO_ISSUES',
    appAccessRiskVerdict: { appsDetected: ['KNOWN_INSTALLED'] },
  },
});
