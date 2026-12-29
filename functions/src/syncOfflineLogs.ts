import { onCall, HttpsError } from 'firebase-functions/v2/https';
import {
  getFirestore,
  FieldValue,
  Timestamp,
} from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';

const USERS = 'users';
const ACTION_LOG = 'actionLog';
const CUSTOM_ACTIONS = 'customActions';
const DAILY_SUMMARIES = 'dailySummaries';
const ACTION_LIBRARY = 'actionLibrary';

export const MAX_LOG_AGE_DAYS = 30;
export const MAX_LOGS_PER_CALL = 200;
const DAY_MS = 24 * 60 * 60 * 1000;
const HOUR_MS = 60 * 60 * 1000;
// A local day starts at most 14 h before and ends 36 h after its UTC start.
const DAY_EARLIEST_MS = 14 * HOUR_MS;
const DAY_LATEST_MS = 36 * HOUR_MS;
// One sync per user in this time, so a call cannot be repeated at will.
export const MIN_SYNC_GAP_MS = 10 * 1000;
const SYNC_STATE = 'syncState';
const SYNC_STATE_DOC = 'offlineLogs';
// Firestore's Timestamp range, 0001-01-01 to 9999-12-31.
const MIN_TS_MS = -62135596800000;
const MAX_TS_MS = 253402300799999;

// The categories validCategoryMap allows in a daily summary.
const CATEGORIES = [
  'recycling', 'transport', 'food', 'energy', 'consumption', 'water',
  'community', 'advocacy', 'learning',
];
// The validSummary bounds.
const MAX_SUMMARY_GOALS = 100000;
const MAX_SUMMARY_POINTS = 100000000;
const MAX_SUMMARY_CO2 = 1000000000;

const SDGS = Array.from({ length: 17 }, (_, i) => `${i + 1}`);
const ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;
const DAY_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

const USER_KEYS = [
  'points', 'level', 'currentStreak', 'longestStreak', 'lastActionDay',
  'lastActionUtcOffsetMinutes', 'totalCo2Grams', 'totalActionsCount',
  'sdgStats', 'categoryActionCounts', 'uniqueActionIds', 'mascots', 'egg',
  'eggPendingDiscovery', 'eggPendingDiscoverySince',
  'challengeCompletedDate', 'challengeStreak', 'challengesCompleted',
  'recentChallengeIds', 'unlockedFactDates', 'activeMultiDayChallenge',
  'completedMultiDayChallenges',
];
// Score fields that never decrease (userUpdateOk).
const MONOTONIC: Record<string, number> = {
  points: 0,
  longestStreak: 0,
  totalCo2Grams: 0,
  totalActionsCount: 0,
  challengesCompleted: 0,
};

/**
 * Actions whose CO2 value covers a year or more. Mirrors
 * lifetimeSavingActionIds in the app: no CO2 in the daily summary.
 */
const LIFETIME_SAVING_ACTION_IDS = new Set([
  'electric_car_purchase',
  'used_car_purchase',
  'install_led_bulb',
  'fix_leak',
  'install_rain_collector',
]);

type Data = Record<string, unknown>;

export interface SyncLog {
  id: string;
  actionId: string;
  actionName: string;
  category: string;
  points: number;
  co2Grams: number;
  loggedAt: Timestamp;
  note?: string | null;
  relatedSdgs: string[];
  day: string;
}

export interface CallerAuth {
  uid: string;
  token: Data;
}

/** Replaces every `{"__ts": ms}` with a Firestore Timestamp. */
export function decodeTimestamps(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(decodeTimestamps);
  if (value !== null && typeof value === 'object') {
    const map = value as Data;
    const keys = Object.keys(map);
    if (keys.length === 1 && keys[0] === '__ts') {
      const ms = map.__ts;
      if (typeof ms !== 'number' || !Number.isInteger(ms) ||
          ms < MIN_TS_MS || ms > MAX_TS_MS) {
        throw new HttpsError('invalid-argument', 'Bad timestamp.');
      }
      return Timestamp.fromMillis(ms);
    }
    return Object.fromEntries(
      keys.map((k) => [k, decodeTimestamps(map[k])]),
    );
  }
  return value;
}

/** Mirrors isVerifiedUser() in firestore.rules. */
export function isVerifiedUser(token: Data): boolean {
  const firebase = token.firebase as Data | undefined;
  if (firebase === undefined) return true;
  const provider = firebase.sign_in_provider;
  return (
    provider === 'google.com' ||
    provider === 'apple.com' ||
    token.email_verified === true
  );
}

const isInt = (v: unknown, min: number, max: number): v is number =>
  typeof v === 'number' && Number.isInteger(v) && v >= min && v <= max;
const isStr = (v: unknown, min: number, max: number): v is string =>
  typeof v === 'string' && v.length >= min && v.length <= max;
const isMap = (v: unknown): v is Data =>
  v !== null && typeof v === 'object' && !Array.isArray(v) &&
  !(v instanceof Timestamp);
const isList = (v: unknown, max: number): v is unknown[] =>
  Array.isArray(v) && v.length <= max;
const isSdgList = (v: unknown): boolean =>
  isList(v, 17) && v.every((s) => SDGS.includes(s as string));
const onlyKeys = (m: Data, allowed: string[]): boolean =>
  Object.keys(m).every((k) => allowed.includes(k));

/** Deep equality of stored values, with times compared to the millisecond. */
function sameValue(a: unknown, b: unknown): boolean {
  if (a instanceof Timestamp) {
    return b instanceof Timestamp && a.toMillis() === b.toMillis();
  }
  if (Array.isArray(a)) {
    return Array.isArray(b) && a.length === b.length &&
      a.every((v, i) => sameValue(v, b[i]));
  }
  if (isMap(a)) {
    return isMap(b) && Object.keys(a).length === Object.keys(b).length &&
      Object.keys(a).every((k) => k in b && sameValue(a[k], b[k]));
  }
  return (a ?? null) === (b ?? null);
}

/** UTC start of a `yyyy-MM-dd` day; null when it is no calendar day. */
function dayStartMs(day: unknown): number | null {
  if (typeof day !== 'string' || !DAY_PATTERN.test(day)) return null;
  const ms = Date.parse(`${day}T00:00:00Z`);
  if (Number.isNaN(ms)) return null;
  return new Date(ms).toISOString().slice(0, 10) === day ? ms : null;
}

/** The field shape of validLogCreate, plus the offline-sync window. */
function logShapeError(log: Data, nowMs: number): string | null {
  const allowed = [
    'id', 'actionId', 'actionName', 'category', 'points', 'loggedAt',
    'co2Grams', 'note', 'relatedSdgs', 'day',
  ];
  if (!onlyKeys(log, allowed)) return 'unknown-field';
  if (!isStr(log.actionId, 1, 200)) return 'actionId';
  if (!isStr(log.actionName, 1, 500)) return 'actionName';
  if (!CATEGORIES.includes(log.category as string)) return 'category';
  if (!isInt(log.points, 0, 10000)) return 'points';
  if (!isInt(log.co2Grams, 0, Number.MAX_SAFE_INTEGER)) return 'co2Grams';
  if (log.note !== undefined && log.note !== null && !isStr(log.note, 0, 200)) {
    return 'note';
  }
  if (log.relatedSdgs !== undefined && !isSdgList(log.relatedSdgs)) {
    return 'relatedSdgs';
  }
  if (!(log.loggedAt instanceof Timestamp)) return 'loggedAt';
  const at = log.loggedAt.toMillis();
  if (at <= nowMs - MAX_LOG_AGE_DAYS * DAY_MS) return 'expired';
  if (at >= nowMs + DAY_MS) return 'future';
  const dayStart = dayStartMs(log.day);
  if (
    dayStart === null ||
    at < dayStart - DAY_EARLIEST_MS ||
    at > dayStart + DAY_LATEST_MS
  ) {
    return 'day';
  }
  return null;
}

/** Mirrors validCustomAction in firestore.rules. */
function validCustomAction(a: Data): boolean {
  return (
    onlyKeys(a, ['name', 'co2Grams', 'points', 'category', 'relatedSdgs']) &&
    isStr(a.name, 1, 500) &&
    isInt(a.co2Grams, 0, 100000000) &&
    isInt(a.points, 0, 10000) &&
    (a.category === undefined || isStr(a.category, 0, 100)) &&
    (a.relatedSdgs === undefined || isSdgList(a.relatedSdgs))
  );
}

const matches = (log: Data, def: Data | undefined): boolean =>
  def !== undefined &&
  log.points === def.points &&
  log.co2Grams === (def.co2Grams ?? 0);

/** Mirrors the scoringFieldsOk checks for one scoring field. */
function userFieldOk(key: string, v: unknown): boolean {
  switch (key) {
    case 'points': return isInt(v, 0, 1000000000);
    case 'level': return isInt(v, 1, 1000);
    case 'currentStreak':
    case 'longestStreak':
    case 'challengeStreak': return isInt(v, 0, 40000);
    case 'totalCo2Grams': return isInt(v, 0, 100000000000);
    case 'totalActionsCount':
    case 'challengesCompleted': return isInt(v, 0, 10000000);
    case 'lastActionDay': return v === '' || dayStartMs(v) !== null;
    case 'lastActionUtcOffsetMinutes': return isInt(v, -720, 840);
    case 'sdgStats': return isMap(v) && onlyKeys(v, SDGS);
    case 'categoryActionCounts':
    case 'activeMultiDayChallenge': return isMap(v);
    case 'uniqueActionIds': return isList(v, 2000);
    case 'mascots': return isList(v, 20);
    case 'unlockedFactDates': return isList(v, 40000);
    case 'recentChallengeIds': return isList(v, 7);
    case 'completedMultiDayChallenges': return isList(v, 1000);
    case 'challengeCompletedDate': return isStr(v, 0, 10);
    case 'eggPendingDiscovery': return typeof v === 'boolean';
    case 'eggPendingDiscoverySince':
      return v === null || v instanceof Timestamp;
    case 'egg':
      return v === null || (
        isMap(v) &&
        onlyKeys(v, [
          'receivedAt', 'hatchingStreakDays', 'lastHatchingActivityDate',
        ]) &&
        v.receivedAt instanceof Timestamp &&
        isInt(v.hatchingStreakDays ?? 0, 0, 30) &&
        (v.lastHatchingActivityDate == null ||
          v.lastHatchingActivityDate instanceof Timestamp)
      );
    default: return false;
  }
}

/** The stored levels where [user] sends lower ones, from an older curve. */
function keptLevels(old: Data, user: Data): Data {
  const higher = (stored: unknown, sent: unknown) =>
    typeof stored === 'number' && !((sent as number) >= stored) ? stored : sent;
  const kept: Data = {};
  if ('level' in user) kept.level = higher(old.level, user.level);
  if ('mascots' in user) {
    const stored = ((old.mascots as unknown[]) ?? []).filter(isMap);
    kept.mascots = (user.mascots as unknown[]).map((m) => {
      const was = isMap(m) ? stored.find((s) => s.id === m.id) : undefined;
      if (!isMap(m) || was === undefined) return m;
      return {
        ...m,
        ...(typeof was.mascotLevel === 'number'
          ? { mascotLevel: higher(was.mascotLevel, m.mascotLevel) }
          : {}),
        ...(was.isFullyEvolved === true ? { isFullyEvolved: true } : {}),
      };
    });
  }
  return kept;
}

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function summaryFor(
  day: string,
  base: Data | undefined,
  logs: SyncLog[],
  now: Timestamp,
): Data {
  const sdgs = new Set<number>((base?.completedSdgs as number[]) ?? []);
  const categories = new Map<string, number>(
    Object.entries((base?.categoryCo2Grams as Record<string, number>) ?? {}),
  );
  let goalCount = (base?.goalCount as number) ?? 0;
  let totalPoints = (base?.totalPoints as number) ?? 0;
  let totalCo2Grams = (base?.totalCo2Grams as number) ?? 0;
  const over: SyncLog[] = [];
  for (const log of logs) {
    const co2Grams =
      LIFETIME_SAVING_ACTION_IDS.has(log.actionId) ? 0 : log.co2Grams;
    if (goalCount + 1 > MAX_SUMMARY_GOALS ||
        totalPoints + log.points > MAX_SUMMARY_POINTS ||
        totalCo2Grams + co2Grams > MAX_SUMMARY_CO2) {
      over.push(log);
      continue;
    }
    goalCount += 1;
    totalPoints += log.points;
    totalCo2Grams += co2Grams;
    categories.set(
      log.category,
      (categories.get(log.category) ?? 0) + co2Grams,
    );
    for (const sdg of log.relatedSdgs ?? []) {
      const n = Number.parseInt(sdg, 10);
      if (!Number.isNaN(n)) sdgs.add(n);
    }
  }
  if (over.length > 0) {
    const message = `Summary of ${day} is over its limit.`;
    throw new HttpsError('invalid-argument', message, {
      rejected: over.map((l) => ({ id: l.id, reason: 'summary-limit' })),
    });
  }
  return {
    date: day,
    goalCount,
    completedSdgs: [...sdgs],
    totalPoints,
    totalCo2Grams,
    categoryCo2Grams: Object.fromEntries(categories),
    createdAt: base?.createdAt ?? now,
    updatedAt: now,
  };
}

/**
 * Writes logs made offline, with the user update the client folded
 * from them, in one transaction. The Admin SDK skips the rules, so
 * every check here mirrors firestore.rules for the fields it writes.
 */
export async function handleSyncOfflineLogs(
  db: FirebaseFirestore.Firestore,
  auth: CallerAuth | undefined,
  rawData: unknown,
  nowMs: number = Date.now(),
): Promise<{ ok: true }> {
  if (!auth?.uid) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }
  if (!isVerifiedUser(auth.token)) {
    throw new HttpsError('permission-denied', 'Email is not verified.');
  }
  if (!isMap(rawData)) invalid('Bad request.');
  const rawLogs = rawData.logs;
  if (!Array.isArray(rawLogs) || rawLogs.length < 1 ||
      rawLogs.length > MAX_LOGS_PER_CALL) {
    invalid('Bad logs.');
  }
  const data = decodeTimestamps({ ...rawData, logs: [] }) as Data;
  const { baseCount, user, customActions, base } = data;
  if (!isInt(baseCount, 0, 10000000)) invalid('Bad baseCount.');
  if (!isMap(user)) invalid('Bad user.');
  // The user fields the client folded from; older clients send none.
  if (base !== undefined && !isMap(base)) invalid('Bad base.');
  if (customActions !== undefined && !isList(customActions, MAX_LOGS_PER_CALL)) {
    invalid('Bad customActions.');
  }
  // A failure one log causes names that log, so the client drops only it.
  const rejectedEarly: { id: string; reason: string }[] = [];
  const entries: Data[] = [];
  const seen = new Set<string>();
  for (const raw of rawLogs) {
    const id = isMap(raw) ? raw.id : undefined;
    if (typeof id !== 'string') invalid('Bad log id.');
    if (!ID_PATTERN.test(id)) {
      rejectedEarly.push({ id, reason: 'id' });
    } else if (seen.has(id)) {
      rejectedEarly.push({ id, reason: 'duplicate' });
    } else {
      seen.add(id);
      try {
        entries.push(decodeTimestamps(raw) as Data);
      } catch (err) {
        if (!(err instanceof HttpsError)) throw err;
        rejectedEarly.push({ id, reason: 'timestamp' });
      }
    }
  }
  // A bad template is dropped; a log that needs it fails as a mismatch.
  const templates = new Map<string, Data>();
  for (const t of (customActions) ?? []) {
    if (!isMap(t) || typeof t.id !== 'string' || !ID_PATTERN.test(t.id)) {
      continue;
    }
    const { id, ...rest } = t;
    templates.set(id, rest);
  }
  // Everything that needs no read is checked before the transaction.
  const malformed = entries
    .map((log) => ({ id: log.id as string, reason: logShapeError(log, nowMs) }))
    .filter((r): r is { id: string; reason: string } =>
      r.reason !== null && r.reason !== 'expired');
  if (rejectedEarly.length + malformed.length > 0) {
    throw new HttpsError('invalid-argument', 'Logs rejected.', {
      rejected: [...rejectedEarly, ...malformed],
    });
  }
  for (const [key, value] of Object.entries(user)) {
    if (!USER_KEYS.includes(key)) invalid(`Forbidden user field ${key}.`);
    if (!userFieldOk(key, value)) invalid(`Bad user field ${key}.`);
  }

  const userRef = db.collection(USERS).doc(auth.uid);
  const logRefs = entries.map((l) =>
    userRef.collection(ACTION_LOG).doc(l.id as string));
  const limitRef = userRef.collection(SYNC_STATE).doc(SYNC_STATE_DOC);
  const actionIds = [...new Set(entries.map((l) => l.actionId as string))]
    .filter((id) => ID_PATTERN.test(id));
  const days = [...new Set(entries.map((l) => l.day as string))];

  let attempt = 0;
  await db.runTransaction(async (tx) => {
    attempt++;
    const libraryRefs = actionIds.map((id) =>
      db.collection(ACTION_LIBRARY).doc(id));
    const customRefs = actionIds.map((id) =>
      userRef.collection(CUSTOM_ACTIONS).doc(id));
    const summaryRefs = days.map((d) =>
      userRef.collection(DAILY_SUMMARIES).doc(d));
    const snaps = await tx.getAll(
      userRef, limitRef, ...logRefs, ...libraryRefs, ...customRefs,
      ...summaryRefs,
    );
    let i = 0;
    const take = (n: number) => snaps.slice(i, (i += n));
    const [userSnap, limitSnap] = take(2);
    const logSnaps = take(logRefs.length);
    const librarySnaps = take(libraryRefs.length);
    const customSnaps = take(customRefs.length);
    const summarySnaps = take(summaryRefs.length);

    const existing = logSnaps.filter((s) => s.exists).map((s) => s.id);
    // The SDK reruns the callback when a commit's answer was lost.
    if (attempt > 1 && existing.length === logRefs.length) return;
    if (existing.length > 0) {
      throw new HttpsError('failed-precondition', 'Logs already exist.', {
        reason: 'existing',
        ids: existing,
      });
    }
    if (!userSnap.exists) {
      throw new HttpsError('failed-precondition', 'No user document.');
    }
    const old = userSnap.data() ?? {};
    const oldCount = (old.totalActionsCount as number | undefined) ?? 0;
    if (oldCount !== baseCount ||
        (base !== undefined &&
          Object.entries(base).some(([k, v]) => !sameValue(old[k], v)))) {
      throw new HttpsError('failed-precondition', 'Stale base.', {
        reason: 'stale-base',
      });
    }

    const lastSync: unknown = limitSnap.data()?.lastSyncAt;
    if (lastSync instanceof Timestamp &&
        Math.abs(nowMs - lastSync.toMillis()) < MIN_SYNC_GAP_MS) {
      throw new HttpsError('resource-exhausted', 'Synced a moment ago.');
    }

    const library = new Map<string, Data>();
    librarySnaps.forEach((s, k) => {
      if (s.exists) library.set(actionIds[k], s.data() ?? {});
    });
    const storedTemplates = new Map<string, Data>();
    customSnaps.forEach((s, k) => {
      if (s.exists) storedTemplates.set(actionIds[k], s.data() ?? {});
    });

    const rejected: { id: string; reason: string }[] = [];
    const newTemplates = new Map<string, Data>();
    for (const log of entries) {
      const id = log.id as string;
      const shape = logShapeError(log, nowMs);
      if (shape !== null) {
        rejected.push({ id, reason: shape });
        continue;
      }
      const actionId = log.actionId as string;
      // A stored template is immutable and wins over the payload.
      let custom = storedTemplates.get(actionId);
      if (custom === undefined) {
        const sent = templates.get(actionId);
        if (sent !== undefined && validCustomAction(sent)) {
          custom = sent;
          newTemplates.set(actionId, sent);
        }
      }
      if (!matches(log, library.get(actionId)) && !matches(log, custom)) {
        rejected.push({ id, reason: 'mismatch' });
      }
    }
    if (rejected.length > 0) {
      throw new HttpsError('invalid-argument', 'Logs rejected.', { rejected });
    }
    const valid = entries as unknown as SyncLog[];

    for (const [key, value] of Object.entries(user)) {
      if (key in MONOTONIC &&
          (value as number) < ((old[key] as number) ?? MONOTONIC[key])) {
        invalid(`Decreasing user field ${key}.`);
      }
    }
    const sum = (f: (l: SyncLog) => number) =>
      valid.reduce((acc, l) => acc + f(l), 0);
    const oldNum = (k: string) => (old[k] as number | undefined) ?? 0;
    if (user.totalActionsCount !== oldCount + valid.length ||
        user.points !== oldNum('points') + sum((l) => l.points) ||
        user.totalCo2Grams !== oldNum('totalCo2Grams') + sum((l) => l.co2Grams)) {
      invalid('User totals do not match the logs.');
    }
    if (typeof user.lastActionDay === 'string' &&
        user.lastActionDay < ((old.lastActionDay as string) ?? '')) {
      invalid('lastActionDay moves backward.');
    }

    const oldAt = old.lastActionDate instanceof Timestamp
      ? old.lastActionDate.toMillis()
      : 0;
    // The streak day is the stored one, a log's day, or the local day of
    // the stored lastActionDate (a user with no lastActionDay yet).
    const lastDay = user.lastActionDay;
    const lastDayStart = dayStartMs(lastDay);
    if (typeof lastDay === 'string' && lastDay !== old.lastActionDay &&
        !days.includes(lastDay) &&
        (lastDayStart === null || oldAt < lastDayStart - DAY_EARLIEST_MS ||
          oldAt > lastDayStart + DAY_LATEST_MS)) {
      invalid('lastActionDay is not the day of a log.');
    }

    const now = Timestamp.fromMillis(nowMs);
    // The newest log's time, not the sync time, so a client that reads
    // only lastActionDate still finds the day of the last log.
    const newestAt = Math.min(
      nowMs,
      Math.max(...valid.map((l) => l.loggedAt.toMillis())),
    );
    tx.set(limitRef, { lastSyncAt: now });
    for (const [id, t] of newTemplates) {
      tx.create(userRef.collection(CUSTOM_ACTIONS).doc(id), {
        ...t,
        createdAt: FieldValue.serverTimestamp(),
      });
    }
    valid.forEach((log, k) => {
      const { id: _id, day: _day, ...doc } = log;
      void _id;
      void _day;
      if (doc.note == null) delete doc.note;
      tx.create(logRefs[k], doc);
    });
    summarySnaps.forEach((snap, k) => {
      const day = days[k];
      tx.set(
        summaryRefs[k],
        summaryFor(
          day,
          snap.exists ? snap.data() : undefined,
          valid.filter((l) => l.day === day),
          now,
        ),
      );
    });
    tx.update(userRef, {
      ...user,
      ...keptLevels(old, user),
      ...(user.egg === null ? { egg: FieldValue.delete() } : {}),
      lastActionDate: Timestamp.fromMillis(Math.max(oldAt, newestAt)),
    });
  });

  logger.info(`Synced ${entries.length} offline logs for user ${auth.uid}`);
  return { ok: true };
}

/** Callable that writes the logs a device saved while offline. */
export const syncOfflineLogs = onCall(
  {
    memory: '256MiB',
    region: 'asia-northeast1',
    maxInstances: 10,
    enforceAppCheck: true,
  },
  async (request) =>
    handleSyncOfflineLogs(
      getFirestore(),
      request.auth
        ? { uid: request.auth.uid, token: request.auth.token }
        : undefined,
      request.data,
    ),
);
