import { HttpsError } from 'firebase-functions/v2/https';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import {
  handleSyncOfflineLogs,
  decodeTimestamps,
  MIN_SYNC_GAP_MS,
} from '../syncOfflineLogs';

const UID = 'alice';
const NOW = Date.UTC(2026, 5, 20, 3);
const DAY = 24 * 60 * 60 * 1000;
const GOOGLE = { firebase: { sign_in_provider: 'google.com' } };
const AUTH = { uid: UID, token: GOOGLE };

type Data = Record<string, unknown>;

// --- In-memory Firestore with transactional getAll/create/set/update ---

class FakeRef {
  constructor(readonly db: FakeDb, readonly path: string) {}
  get id(): string {
    return this.path.split('/').pop() as string;
  }
  collection(name: string) {
    return new FakeCollection(this.db, `${this.path}/${name}`);
  }
}

class FakeCollection {
  constructor(readonly db: FakeDb, readonly path: string) {}
  doc(id: string) {
    return new FakeRef(this.db, `${this.path}/${id}`);
  }
}

class FakeDb {
  docs = new Map<string, Data>();
  writes = 0;
  collection(name: string) {
    return new FakeCollection(this, name);
  }
  async runTransaction(fn: (tx: unknown) => Promise<void>) {
    const queued: (() => void)[] = [];
    const tx = {
      getAll: (...refs: FakeRef[]) =>
        Promise.resolve(refs.map((r) => ({
          id: r.id,
          exists: this.docs.has(r.path),
          data: () => this.docs.get(r.path),
        }))),
      create: (r: FakeRef, d: Data) => {
        queued.push(() => {
          if (this.docs.has(r.path)) throw new Error('exists');
          this.docs.set(r.path, resolve(d));
        });
      },
      set: (r: FakeRef, d: Data) => {
        queued.push(() => this.docs.set(r.path, resolve(d)));
      },
      update: (r: FakeRef, d: Data) => {
        queued.push(() => {
          const merged: Data = { ...this.docs.get(r.path) };
          for (const [k, v] of Object.entries(d)) {
            if (v instanceof FieldValue && v.isEqual(FieldValue.delete())) {
              delete merged[k];
            } else {
              merged[k] = v;
            }
          }
          this.docs.set(r.path, resolve(merged));
        });
      },
    };
    await fn(tx);
    queued.forEach((w) => w());
    this.writes += queued.length;
  }
}

function resolve(d: Data): Data {
  return Object.fromEntries(Object.entries(d).map(([k, v]) => [
    k,
    v instanceof FieldValue && v.isEqual(FieldValue.serverTimestamp())
      ? Timestamp.fromMillis(NOW)
      : v,
  ]));
}

// --- Fixtures ---

const ts = (ms: number) => ({ __ts: ms });

function log(id: string, daysAgo: number, extra: Data = {}): Data {
  const at = NOW - daysAgo * DAY;
  return {
    id,
    actionId: 'recycle',
    actionName: 'Recycle',
    category: 'recycling',
    points: 10,
    co2Grams: 500,
    loggedAt: ts(at),
    relatedSdgs: ['12'],
    day: new Date(at).toISOString().slice(0, 10),
    ...extra,
  };
}

function seeded(): FakeDb {
  const db = new FakeDb();
  db.docs.set('actionLibrary/recycle', { points: 10, co2Grams: 500 });
  db.docs.set(`users/${UID}`, {
    points: 100,
    level: 2,
    totalCo2Grams: 1000,
    totalActionsCount: 4,
    lastActionDay: '2026-06-10',
  });
  return db;
}

function payload(logs: Data[], user: Data = {}, extra: Data = {}): Data {
  const points = logs.reduce((a, l) => a + (l.points as number), 0);
  const co2 = logs.reduce((a, l) => a + (l.co2Grams as number), 0);
  return {
    baseCount: 4,
    logs,
    customActions: [],
    user: {
      points: 100 + points,
      level: 2,
      totalCo2Grams: 1000 + co2,
      totalActionsCount: 4 + logs.length,
      currentStreak: 2,
      lastActionDay: logs.map((l) => l.day as string).sort().pop() ?? '',
      ...user,
    },
    ...extra,
  };
}

async function rejection(promise: Promise<unknown>): Promise<HttpsError> {
  try {
    await promise;
  } catch (err) {
    expect(err).toBeInstanceOf(HttpsError);
    return err as HttpsError;
  }
  throw new Error('Expected a rejection');
}

const call = (db: FakeDb, data: unknown, auth: unknown = AUTH) =>
  handleSyncOfflineLogs(
    db as unknown as FirebaseFirestore.Firestore,
    auth as { uid: string; token: Data },
    data,
    NOW,
  );

// --- Tests ---

describe('handleSyncOfflineLogs', () => {
  it('writes logs on several days, a banked template and summaries',
    async () => {
      const db = seeded();
      db.docs.set(`users/${UID}/dailySummaries/2026-06-19`, {
        date: '2026-06-19',
        goalCount: 2,
        totalPoints: 20,
        totalCo2Grams: 100,
        completedSdgs: [13],
        categoryCo2Grams: { recycling: 100 },
        createdAt: Timestamp.fromMillis(NOW - DAY),
      });
      const banked = log('l3', 1, {
        actionId: 'bank-1',
        actionName: 'Train',
        category: 'transport',
        points: 3,
        co2Grams: 4200,
        relatedSdgs: [],
      });
      const result = await call(db, payload(
        [log('l1', 2), log('l2', 1), banked],
        { egg: null },
        {
          customActions: [{
            id: 'bank-1', name: 'Train', co2Grams: 4200, points: 3,
            category: 'transport',
          }],
        },
      ));
      expect(result).toEqual({ ok: true });
      expect(db.docs.get(`users/${UID}/actionLog/l1`)).toEqual(
        expect.objectContaining({ points: 10, actionId: 'recycle' }),
      );
      expect(db.docs.get(`users/${UID}/actionLog/l1`)).not.toHaveProperty(
        'day',
      );
      expect(db.docs.get(`users/${UID}/customActions/bank-1`)).toEqual(
        expect.objectContaining({ co2Grams: 4200, points: 3 }),
      );
      const user = db.docs.get(`users/${UID}`) as Data;
      expect(user.totalActionsCount).toBe(7);
      expect(user.points).toBe(123);
      expect(user).not.toHaveProperty('egg');
      expect(user.lastActionDate).toEqual(Timestamp.fromMillis(NOW - DAY));
      expect(db.docs.get(`users/${UID}/dailySummaries/2026-06-18`)).toEqual(
        expect.objectContaining({ goalCount: 1, totalPoints: 10 }),
      );
      const merged = db.docs.get(`users/${UID}/dailySummaries/2026-06-19`);
      expect(merged).toEqual(expect.objectContaining({
        goalCount: 4,
        totalPoints: 33,
        totalCo2Grams: 4800,
        categoryCo2Grams: { recycling: 600, transport: 4200 },
        createdAt: Timestamp.fromMillis(NOW - DAY),
      }));
      expect((merged as Data).completedSdgs).toEqual([13, 12]);
    });

  it.each([
    'electric_car_purchase',
    'used_car_purchase',
    'install_led_bulb',
    'fix_leak',
    'install_rain_collector',
  ])('keeps the lifetime saving of %s out of the daily summary', async (id) => {
    const db = seeded();
    db.docs.set(`actionLibrary/${id}`, { points: 10, co2Grams: 25000 });
    const result = await call(db, payload(
      [log('l1', 1, { actionId: id, co2Grams: 25000 })],
    ));
    expect(result).toEqual({ ok: true });
    expect((db.docs.get(`users/${UID}`) as Data).totalCo2Grams).toBe(26000);
    expect(db.docs.get(`users/${UID}/dailySummaries/2026-06-19`)).toEqual(
      expect.objectContaining({ totalPoints: 10, totalCo2Grams: 0 }),
    );
  });

  it('a stored template wins over the payload template', async () => {
    const db = seeded();
    db.docs.set(`users/${UID}/customActions/bank-1`, {
      name: 'Train', co2Grams: 100, points: 1,
    });
    const err = await rejection(call(db, payload(
      [log('l1', 1, { actionId: 'bank-1', points: 3, co2Grams: 4200 })],
      {},
      { customActions: [{ id: 'bank-1', name: 'x', co2Grams: 4200, points: 3 }] },
    )));
    expect(err.code).toBe('invalid-argument');
    expect(err.details).toEqual({ rejected: [{ id: 'l1', reason: 'mismatch' }] });
  });

  it('reports existing ids before the base check and writes nothing',
    async () => {
      const db = seeded();
      db.docs.set(`users/${UID}/actionLog/l1`, { points: 10 });
      const err = await rejection(
        call(db, { ...payload([log('l1', 1), log('l2', 1)]), baseCount: 99 }),
      );
      expect(err.code).toBe('failed-precondition');
      expect(err.details).toEqual({ reason: 'existing', ids: ['l1'] });
      expect(db.writes).toBe(0);
    });

  it('rejects a stale base', async () => {
    const db = seeded();
    const err = await rejection(
      call(db, { ...payload([log('l1', 1)]), baseCount: 3 }),
    );
    expect(err.code).toBe('failed-precondition');
    expect(err.details).toEqual({ reason: 'stale-base' });
  });

  describe('with the base the client folded from', () => {
    const hatchedAt = NOW - DAY;
    const mascot = (name: string, points: number) => ({
      id: 'm1', name, points, hatchedAt: ts(hatchedAt),
    });
    const stored = (name: string) => ({
      id: 'm1', name, points: 50,
      // Stored times keep microseconds; the client sends milliseconds.
      hatchedAt: new Timestamp(hatchedAt / 1000, 123456),
    });
    const synced = (db: FakeDb) => call(db, payload(
      [log('l1', 1)],
      { mascots: [mascot('Pip', 60)] },
      { base: { mascots: [mascot('Pip', 50)], points: 100 } },
    ));

    it('writes when the user is unchanged', async () => {
      const db = seeded();
      db.docs.set(`users/${UID}`, {
        ...db.docs.get(`users/${UID}`), mascots: [stored('Pip')],
      });
      await expect(synced(db)).resolves.toEqual({ ok: true });
      expect(db.docs.get(`users/${UID}`)?.mascots).toEqual([
        expect.objectContaining({ name: 'Pip', points: 60 }),
      ]);
    });

    it('keeps a rename made after the client read', async () => {
      const db = seeded();
      db.docs.set(`users/${UID}`, {
        ...db.docs.get(`users/${UID}`), mascots: [stored('Sprig')],
      });
      const err = await rejection(synced(db));
      expect(err.details).toEqual({ reason: 'stale-base' });
      expect(db.docs.get(`users/${UID}`)?.mascots).toEqual([stored('Sprig')]);
    });
  });

  it('rejects a log 31 days old and collects every failure', async () => {
    const db = seeded();
    const err = await rejection(call(db, payload([
      log('old', 31),
      log('ok', 1),
      log('bad', 1, { points: 9999 }),
    ])));
    expect(err.code).toBe('invalid-argument');
    expect(err.details).toEqual({
      rejected: [
        { id: 'old', reason: 'expired' },
        { id: 'bad', reason: 'mismatch' },
      ],
    });
    expect(db.writes).toBe(0);
  });

  it('accepts a log 29 days old', async () => {
    await expect(call(
      seeded(), payload([log('l1', 29)], { lastActionDay: '2026-06-10' }),
    )).resolves.toEqual({ ok: true });
  });

  it('rejects a day that does not match loggedAt', async () => {
    const err = await rejection(
      call(seeded(), payload([log('l1', 1, { day: '2026-06-15' })])),
    );
    expect(err.details).toEqual({ rejected: [{ id: 'l1', reason: 'day' }] });
  });

  it('rejects a forbidden user key', async () => {
    const err = await rejection(
      call(seeded(), payload([log('l1', 1)], { settings: {} })),
    );
    expect(err.code).toBe('invalid-argument');
  });

  it('rejects a bad user field type', async () => {
    const err = await rejection(
      call(seeded(), payload([log('l1', 1)], { mascots: 'x' })),
    );
    expect(err.code).toBe('invalid-argument');
  });

  it('rejects totals that do not match the logs', async () => {
    for (const user of [
      { points: 999 },
      { totalCo2Grams: 1 },
      { totalActionsCount: 6 },
    ]) {
      const db = seeded();
      const err = await rejection(call(db, payload([log('l1', 1)], user)));
      expect(err.code).toBe('invalid-argument');
      expect(db.writes).toBe(0);
    }
  });

  it('rejects a backward lastActionDay and a level out of range', async () => {
    for (const user of [
      { lastActionDay: '2026-06-01' }, { level: 0 }, { level: 1001 },
    ]) {
      const db = seeded();
      const err = await rejection(call(db, payload([log('l1', 1)], user)));
      expect(err.code).toBe('invalid-argument');
      expect(db.writes).toBe(0);
    }
  });

  it('keeps the stored levels when an old client sends lower ones', async () => {
    const db = seeded();
    const path = `users/${UID}`;
    const mascot = { id: 'm1', name: 'Pip', mascotPoints: 100 };
    db.docs.set(path, {
      ...db.docs.get(path),
      level: 34,
      mascots: [
        { ...mascot, mascotLevel: 50, isFullyEvolved: true },
        { id: 'm2', mascotLevel: 5, isFullyEvolved: false },
      ],
    });
    await call(db, payload([log('l1', 1)], {
      level: 9,
      mascots: [
        { ...mascot, mascotPoints: 110, mascotLevel: 9, isFullyEvolved: false },
        { id: 'm2', mascotLevel: 6, isFullyEvolved: false },
        { id: 'm3', mascotLevel: 1, isFullyEvolved: false },
      ],
    }));
    const user = db.docs.get(path);
    expect(user).toMatchObject({
      level: 34, points: 110, totalActionsCount: 5, totalCo2Grams: 1500,
    });
    expect(user?.mascots).toEqual([
      { ...mascot, mascotPoints: 110, mascotLevel: 50, isFullyEvolved: true },
      { id: 'm2', mascotLevel: 6, isFullyEvolved: false },
      { id: 'm3', mascotLevel: 1, isFullyEvolved: false },
    ]);
    expect(db.docs.has(`${path}/actionLog/l1`)).toBe(true);
  });

  it('stores a higher level', async () => {
    const db = seeded();
    await call(db, payload([log('l1', 1)], { level: 3 }));
    expect(db.docs.get(`users/${UID}`)?.level).toBe(3);
  });

  it('keeps the stored level of a mascot sent without one', async () => {
    const db = seeded();
    const path = `users/${UID}`;
    db.docs.set(path, {
      ...db.docs.get(path), mascots: [{ id: 'm1', mascotLevel: 7 }],
    });
    await call(db, payload([log('l1', 1)], { mascots: [{ id: 'm1' }] }));
    expect(db.docs.get(path)?.mascots).toEqual([{ id: 'm1', mascotLevel: 7 }]);
  });

  it('writes no undefined level for a mascot that never had one', async () => {
    const db = seeded();
    const path = `users/${UID}`;
    db.docs.set(path, { ...db.docs.get(path), mascots: [{ id: 'm1' }] });
    await call(db, payload([log('l1', 1)], { mascots: [{ id: 'm1' }] }));
    expect(db.docs.get(path)?.mascots).toStrictEqual([{ id: 'm1' }]);
  });

  it('rejects an unverified password account and no auth', async () => {
    const unverified = {
      uid: UID,
      token: { firebase: { sign_in_provider: 'password' } },
    };
    expect((await rejection(call(seeded(), payload([log('l1', 1)]),
      unverified))).code).toBe('permission-denied');
    expect((await rejection(call(seeded(), payload([log('l1', 1)]),
      null))).code).toBe('unauthenticated');
  });

  it('a repeated identical call returns existing with all ids', async () => {
    const db = seeded();
    const data = payload([log('l1', 2), log('l2', 1)]);
    await call(db, data);
    const writes = db.writes;
    const err = await rejection(call(db, data));
    expect(err.details).toEqual({ reason: 'existing', ids: ['l1', 'l2'] });
    expect(db.writes).toBe(writes);
  });

  it('answers ok when the SDK reruns a committed transaction', async () => {
    const db = seeded();
    const once = db.runTransaction.bind(db);
    db.runTransaction = async (fn) => {
      await once(fn);
      await once(fn);
    };
    const data = payload([log('l1', 2), log('l2', 1)]);
    await expect(call(db, data)).resolves.toEqual({ ok: true });
    expect(db.docs.get(`users/${UID}`)?.totalActionsCount).toBe(6);
  });

  it('keeps a later lastActionDate', async () => {
    const db = seeded();
    const later = Timestamp.fromMillis(NOW - 1000);
    db.docs.set(`users/${UID}`, {
      ...db.docs.get(`users/${UID}`), lastActionDate: later,
    });
    await call(db, payload([log('l1', 2)], { lastActionDay: '2026-06-18' }));
    expect((db.docs.get(`users/${UID}`) as Data).lastActionDate).toEqual(later);
  });

  it('rejects an unknown category before any read', async () => {
    for (const category of ['__proto__', 'constructor', 'pets']) {
      const db = seeded();
      db.runTransaction = () => {
        throw new Error('no transaction expected');
      };
      const err = await rejection(
        call(db, payload([log('l1', 1, { category })])),
      );
      expect(err.details).toEqual({
        rejected: [{ id: 'l1', reason: 'category' }],
      });
    }
  });

  it('rejects a lastActionDay that is no log day', async () => {
    for (const lastActionDay of ['2026-06-20', '9999-12-31', '2026-02-30']) {
      const err = await rejection(
        call(seeded(), payload([log('l1', 1)], { lastActionDay })),
      );
      expect(err.code).toBe('invalid-argument');
    }
  });

  it('accepts the day of the stored lastActionDate', async () => {
    const db = seeded();
    db.docs.set(`users/${UID}`, {
      points: 100, level: 2, totalCo2Grams: 1000, totalActionsCount: 4,
      lastActionDate: Timestamp.fromMillis(NOW),
    });
    await expect(call(
      db, payload([log('l1', 2)], { lastActionDay: '2026-06-20' }),
    )).resolves.toEqual({ ok: true });
  });

  it('rejects a summary over its limit', async () => {
    const db = seeded();
    db.docs.set(`users/${UID}/dailySummaries/2026-06-19`, {
      date: '2026-06-19', goalCount: 100000, totalPoints: 0,
      totalCo2Grams: 0,
    });
    const err = await rejection(
      call(db, payload([log('l1', 1), log('l2', 2)])),
    );
    expect(err.code).toBe('invalid-argument');
    expect(err.details).toEqual({
      rejected: [{ id: 'l1', reason: 'summary-limit' }],
    });
    expect(db.writes).toBe(0);
  });

  it('rejects only the logs that pass the limit of the day', async () => {
    const db = seeded();
    db.docs.set(`users/${UID}/dailySummaries/2026-06-19`, {
      date: '2026-06-19', goalCount: 99999, totalPoints: 0,
      totalCo2Grams: 0,
    });
    const err = await rejection(
      call(db, payload([log('l1', 1.1), log('l2', 1)])),
    );
    expect(err.details).toEqual({
      rejected: [{ id: 'l2', reason: 'summary-limit' }],
    });
    expect(db.writes).toBe(0);
  });

  it('does not count a lifetime saving towards the CO2 limit', async () => {
    const db = seeded();
    const id = 'electric_car_purchase';
    db.docs.set(`actionLibrary/${id}`, { points: 10, co2Grams: 25000 });
    db.docs.set(`users/${UID}/dailySummaries/2026-06-19`, {
      date: '2026-06-19', goalCount: 1, totalPoints: 0,
      totalCo2Grams: 1000000000,
    });
    await expect(call(db, payload(
      [log('l1', 1, { actionId: id, co2Grams: 25000 })],
    ))).resolves.toEqual({ ok: true });
  });

  it('allows one sync in the gap, and reports a repeat as existing',
    async () => {
      const db = seeded();
      await call(db, payload([log('l1', 2)]));
      const next = payload(
        [log('l2', 1)],
        { points: 120, totalCo2Grams: 2000, totalActionsCount: 6 },
        { baseCount: 5 },
      );
      const err = await rejection(call(db, next));
      expect(err.code).toBe('resource-exhausted');
      await expect(handleSyncOfflineLogs(
        db as unknown as FirebaseFirestore.Firestore,
        AUTH as { uid: string; token: Data },
        next,
        NOW + MIN_SYNC_GAP_MS,
      )).resolves.toEqual({ ok: true });
    });

  it('names the log behind a bad id, time or duplicate', async () => {
    const db = seeded();
    const err = await rejection(call(db, payload([
      log('ok', 1),
      log('bad id', 1),
      log('l2', 1, { loggedAt: { __ts: 1.5 } }),
      log('ok', 1),
    ])));
    expect(err.code).toBe('invalid-argument');
    expect(err.details).toEqual({
      rejected: [
        { id: 'bad id', reason: 'id' },
        { id: 'l2', reason: 'timestamp' },
        { id: 'ok', reason: 'duplicate' },
      ],
    });
    expect(db.writes).toBe(0);
  });

  it('rejects duplicate ids and an empty batch', async () => {
    expect((await rejection(call(seeded(),
      payload([log('l1', 1), log('l1', 1)])))).code).toBe('invalid-argument');
    expect((await rejection(call(seeded(), payload([]))))
      .code).toBe('invalid-argument');
  });
});

describe('decodeTimestamps', () => {
  it('rejects a time outside the Timestamp range', () => {
    for (const ms of [1e18, -1e18, 1.5, NaN]) {
      expect(() => decodeTimestamps({ __ts: ms })).toThrow(HttpsError);
    }
  });


  it('decodes nested timestamps', () => {
    expect(decodeTimestamps({ a: [{ b: { __ts: 5 } }] })).toEqual({
      a: [{ b: Timestamp.fromMillis(5) }],
    });
  });
});
