import { z } from 'zod';

// The application id of the Android app (mobile/android/app/build.gradle.kts).
export const appPackage = 'com.harrsh.ludo';

// The SHA-256 fingerprints of the keys of Google Play, which sign the app people install from there (Play Console > App signing). Never the upload key or a debug key.
export const playSigningFingerprints = [
  '7C:93:6D:02:0A:EB:FF:64:D4:67:DD:BC:6E:4D:D5:0B:0B:D6:74:57:71:F3:C9:DE:DC:49:F0:AC:A6:E8:52:36',
  '04:76:DA:5B:89:9A:4A:09:1F:DF:31:A4:DD:12:54:3B:D7:D5:14:C8:98:26:08:3D:F0:D9:69:81:A8:80:3A:9A',
  'D9:F1:33:87:A1:04:66:EE:75:99:5A:91:0D:AE:47:95:D1:98:D0:3B:38:72:6D:94:26:56:E3:4D:F2:30:F9:EF',
];

// A fingerprint as Google Play writes it: base64url with no padding.
export const toKeyHash = (fingerprint: string) =>
  Buffer.from(fingerprint.replaceAll(':', ''), 'hex').toString('base64url');

const playKeyHashes = new Set(playSigningFingerprints.map(toKeyHash));

// Why a proof is refused: the code the app gets, and the part of the verdict that caused it.
export interface Problem {
  code:
    | 'INTEGRITY_FAILED'
    | 'INTEGRITY_UNAVAILABLE'
    | 'OLD_SECURITY_UPDATE'
    | 'OVERLAY_APP'
    | 'PHONE_ONLY'
    | 'PLAY_PROTECT'
    | 'RISKY_APP'
    | 'TOO_MANY_CHECKS';
  field: string;
}

// Longer than a slow request takes, and too short to keep a token for later.
export const maxAgeMs = 5 * 60_000;

// The verdict of a real app, signed by Google Play and installed from it, on a real phone (https://developer.android.com/google/play/integrity/verdicts).
const verdictSchema = z.object({
  requestDetails: z.object({
    requestPackageName: z.literal(appPackage),
    requestHash: z.string(),
    timestampMillis: z.coerce.number(),
  }),
  appIntegrity: z.object({
    appRecognitionVerdict: z.literal('PLAY_RECOGNIZED'),
    packageName: z.literal(appPackage),
    // The docs of Google do not say whether it is padded.
    certificateSha256Digest: z
      .array(z.string())
      .refine((digests) =>
        digests.some((digest) => playKeyHashes.has(digest.replace(/=+$/u, ''))),
      ),
  }),
  deviceIntegrity: z.object({
    deviceRecognitionVerdict: z
      .array(z.string())
      .refine((verdicts) => verdicts.includes('MEETS_DEVICE_INTEGRITY')),
  }),
  accountDetails: z.object({ appLicensingVerdict: z.literal('LICENSED') }),
});

// An emulator of Google Play Games for PC. Online play is for phones and tablets.
const emulatorSchema = z.object({
  deviceIntegrity: z.object({
    deviceRecognitionVerdict: z
      .array(z.string())
      .refine((verdicts) => verdicts.includes('MEETS_VIRTUAL_INTEGRITY')),
  }),
});

// The optional verdicts, each turned on in Play Console. One that is missing or not evaluated fails this.
const riskSchema = z.object({
  deviceIntegrity: z.object({
    deviceRecognitionVerdict: z.array(z.string()),
    deviceAttributes: z.object({ sdkVersion: z.number() }),
    recentDeviceActivity: z.object({
      deviceActivityLevel: z.enum(['LEVEL_1', 'LEVEL_2', 'LEVEL_3', 'LEVEL_4']),
    }),
  }),
  environmentDetails: z.object({
    playProtectVerdict: z.enum([
      'NO_ISSUES',
      'NO_DATA',
      'POSSIBLE_RISK',
      'MEDIUM_RISK',
      'HIGH_RISK',
    ]),
    // Empty where Google does not evaluate it, such as on a device that is not a phone or tablet, so that passes.
    appAccessRiskVerdict: z.object({
      appsDetected: z.array(z.string()).default([]),
    }),
  }),
});

// More than 25 proofs in the last hour, which no person asks for.
const busyLevels = new Set(['LEVEL_3', 'LEVEL_4']);
// Off, or harmful apps found. On with no scan yet passes.
const riskyPlayProtect = new Set(['POSSIBLE_RISK', 'MEDIUM_RISK', 'HIGH_RISK']);
// Apps from outside Google Play that can see or control the screen, or draw over it. Those from Google Play or the phone maker pass, such as a screen recorder.
const riskyScreenApps = new Set(['UNKNOWN_CAPTURING', 'UNKNOWN_CONTROLLING']);
const overlayApps = 'UNKNOWN_OVERLAYS';
// From Android 13 on, strong integrity also means a security update within the last year.
const strongSdkVersion = 33;

const fieldOf = ({ issues }: z.ZodError) => issues[0]?.path.join('.') ?? '';

const failed = (field: string): Problem => ({
  code: 'INTEGRITY_FAILED',
  field,
});

// What the optional verdicts say against a real app, or undefined.
function findRisk(payload: unknown, needsStrong: boolean): Problem | undefined {
  const risk = riskSchema.safeParse(payload);
  if (!risk.success) {
    return { code: 'INTEGRITY_UNAVAILABLE', field: fieldOf(risk.error) };
  }
  const { deviceIntegrity, environmentDetails } = risk.data;
  const { appAccessRiskVerdict, playProtectVerdict } = environmentDetails;
  if (riskyPlayProtect.has(playProtectVerdict)) {
    return { code: 'PLAY_PROTECT', field: 'playProtectVerdict' };
  }
  const { appsDetected } = appAccessRiskVerdict;
  if (appsDetected.some((apps) => riskyScreenApps.has(apps))) {
    return { code: 'RISKY_APP', field: 'appAccessRiskVerdict' };
  }
  if (appsDetected.includes(overlayApps)) {
    return { code: 'OVERLAY_APP', field: 'appAccessRiskVerdict' };
  }
  if (
    needsStrong &&
    deviceIntegrity.deviceAttributes.sdkVersion >= strongSdkVersion &&
    !deviceIntegrity.deviceRecognitionVerdict.includes('MEETS_STRONG_INTEGRITY')
  ) {
    return { code: 'OLD_SECURITY_UPDATE', field: 'deviceRecognitionVerdict' };
  }
  return busyLevels.has(
    deviceIntegrity.recentDeviceActivity.deviceActivityLevel,
  )
    ? { code: 'TOO_MANY_CHECKS', field: 'recentDeviceActivity' }
    : undefined;
}

// What is not good in what Google read from a token, or undefined. [needsStrong] is for what erases the profile.
export function findProblem(
  payload: unknown,
  requestHash: string,
  needsStrong = false,
): Problem | undefined {
  if (emulatorSchema.safeParse(payload).success) {
    return { code: 'PHONE_ONLY', field: 'deviceRecognitionVerdict' };
  }
  const verdict = verdictSchema.safeParse(payload);
  if (!verdict.success) {
    // Empty for null, which a token that Google did not make gives.
    return failed(fieldOf(verdict.error) || 'token');
  }
  const { requestDetails } = verdict.data;
  if (requestDetails.requestHash !== requestHash) {
    return failed('requestHash');
  }
  return Date.now() - requestDetails.timestampMillis > maxAgeMs
    ? failed('age')
    : findRisk(payload, needsStrong);
}
