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
  code: 'INTEGRITY_FAILED' | 'TOO_MANY_CHECKS';
  field: string;
}

// Longer than a slow request takes, and too short to keep a token for later.
export const maxAgeMs = 5 * 60_000;

// The verdict of a real app, signed by Google Play, on a certified phone (https://developer.android.com/google/play/integrity/verdicts).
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
});

const fieldOf = ({ issues }: z.ZodError) => issues[0]?.path.join('.') ?? '';

const failed = (field: string): Problem => ({
  code: 'INTEGRITY_FAILED',
  field,
});

// What is not good in what Google read from a token, or undefined.
export function findProblem(
  payload: unknown,
  requestHash: string,
): Problem | undefined {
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
    : undefined;
}
