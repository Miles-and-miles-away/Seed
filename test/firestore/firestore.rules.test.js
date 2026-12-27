// Security-rules tests for firestore.rules, run against the Firestore
// emulator. Launch with `npm run test:rules` from the repo root, which
// boots the emulator via `firebase emulators:exec` and then runs Jest.
//
// These cover what neither the Dart fakes (fake_cloud_firestore ignores
// rules) nor the functions mocks can verify: the rules artifact itself.

const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  setDoc,
  getDoc,
  updateDoc,
  arrayUnion,
  deleteDoc,
  deleteField,
  writeBatch,
  serverTimestamp,
  increment,
  Timestamp,
} = require('firebase/firestore');

const PROJECT_ID = 'demo-seed';
const RULES_PATH = path.resolve(__dirname, '../../firestore.rules');

const ALICE = 'alice';
const BOB = 'bob';

let testEnv;

const SEED_KINDS = [
  'sunflower', 'pinwheel', 'dandelion', 'strawberry', 'lantern', 'gourd',
  'dewdrop', 'twinVine', 'trumpet', 'fiddlehead', 'lavender',
];

const GARDEN_PATH = `users/${ALICE}/garden/state`;

// Every bed of the largest garden with a plant in it.
const allBeds = (waterings, lastWatered) => Object.fromEntries(
  ['home', 'left', 'right'].flatMap((biome) =>
    Array.from({length: 25}, (_, bed) => [
      `${biome}_${bed % 5}_${Math.floor(bed / 5)}`,
      {kind: 'gourd', waterings, lastWatered},
    ]),
  ),
);

const changeGarden = (db, change) =>
  setDoc(doc(db, GARDEN_PATH), change, {merge: true});

function buyInGarden(db, change, price) {
  const batch = writeBatch(db);
  batch.set(doc(db, GARDEN_PATH), change, {merge: true});
  batch.update(doc(db, `users/${ALICE}`), {pointsSpent: increment(price)});
  return batch.commit();
}

// A minimal valid user document. Individual tests spread overrides on top.
const baseUserDoc = {email: 'alice@example.com', points: 0, level: 1};

// Real tokens always name a provider; Google is the common case.
const GOOGLE = {firebase: {sign_in_provider: 'google.com'}};

function aliceDb() {
  return testEnv.authenticatedContext(ALICE, GOOGLE).firestore();
}

function bobDb() {
  return testEnv.authenticatedContext(BOB, GOOGLE).firestore();
}

function anonDb() {
  return testEnv.unauthenticatedContext().firestore();
}

// Email/password account context; gameplay writes require
// email_verified for the password provider.
function alicePasswordDb(emailVerified) {
  return testEnv
    .authenticatedContext(ALICE, {
      email_verified: emailVerified,
      firebase: {sign_in_provider: 'password'},
    })
    .firestore();
}

function aliceProviderDb(provider) {
  return testEnv
    .authenticatedContext(ALICE, {firebase: {sign_in_provider: provider}})
    .firestore();
}

// Seed data bypassing rules (admin-equivalent), e.g. read-only collections
// and cross-document references the rules depend on.
async function seed(docPath, data) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), docPath), data);
  });
}

// Mirrors AppUserModel.toJson() for a new account, nulls included.
const SIGN_UP_DOC = {
  displayName: null,
  photoUrl: null,
  personalGoal: null,
  currentStreak: 0,
  longestStreak: 0,
  language: 'en',
  notificationTime: '09:00',
  createdAt: Timestamp.now(),
  emailVerified: false,
  dailyGoalTarget: null,
  mascots: [],
  activeMascotId: null,
  egg: null,
  eggPendingDiscovery: false,
  eggPendingDiscoverySince: null,
  notificationsEnabled: false,
  lastActionDate: null,
  lastActionUtcOffsetMinutes: null,
  fcmToken: null,
  totalCo2Grams: 0,
  totalActionsCount: 0,
  sdgStats: {},
  viewedFactDates: [],
  unlockedFactDates: [],
  challengeCompletedDate: '',
  lastActionDay: '',
  challengeStreak: 0,
  challengesCompleted: 0,
  recentChallengeIds: [],
  activeMultiDayChallenge: {},
  completedMultiDayChallenges: [],
  ecodexDiscovered: [],
  uniqueActionIds: [],
  categoryActionCounts: {},
  settings: {language: 'en'},
};

const writeUser = (overrides, db = aliceDb()) =>
  setDoc(doc(db, `users/${ALICE}`), {...baseUserDoc, ...overrides});

function secondsAgo(seconds) {
  return Timestamp.fromMillis(Timestamp.now().toMillis() - seconds * 1000);
}

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(RULES_PATH, 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

afterAll(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

describe('users/{userId} read', () => {
  test('owner can read their own document', async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
    await assertSucceeds(getDoc(doc(aliceDb(), `users/${ALICE}`)));
  });

  test('another user cannot read it', async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
    await assertFails(getDoc(doc(bobDb(), `users/${ALICE}`)));
  });

  test('an unauthenticated client cannot read it', async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
    await assertFails(getDoc(doc(anonDb(), `users/${ALICE}`)));
  });
});

describe('users/{userId} create', () => {
  test('owner can create their own document with zeroed state', async () => {
    await assertSucceeds(writeUser({}));
  });

  test('accepts the document the app writes at sign-up', async () => {
    await assertSucceeds(writeUser(SIGN_UP_DOC));
  });

  test('a user cannot create another user document', async () => {
    await assertFails(writeUser({}, bobDb()));
  });

  test('an unauthenticated client cannot create one', async () => {
    await assertFails(writeUser({}, anonDb()));
  });

  test('rejects creating with pre-loaded points', async () => {
    await assertFails(writeUser({points: 500}));
  });

  test('rejects creating with a pre-loaded streak', async () => {
    await assertFails(writeUser({currentStreak: 30}));
  });

  test('rejects creating with lastActionDate already set', async () => {
    await assertFails(writeUser({lastActionDate: Timestamp.now()}));
  });

  test('allows a null lastActionDate (model default)', async () => {
    await assertSucceeds(writeUser({lastActionDate: null}));
  });

  test('allows an empty email (hidden by social provider)', async () => {
    await assertSucceeds(writeUser({email: ''}));
  });

  test('allows the app language in both language fields', async () => {
    await assertSucceeds(
      writeUser({language: 'es', settings: {language: 'es'}}),
    );
  });

  test('rejects fields outside the whitelist', async () => {
    await assertFails(writeUser({adminFlag: true}));
  });
});

describe('users/{userId} write — mascots limit', () => {
  const mascot = {id: 'm', speciesId: 's', name: 'M', mascotLevel: 1};

  test('allows up to 20 mascots', async () => {
    await assertSucceeds(
      writeUser({mascots: Array.from({length: 20}, () => mascot)}),
    );
  });

  test('rejects more than 20 mascots', async () => {
    await assertFails(
      writeUser({mascots: Array.from({length: 21}, () => mascot)}),
    );
  });
});

describe('users/{userId} write — egg shape', () => {
  const validEgg = {
    receivedAt: Timestamp.fromMillis(1740000000000),
    hatchingStreakDays: 5,
    lastHatchingActivityDate: Timestamp.fromMillis(1740086400000),
  };

  function writeEgg(egg) {
    return writeUser({egg});
  }

  test('allows a valid egg', async () => {
    await assertSucceeds(writeEgg(validEgg));
  });

  test('allows a null lastHatchingActivityDate', async () => {
    await assertSucceeds(
      writeEgg({...validEgg, lastHatchingActivityDate: null}),
    );
  });

  test('rejects a streak beyond the hatching requirement', async () => {
    await assertFails(writeEgg({...validEgg, hatchingStreakDays: 31}));
  });

  test('rejects a negative streak', async () => {
    await assertFails(writeEgg({...validEgg, hatchingStreakDays: -1}));
  });

  test('rejects a non-int streak', async () => {
    await assertFails(writeEgg({...validEgg, hatchingStreakDays: '5'}));
  });

  test('rejects a non-timestamp receivedAt', async () => {
    await assertFails(writeEgg({...validEgg, receivedAt: 1740000000000}));
  });

  test('rejects a missing receivedAt', async () => {
    await assertFails(writeEgg({hatchingStreakDays: 5}));
  });

  test('rejects an unknown egg field', async () => {
    await assertFails(writeEgg({...validEgg, hatchesInstantly: true}));
  });
});

describe('users/{userId} update — field removal', () => {
  const userRef = () => doc(aliceDb(), `users/${ALICE}`);

  test('a hatch can remove the egg', async () => {
    await seed(`users/${ALICE}`, {
      ...baseUserDoc,
      egg: {receivedAt: Timestamp.now(), hatchingStreakDays: 29},
    });
    await assertSucceeds(updateDoc(userRef(), {egg: deleteField()}));
  });

  test('creating the egg can remove eggPendingDiscoverySince', async () => {
    await seed(`users/${ALICE}`, {
      ...baseUserDoc,
      eggPendingDiscovery: true,
      eggPendingDiscoverySince: Timestamp.now(),
    });
    await assertSucceeds(
      updateDoc(userRef(), {
        egg: {
          receivedAt: Timestamp.now(),
          hatchingStreakDays: 0,
          lastHatchingActivityDate: null,
        },
        eggPendingDiscovery: false,
        eggPendingDiscoverySince: deleteField(),
      }),
    );
  });

  test('sign-out can remove the fcmToken', async () => {
    await seed(`users/${ALICE}`, {...baseUserDoc, fcmToken: 'token'});
    await assertSucceeds(updateDoc(userRef(), {fcmToken: deleteField()}));
  });
});

describe('users/{userId} write — language enum', () => {
  for (const language of ['en', 'es', 'ja']) {
    test(`allows supported language "${language}"`, async () => {
      await assertSucceeds(writeUser({language}));
    });
  }

  test('rejects an unsupported language', async () => {
    await assertFails(writeUser({language: 'fr'}));
  });
});

function describeStringField(field, {max, valid, wrongType}) {
  describe(`users/{userId} write — ${field} validation`, () => {
    const allowed = [
      ['null', null],
      [`"${valid}"`, valid],
      [`a ${max}-character value (boundary)`, 'x'.repeat(max)],
    ];
    const rejected = [
      [`a ${max + 1}-character value`, 'x'.repeat(max + 1)],
      ['an empty string', ''],
      ['a non-string value', wrongType],
    ];

    for (const [label, value] of allowed) {
      test(`allows ${label}`, async () => {
        await assertSucceeds(writeUser({[field]: value}));
      });
    }

    for (const [label, value] of rejected) {
      test(`rejects ${label}`, async () => {
        await assertFails(writeUser({[field]: value}));
      });
    }
  });
}

describeStringField('displayName', {
  max: 50,
  valid: 'EcoMiles',
  wrongType: 42,
});

describeStringField('personalGoal', {
  max: 100,
  valid: 'save_world',
  wrongType: ['save_world'],
});

describe('users/{userId} update — ownership', () => {
  test('rejects an update by another signed-in user', async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
    await assertFails(
      updateDoc(doc(bobDb(), `users/${ALICE}`), {displayName: 'Mallory'}),
    );
  });

  test('rejects an update by an anonymous client', async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
    await assertFails(
      updateDoc(doc(anonDb(), `users/${ALICE}`), {displayName: 'Mallory'}),
    );
  });

  test('lets the owner append walkthrough items under settings', async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
    await assertSucceeds(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {
        'settings.walkthroughFound': arrayUnion('intro', 'quiz'),
      }),
    );
  });
});

describe('users/{userId} update: map key bounds', () => {
  const userRef = () => doc(aliceDb(), `users/${ALICE}`);
  const sdgStats = (ids) =>
    Object.fromEntries(ids.map((id) => [id, {count: 1, co2: 0}]));
  const allSdgs = Array.from({length: 17}, (_, i) => `${i + 1}`);

  beforeEach(() => seed(`users/${ALICE}`, baseUserDoc));

  test('accepts sdgStats keyed by all 17 SDG ids', async () => {
    await assertSucceeds(updateDoc(userRef(), {sdgStats: sdgStats(allSdgs)}));
  });

  test('rejects an sdgStats key that is not an SDG id', async () => {
    await assertFails(
      updateDoc(userRef(), {sdgStats: sdgStats([...allSdgs, '18'])}),
    );
  });

  test('accepts the settings shape the app writes', async () => {
    await assertSucceeds(
      updateDoc(userRef(), {
        settings: {
          language: 'ja',
          themeMode: 'dark',
          dailyReminderOn: true,
          reminderHour: 9,
          reminderMinute: 0,
          actionRemindersEnabled: true,
          actionReminders: {recycle: {hour: 8, minute: 30}},
          analyticsEnabled: false,
          walkthroughFound: ['intro'],
          seenStreakMilestones: {1: true},
          reminderSchedules: [],
          smartRemindersEnabled: true,
        },
      }),
    );
  });
});

describe('users/{userId} update — score integrity', () => {
  // Scoring runs client-side; the rules enforce types, monotonicity,
  // bounded jumps, and that any points increase arrives in an
  // action-log shaped write (lastActionDate bumped to the server time,
  // exactly one new action counted).

  test('rejects non-integer points', async () => {
    await assertFails(writeUser({points: 1.5}));
  });

  test('rejects negative points', async () => {
    await assertFails(writeUser({points: -10}));
  });

  test('rejects a level below 1', async () => {
    await assertFails(writeUser({level: 0}));
  });

  test('allows an action-shaped points increase', async () => {
    await seed(`users/${ALICE}`, {
      ...baseUserDoc,
      points: 100,
      totalActionsCount: 3,
      lastActionDate: secondsAgo(10),
    });
    await assertSucceeds(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {
        points: 150,
        totalActionsCount: increment(1),
        lastActionDate: serverTimestamp(),
      }),
    );
  });

  test('rejects a bare points increase (no action-log shape)', async () => {
    await seed(`users/${ALICE}`, {...baseUserDoc, points: 100});
    await assertFails(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {points: 150}),
    );
  });

  test('rejects a points jump above 10000 even when action-shaped',
    async () => {
      await seed(`users/${ALICE}`, {
        ...baseUserDoc,
        points: 100,
        totalActionsCount: 3,
        lastActionDate: secondsAgo(10),
      });
      await assertFails(
        updateDoc(doc(aliceDb(), `users/${ALICE}`), {
          points: 100 + 10001,
          totalActionsCount: increment(1),
          lastActionDate: serverTimestamp(),
        }),
      );
    });

  test('rejects points decreasing (reset/tamper)', async () => {
    await seed(`users/${ALICE}`, {...baseUserDoc, points: 100});
    await assertFails(writeUser({points: 50}));
  });

  test('rejects removing the points field (reset-by-delete)', async () => {
    await seed(`users/${ALICE}`, {...baseUserDoc, points: 100});
    await assertFails(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {points: deleteField()}),
    );
  });

  test('rejects level decreasing', async () => {
    await seed(`users/${ALICE}`, {...baseUserDoc, level: 5});
    await assertFails(writeUser({level: 2}));
  });

  test('rejects totalCo2Grams decreasing', async () => {
    await seed(`users/${ALICE}`, {...baseUserDoc, totalCo2Grams: 5000});
    await assertFails(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {totalCo2Grams: 100}),
    );
  });

  test('rejects backdating lastActionDate', async () => {
    await seed(`users/${ALICE}`, {
      ...baseUserDoc,
      lastActionDate: secondsAgo(10),
    });
    await assertFails(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {
        lastActionDate: secondsAgo(3600),
      }),
    );
  });

  test('allows unrelated settings updates without gameplay fields',
    async () => {
      await seed(`users/${ALICE}`, {
        ...baseUserDoc,
        points: 100,
        lastActionDate: secondsAgo(1),
      });
      await assertSucceeds(
        updateDoc(doc(aliceDb(), `users/${ALICE}`), {
          'settings.analyticsEnabled': false,
        }),
      );
    });

  test('owner cannot delete their user document (server-side only)',
    async () => {
      await seed(`users/${ALICE}`, baseUserDoc);
      await assertFails(deleteDoc(doc(aliceDb(), `users/${ALICE}`)));
    });
});

describe('users/{userId} update: lastActionUtcOffsetMinutes', () => {
  // The device UTC offset of the last log, so a later log in another
  // zone can find the local day of that log.
  const seedLogged = (extra = {}) => seed(`users/${ALICE}`, {
    ...baseUserDoc,
    points: 100,
    totalActionsCount: 3,
    lastActionDate: secondsAgo(10),
    ...extra,
  });
  const scoringWrite = (extra) =>
    updateDoc(doc(aliceDb(), `users/${ALICE}`), {
      points: 105,
      totalActionsCount: increment(1),
      lastActionDate: serverTimestamp(),
      ...extra,
    });

  for (const ok of [540, 0, -720, 840, -210, 345]) {
    test(`accepts offset ${ok} in the scoring write`, async () => {
      await seedLogged();
      await assertSucceeds(scoringWrite({lastActionUtcOffsetMinutes: ok}));
    });
  }

  for (const bad of [841, -721, 1.5, '540', null]) {
    test(`rejects offset ${JSON.stringify(bad)}`, async () => {
      await seedLogged();
      await assertFails(scoringWrite({lastActionUtcOffsetMinutes: bad}));
    });
  }

  test('an old client scoring write without the offset keeps it',
    async () => {
      await seedLogged({lastActionUtcOffsetMinutes: 540});
      await assertSucceeds(scoringWrite({}));
    });

  test('rejects an offset change outside the scoring write', async () => {
    await seedLogged({lastActionUtcOffsetMinutes: 540});
    await assertFails(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {
        lastActionUtcOffsetMinutes: 0,
      }),
    );
  });

  test('a settings update keeps the stored offset', async () => {
    await seedLogged({lastActionUtcOffsetMinutes: 540});
    await assertSucceeds(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {language: 'ja'}),
    );
  });

  const dayKey = (daysAgo) =>
    new Date(Date.now() - daysAgo * 86400000).toISOString().slice(0, 10);

  test('accepts lastActionDay in the scoring write', async () => {
    await seedLogged({lastActionDay: '2026-06-10'});
    await assertSucceeds(scoringWrite({lastActionDay: dayKey(0)}));
  });

  test('an old client scoring write without lastActionDay keeps it',
    async () => {
      await seedLogged({lastActionDay: dayKey(1)});
      await assertSucceeds(scoringWrite({}));
    });

  test('rejects a lastActionDay change outside the scoring write',
    async () => {
      await seedLogged({lastActionDay: '2026-06-10'});
      await assertFails(
        updateDoc(doc(aliceDb(), `users/${ALICE}`), {
          lastActionDay: '2026-06-11',
        }),
      );
    });

  for (const bad of [
    20260611, '2026-06-11T00:00', null, '', 'aaaaaaaaaa', '9999-12-31',
    '2026-02-30', dayKey(5), dayKey(-3),
  ]) {
    test(`rejects lastActionDay ${JSON.stringify(bad)}`, async () => {
      await seedLogged({lastActionDay: '2026-06-10'});
      await assertFails(scoringWrite({lastActionDay: bad}));
    });
  }
});

describe('users/{userId} update — large established document', () => {
  // Regression: update validation must check only the diff, not the whole
  // merged document. Re-validating every field on a fully-populated doc
  // blows Firestore's 1000-expression cap and denies ALL writes once a
  // user has accumulated enough data -- which silently locked out every
  // established user when the field whitelist was first hardened.
  // A doc with every whitelisted field present, sized like real usage.
  const establishedUserDoc = {
    email: 'alice@example.com',
    displayName: 'Alice',
    photoUrl: null,
    personalGoal: 'inspire_others',
    points: 820,
    level: 5,
    currentStreak: 1,
    longestStreak: 2,
    language: 'en',
    notificationTime: '09:00',
    createdAt: Timestamp.now(),
    emailVerified: true,
    dailyGoalTarget: 3,
    mascots: [{
      id: 'm1', speciesId: 'seed', mascotPoints: 170, mascotLevel: 2,
      isFullyEvolved: false, co2SavedGrams: 0, lastSeenStage: 1,
      name: 'Pip', equippedItems: [], createdAt: Timestamp.now(),
    }],
    activeMascotId: 'm1',
    egg: null,
    eggPendingDiscovery: false,
    notificationsEnabled: true,
    lastActionDate: secondsAgo(10),
    streakGracePeriodAvailable: true,
    fcmToken: 'fcm-token',
    totalCo2Grams: 8455,
    totalActionsCount: 14,
    sdgStats: {
      1: {co2: 0, count: 2}, 2: {co2: 0, count: 2}, 3: {co2: 490, count: 1},
      6: {co2: 615, count: 2}, 7: {co2: 2375, count: 3}, 8: {co2: 0, count: 2},
      10: {co2: 0, count: 2}, 11: {co2: 865, count: 2}, 12: {co2: 7575, count: 9},
      13: {co2: 5340, count: 8}, 14: {co2: 100, count: 2}, 15: {co2: 0, count: 1},
      16: {co2: 0, count: 1},
    },
    viewedFactDates: ['2026-04-15', '2026-04-19', '2026-06-05'],
    unlockedFactDates: ['2026-04-19', '2026-06-05'],
    challengeCompletedDate: '2026-06-05',
    challengeStreak: 1,
    challengesCompleted: 3,
    recentChallengeIds: ['water_3', 'transport_3', 'recycling_1'],
    activeMultiDayChallenge: {},
    completedMultiDayChallenges: [],
    ecodexDiscovered: [
      'climate_01', 'climate_02', 'bio_01', 'bio_02', 'bio_03', 'bio_04',
      'bio_08', 'people_01', 'people_03', 'people_05', 'people_08',
      'selfless_01', 'gem_02', 'gem_03', 'energy_04', 'bio_06', 'journey_13',
    ],
    uniqueActionIds: [
      'recycle_aluminum_can', 'buy_fair_trade', 'escooter_trip',
      'collect_rainwater', 'cold_wash', 'borrow_instead_buy',
      'attend_climate_event', 'beach_cleanup',
    ],
    categoryActionCounts: {
      advocacy: 1, community: 1, consumption: 3, energy: 1, recycling: 1,
      transport: 1, water: 1,
    },
    settings: {language: 'en'},
    lastStreakReminderDate: '2026-06-05',
  };

  test('allows an action-shaped scoring update on a full-sized doc',
    async () => {
      await seed(`users/${ALICE}`, establishedUserDoc);
      await assertSucceeds(
        updateDoc(doc(aliceDb(), `users/${ALICE}`), {
          points: 838,
          level: 6,
          currentStreak: 1,
          totalCo2Grams: 8455,
          totalActionsCount: increment(1),
          lastActionDate: serverTimestamp(),
          sdgStats: {...establishedUserDoc.sdgStats, 13: {co2: 5340, count: 9}},
          categoryActionCounts: {
            ...establishedUserDoc.categoryActionCounts, advocacy: 2,
          },
          mascots: establishedUserDoc.mascots,
        }),
      );
    });

  test('allows a scoring update that changes every scoring field',
    async () => {
      const today = new Date().toISOString().slice(0, 10);
      await seed(`users/${ALICE}`, establishedUserDoc);
      await assertSucceeds(
        updateDoc(doc(aliceDb(), `users/${ALICE}`), {
          points: 838,
          level: 6,
          currentStreak: 2,
          longestStreak: 3,
          totalCo2Grams: 9000,
          totalActionsCount: increment(1),
          lastActionDate: serverTimestamp(),
          lastActionDay: today,
          lastActionUtcOffsetMinutes: 540,
          sdgStats: {...establishedUserDoc.sdgStats, 13: {co2: 5340, count: 9}},
          categoryActionCounts: {
            ...establishedUserDoc.categoryActionCounts, advocacy: 2,
          },
          uniqueActionIds: [...establishedUserDoc.uniqueActionIds, 'x'],
          mascots: establishedUserDoc.mascots,
          egg: {receivedAt: Timestamp.now(), hatchingStreakDays: 1,
            lastHatchingActivityDate: Timestamp.now()},
          eggPendingDiscovery: true,
          eggPendingDiscoverySince: Timestamp.now(),
          challengeCompletedDate: today,
          challengeStreak: 2,
          challengesCompleted: 4,
          recentChallengeIds: ['water_3', 'transport_3'],
          unlockedFactDates: [today],
          activeMultiDayChallenge: {
            templateId: 'md1', currentDay: 1, lastCompletionDate: today,
          },
          completedMultiDayChallenges: ['md0'],
        }),
      );
    });

  test('still rejects a junk field on a full-sized doc', async () => {
    await seed(`users/${ALICE}`, establishedUserDoc);
    await assertFails(
      updateDoc(doc(aliceDb(), `users/${ALICE}`), {
        points: 838,
        totalActionsCount: increment(1),
        lastActionDate: serverTimestamp(),
        hackerField: 'x',
      }),
    );
  });

  // Tripwire: the heaviest client writes must keep headroom under the
  // 1000-expression cap, or a small rule addition locks them out.
  describe('expression headroom', () => {
    // Each `1 == 1` term costs about 5 expressions.
    const HEADROOM_TERMS = 18;
    const PAD = Array(HEADROOM_TERMS).fill('1 == 1').join(' && ');
    let paddedEnv;
    const paddedDb = () =>
      paddedEnv.authenticatedContext(ALICE, GOOGLE).firestore();

    function padUserRule(rules, verb) {
      const anchor = `allow ${verb}: if isOwner(userId)`;
      if (!rules.includes(anchor)) throw new Error(`missing: ${anchor}`);
      return rules.replace(anchor, `allow ${verb}: if ${PAD} && isOwner(userId)`);
    }

    beforeAll(async () => {
      const rules = fs.readFileSync(RULES_PATH, 'utf8');
      paddedEnv = await initializeTestEnvironment({
        projectId: `${PROJECT_ID}-headroom`,
        firestore: {
          rules: padUserRule(padUserRule(rules, 'update'), 'create'),
          host: '127.0.0.1',
          port: 8080,
        },
      });
    });

    afterAll(async () => {
      await paddedEnv.cleanup();
    });

    beforeEach(async () => {
      await paddedEnv.clearFirestore();
    });

    test('a purchase in the largest garden keeps headroom', async () => {
      const size = {cols: 5, rows: 5};
      await paddedEnv.withSecurityRulesDisabled(async (context) => {
        const db = context.firestore();
        await setDoc(doc(db, `users/${ALICE}`), {
          ...establishedUserDoc, points: 5000, pointsSpent: 10,
        });
        await setDoc(doc(db, GARDEN_PATH), {
          welcomed: true,
          birthdaySeeds: 2,
          beds: allBeds(9, '2026-01-30'),
          goldenDrop: {
            day: '2026-01-30', bed: 'home_0_1', kind: 'gourd',
          },
          seeds: Object.fromEntries(SEED_KINDS.map((kind) => [kind, 3])),
          biomes: {home: size, left: size, right: {cols: 4, rows: 5}},
        });
      });
      const db = paddedDb();
      await assertSucceeds(buyInGarden(
        db, {seeds: {fiddlehead: increment(1)}}, 75,
      ));
      await assertSucceeds(buyInGarden(
        db, {biomes: {right: {cols: increment(1), rows: increment(0)}}}, 200,
      ));
      const day = '2026-01-31';
      await assertSucceeds(buyInGarden(
        db, {wateredOn: day, beds: allBeds(10, day)}, 15,
      ));
      const kind = 'lavender';
      await assertSucceeds(changeGarden(db, {
        wateredOn: day,
        beds: {home_0_1: {waterings: 11}},
        goldenDrop: {day: '2026-01-30', bed: ''},
      }));
      await assertSucceeds(changeGarden(db, {
        seeds: {[kind]: increment(-1), gourd: increment(1)},
        planted: 'right_3_4',
        beds: {right_3_4: {kind, waterings: 0, lastWatered: ''}},
      }));
      await paddedEnv.withSecurityRulesDisabled((context) => changeGarden(
        context.firestore(), {beds: {right_4_4: deleteField()}},
      ));
      const moving = (await getDoc(doc(db, GARDEN_PATH))).data().beds.right_4_3;
      await assertSucceeds(changeGarden(db, {
        moved: {from: 'right_4_3', to: 'right_4_4'},
        beds: {right_4_3: deleteField(), right_4_4: moving},
      }));
      await assertSucceeds(changeGarden(db, {
        seeds: {fiddlehead: increment(-1)},
        planted: 'right_4_3',
        beds: {
          right_4_3: {kind: 'fiddlehead', waterings: 0, lastWatered: ''},
        },
      }));
    });

    test('a log with egg, challenge and multi-day progress keeps headroom',
      async () => {
        const today = new Date().toISOString().slice(0, 10);
        const u = establishedUserDoc;
        await paddedEnv.withSecurityRulesDisabled(async (context) => {
          const db = context.firestore();
          await setDoc(doc(db, `users/${ALICE}`), {
            ...u,
            egg: {receivedAt: secondsAgo(90000), hatchingStreakDays: 3},
            activeMultiDayChallenge: {
              templateId: 'md1', currentDay: 2, lastCompletionDate: '',
            },
          });
          await setDoc(doc(db, 'actionLibrary/recycle'),
            {points: 10, co2Grams: 500});
        });
        const db = paddedDb();
        const batch = writeBatch(db);
        batch.set(doc(db, `users/${ALICE}/actionLog/log1`), {
          actionId: 'recycle', actionName: 'Recycle', category: 'recycling',
          points: 10, co2Grams: 500, loggedAt: Timestamp.now(),
          relatedSdgs: ['12', '13'],
        });
        batch.update(doc(db, `users/${ALICE}`), {
          points: 838,
          level: 6,
          currentStreak: 2,
          longestStreak: 3,
          totalCo2Grams: 8955,
          totalActionsCount: increment(1),
          lastActionDate: serverTimestamp(),
          lastActionDay: today,
          lastActionUtcOffsetMinutes: 540,
          sdgStats: {...u.sdgStats, 13: {co2: 5840, count: 9}},
          categoryActionCounts: {...u.categoryActionCounts, recycling: 2},
          uniqueActionIds: [...u.uniqueActionIds, 'recycle'],
          mascots: u.mascots,
          egg: {receivedAt: secondsAgo(90000), hatchingStreakDays: 4,
            lastHatchingActivityDate: Timestamp.now()},
          challengeCompletedDate: today,
          challengeStreak: 2,
          challengesCompleted: 4,
          recentChallengeIds: [...u.recentChallengeIds, 'recycling_2'],
          unlockedFactDates: [...u.unlockedFactDates, today],
          activeMultiDayChallenge: {
            templateId: 'md1', currentDay: 3, lastCompletionDate: today,
          },
        });
        batch.set(doc(db, `users/${ALICE}/dailySummaries/${today}`), {
          date: today, goalCount: 1, completedSdgs: [12, 13],
          totalPoints: 10, totalCo2Grams: 500,
          categoryCo2Grams: {recycling: 500},
          createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
        });
        await assertSucceeds(batch.commit());
      });

    test('the sign-up create keeps headroom', async () => {
      await assertSucceeds(
        setDoc(doc(paddedDb(), `users/${ALICE}`),
          {...baseUserDoc, ...SIGN_UP_DOC}),
      );
    });
  });
});

describe('users/{userId} key lists', () => {
  const rules = fs.readFileSync(RULES_PATH, 'utf8');

  function body(name) {
    const start = rules.indexOf(`function ${name}(`);
    if (start < 0) throw new Error(`missing: ${name}`);
    return rules.slice(start, rules.indexOf('\n      }\n', start));
  }

  const listed = (name) => [...body(name).matchAll(/'(\w+)'/g)]
    .map((m) => m[1]).sort();
  const gated = (name) => [...body(name).matchAll(/'(\w+)' in keys\)/g)]
    .map((m) => m[1]).sort();

  test('scoringKeys() names exactly the fields scoringFieldsOk checks', () => {
    expect(listed('scoringKeys')).toEqual(gated('scoringFieldsOk'));
  });

  test('userKeys() is the profile fields plus the scoring fields', () => {
    expect(listed('userKeys')).toEqual(
      [...gated('profileFieldsOk'), ...gated('scoringFieldsOk')].sort());
  });
});

describe('users/{userId}/actionLog/{logId}', () => {
  const ACTION_ID = 'recycle';
  const logPath = `users/${ALICE}/actionLog/log1`;

  // The create rule requires points AND co2Grams to equal the library
  // definition, and the log to arrive in the same transaction/batch as
  // the matching user-doc update.
  const validLog = {
    actionId: ACTION_ID,
    actionName: 'Recycle',
    category: 'recycling',
    points: 10,
    co2Grams: 500,
    loggedAt: Timestamp.now(),
  };

  // Commits an actionLog create coupled with the user-doc update the
  // rules demand, mirroring the client's logAction transaction.
  function logActionBatch(db, logOverrides = {}, userOverrides = {}) {
    const batch = writeBatch(db);
    batch.set(doc(db, logPath), {...validLog, ...logOverrides});
    batch.update(doc(db, `users/${ALICE}`), {
      lastActionDate: serverTimestamp(),
      totalActionsCount: increment(1),
      ...userOverrides,
    });
    return batch.commit();
  }

  beforeEach(async () => {
    await seed(`actionLibrary/${ACTION_ID}`, {points: 10, co2Grams: 500});
    await seed(`users/${ALICE}`, baseUserDoc);
  });

  test('owner can create a well-formed coupled entry', async () => {
    await assertSucceeds(logActionBatch(aliceDb()));
  });

  test('the full client transaction shape (log + user + summary) passes',
    async () => {
      // Mirrors ActionLogRepository.logAction, which writes the daily
      // summary in the same transaction as the log and user update.
      const db = aliceDb();
      const today = new Date().toISOString().slice(0, 10);
      const batch = writeBatch(db);
      batch.set(doc(db, logPath), validLog);
      batch.update(doc(db, `users/${ALICE}`), {
        lastActionDate: serverTimestamp(),
        totalActionsCount: increment(1),
        points: 10,
        totalCo2Grams: 500,
      });
      batch.set(doc(db, `users/${ALICE}/dailySummaries/${today}`), {
        date: today,
        goalCount: 1,
        completedSdgs: [12],
        totalPoints: 10,
        totalCo2Grams: 500,
        categoryCo2Grams: {recycling: 500},
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      });
      await assertSucceeds(batch.commit());
    });

  test('the widest client transaction (21 user fields) passes', async () => {
    await seed(`users/${ALICE}`, {
      ...baseUserDoc,
      mascots: [{id: 'm1', speciesId: 'seed', mascotPoints: 0}],
      activeMascotId: 'm1',
      activeMultiDayChallenge: {templateId: 'md1', currentDay: 2},
    });
    const db = aliceDb();
    const batch = writeBatch(db);
    batch.set(doc(db, logPath), validLog);
    const userUpdate = {
      points: 10,
      level: 1,
      currentStreak: 1,
      longestStreak: 1,
      lastActionDate: serverTimestamp(),
      lastActionUtcOffsetMinutes: 540,
      totalCo2Grams: 500,
      totalActionsCount: increment(1),
      sdgStats: {12: {count: 1, co2: 500}},
      categoryActionCounts: {recycling: 1},
      uniqueActionIds: arrayUnion(ACTION_ID),
      mascots: [{id: 'm1', speciesId: 'seed', mascotPoints: 10}],
      eggPendingDiscovery: true,
      eggPendingDiscoverySince: Timestamp.now(),
      challengeCompletedDate: '2026-06-10',
      challengeStreak: 1,
      challengesCompleted: 1,
      recentChallengeIds: ['recycling_1'],
      unlockedFactDates: arrayUnion('2026-06-10'),
      activeMultiDayChallenge: {},
      completedMultiDayChallenges: arrayUnion('md1'),
    };
    expect(Object.keys(userUpdate)).toHaveLength(21);
    batch.update(doc(db, `users/${ALICE}`), userUpdate);
    await assertSucceeds(batch.commit());
  });

  test('rejects a standalone create (no user-doc update)', async () => {
    await assertFails(setDoc(doc(aliceDb(), logPath), validLog));
  });

  test('rejects a create that does not count the action', async () => {
    const db = aliceDb();
    const batch = writeBatch(db);
    batch.set(doc(db, logPath), validLog);
    batch.update(doc(db, `users/${ALICE}`), {
      lastActionDate: serverTimestamp(),
    });
    await assertFails(batch.commit());
  });

  test('rejects points that disagree with the action library', async () => {
    await assertFails(logActionBatch(aliceDb(), {points: 9999}));
  });

  test('rejects co2Grams that disagree with the action library',
    async () => {
      await assertFails(logActionBatch(aliceDb(), {co2Grams: 999999}));
    });

  test('rejects an entry missing a required field', async () => {
    const {co2Grams, ...missingCo2} = validLog;
    const db = aliceDb();
    const batch = writeBatch(db);
    batch.set(doc(db, logPath), missingCo2);
    batch.update(doc(db, `users/${ALICE}`), {
      lastActionDate: serverTimestamp(),
      totalActionsCount: increment(1),
    });
    await assertFails(batch.commit());
  });

  test('rejects fields outside the whitelist', async () => {
    await assertFails(logActionBatch(aliceDb(), {bonus: 1}));
  });

  test('rejects points above the hard cap even if the library agrees',
    async () => {
      // points == library still has to clear the absolute 0..10000 bound.
      await seed('actionLibrary/whale', {points: 20000, co2Grams: 1});
      await assertFails(
        logActionBatch(aliceDb(), {
          actionId: 'whale',
          points: 20000,
          co2Grams: 1,
        }),
      );
    });

  test('rejects loggedAt more than 24h in the past', async () => {
    await assertFails(
      logActionBatch(aliceDb(), {loggedAt: secondsAgo(25 * 3600)}),
    );
  });

  test('rejects loggedAt more than 24h in the future', async () => {
    await assertFails(
      logActionBatch(aliceDb(), {loggedAt: secondsAgo(-25 * 3600)}),
    );
  });

  test('allows a note at the 200-char limit', async () => {
    await assertSucceeds(
      logActionBatch(aliceDb(), {note: 'x'.repeat(200)}),
    );
  });

  test('rejects a note over 200 chars', async () => {
    await assertFails(
      logActionBatch(aliceDb(), {note: 'x'.repeat(201)}),
    );
  });

  test('allows an explicitly null note', async () => {
    await assertSucceeds(logActionBatch(aliceDb(), {note: null}));
  });

  test('allows relatedSdgs up to 17 entries', async () => {
    await assertSucceeds(
      logActionBatch(aliceDb(), {
        relatedSdgs: Array.from({length: 17}, (_, i) => `${i + 1}`),
      }),
    );
  });

  test('rejects relatedSdgs that are not SDG ids', async () => {
    await assertFails(
      logActionBatch(aliceDb(), {relatedSdgs: ['x'.repeat(1000)]}),
    );
  });

  test('rejects relatedSdgs over 17 entries', async () => {
    await assertFails(
      logActionBatch(aliceDb(), {
        relatedSdgs: Array.from({length: 18}, (_, i) => `${i + 1}`),
      }),
    );
  });

  test('rejects a second entry inside the 5s rate-limit window',
    async () => {
      await seed(`users/${ALICE}`, {
        ...baseUserDoc,
        lastActionDate: Timestamp.now(),
      });
      await assertFails(logActionBatch(aliceDb()));
    });

  test('allows an entry once the rate-limit window has passed', async () => {
    await seed(`users/${ALICE}`, {
      ...baseUserDoc,
      lastActionDate: secondsAgo(10),
    });
    await assertSucceeds(logActionBatch(aliceDb()));
  });

  test('a verified password account can log', async () => {
    await assertSucceeds(logActionBatch(alicePasswordDb(true)));
  });

  test('an unverified password account cannot log', async () => {
    await assertFails(logActionBatch(alicePasswordDb(false)));
  });

  test('a Google account can log', async () => {
    await assertSucceeds(logActionBatch(aliceProviderDb('google.com')));
  });

  test('an anonymous account cannot log', async () => {
    await assertFails(logActionBatch(aliceProviderDb('anonymous')));
  });

  test('another user cannot create entries in someone else log',
    async () => {
      await assertFails(setDoc(doc(bobDb(), logPath), validLog));
    });

  test('entries are immutable (no update)', async () => {
    await seed(logPath, validLog);
    await assertFails(
      updateDoc(doc(aliceDb(), logPath), {points: 10}),
    );
  });

  test('entries cannot be deleted by the client', async () => {
    await seed(logPath, validLog);
    await assertFails(deleteDoc(doc(aliceDb(), logPath)));
  });

  // Phase 8.6: a log may instead match one of the user's own custom
  // transport actions. Templates are capped at 100 t (users are
  // isolated), and the log's points and co2Grams must equal them.
  describe('custom transport action logs', () => {
    const CUSTOM_ID = 'custom1';
    const customPath = `users/${ALICE}/customActions/${CUSTOM_ID}`;
    const template = {
      name: 'Chose Rail over Air',
      co2Grams: 112000,
      points: 105,
      category: 'transport',
      relatedSdgs: ['11', '13'],
      createdAt: Timestamp.now(),
    };
    const customLog = {
      actionId: CUSTOM_ID,
      actionName: 'Chose Rail over Air',
      category: 'transport',
      points: 105,
      co2Grams: 112000,
      loggedAt: Timestamp.now(),
    };

    function logCustomBatch(db, overrides = {}) {
      const batch = writeBatch(db);
      batch.set(doc(db, logPath), {...customLog, ...overrides});
      batch.update(doc(db, `users/${ALICE}`), {
        lastActionDate: serverTimestamp(),
        totalActionsCount: increment(1),
        totalCo2Grams: increment(112000),
      });
      return batch.commit();
    }

    test('a log matching the user template succeeds (no library doc)',
      async () => {
        await seed(customPath, template);
        await assertSucceeds(logCustomBatch(aliceDb()));
      });

    test('rejects a log whose points disagree with the template',
      async () => {
        await seed(customPath, template);
        await assertFails(logCustomBatch(aliceDb(), {points: 99999}));
      });

    test('rejects a log whose co2Grams disagree with the template',
      async () => {
        await seed(customPath, template);
        await assertFails(logCustomBatch(aliceDb(), {co2Grams: 1}));
      });

    test('rejects a custom log with no matching template', async () => {
      await assertFails(logCustomBatch(aliceDb()));
    });

    function logLargeBatch(db, co2Grams) {
      const batch = writeBatch(db);
      batch.set(doc(db, logPath), {...customLog, points: 1585, co2Grams});
      batch.update(doc(db, `users/${ALICE}`), {
        lastActionDate: serverTimestamp(),
        totalActionsCount: increment(1),
        totalCo2Grams: increment(co2Grams),
      });
      return batch.commit();
    }

    test('a 100 t banked journey passes the per-write cap', async () => {
      await seed(customPath, {...template, points: 1585, co2Grams: 100000000});
      await assertSucceeds(logLargeBatch(aliceDb(), 100000000));
    });

    test('a log above 100 t is rejected', async () => {
      await seed(customPath, {...template, points: 1585, co2Grams: 100000001});
      await assertFails(logLargeBatch(aliceDb(), 100000001));
    });
  });
});

describe('users/{userId}/garden/state', () => {
  const garden = {
    welcomed: true,
    birthdaySeeds: 1,
    seeds: {sunflower: 2, lavender: 1, gourd: 0},
    biomes: {left: {cols: 2, rows: 2}},
    beds: {
      home_0_1: {kind: 'gourd', waterings: 1, lastWatered: '2026-01-30'},
    },
  };
  const plant = {kind: 'sunflower', waterings: 0, lastWatered: ''};
  const change = (fields, db = aliceDb()) => changeGarden(db, fields);
  const stored = async () => (await getDoc(doc(aliceDb(), GARDEN_PATH))).data();

  test('the first write creates the garden', async () => {
    await assertSucceeds(getDoc(doc(aliceDb(), GARDEN_PATH)));
    await assertSucceeds(
      change({welcomed: true, seeds: {sunflower: increment(1)}}),
    );
    await assertFails(change({welcomed: false}));
    await assertFails(change({welcomed: deleteField()}));
    await assertFails(change({welcomed: 'yes'}));
  });

  test('owner can plant, water and move', async () => {
    await seed(GARDEN_PATH, garden);
    await assertSucceeds(change({
      seeds: {sunflower: increment(-1)}, beds: {home_1_1: plant},
    }));
    const watered = {waterings: 1, lastWatered: '2026-02-01'};
    await assertSucceeds(change({beds: {home_1_1: watered}}));
    await assertSucceeds(change({
      moved: {from: 'home_1_1', to: 'left_1_1'},
      beds: {home_1_1: deleteField(), left_1_1: {...plant, ...watered}},
    }));
    expect((await stored()).beds)
      .toEqual({...garden.beds, left_1_1: {...plant, ...watered}});
  });

  test('a watering may keep the count, as for a full-grown plant', async () => {
    await seed(GARDEN_PATH, garden);
    const watered = {waterings: 1, lastWatered: '2026-04-01'};
    await assertSucceeds(change({beds: {home_0_1: watered}}));
    expect((await stored()).beds.home_0_1).toEqual({kind: 'gourd', ...watered});
  });

  test('a seed in the ground needs no day of water', async () => {
    await seed(GARDEN_PATH, garden);
    const {lastWatered: _, ...bare} = plant;
    for (const [bed, sown] of [['home_0_0', plant], ['home_1_0', bare]]) {
      await assertSucceeds(change({
        seeds: {sunflower: increment(-1)}, beds: {[bed]: sown},
      }));
      await assertSucceeds(change({
        beds: {[bed]: {waterings: 1, lastWatered: '2026-01-31'}},
      }));
    }
  });

  test('planting stops at the last seed', async () => {
    await seed(GARDEN_PATH, garden);
    const plantIn = (bed, kind = 'sunflower') => change({
      seeds: {[kind]: increment(-1)}, beds: {[bed]: {...plant, kind}},
    });
    await assertSucceeds(plantIn('home_0_0'));
    await assertSucceeds(plantIn('home_1_0'));
    await assertFails(plantIn('home_2_0'));
    await assertFails(plantIn('home_2_0', 'gourd'));
    expect(Object.keys((await stored()).beds)).not.toContain('home_2_0');
  });

  describe('two devices that plant in one bed', () => {
    const plantIn = (bed, kind, back = {}) => change({
      planted: bed,
      seeds: {[kind]: increment(-1), ...back},
      beds: {[bed]: {...plant, kind}},
    });
    const gourdBack = {gourd: increment(1)};

    test('lose no seed: the second one waits in the bag', async () => {
      await seed(GARDEN_PATH, {...garden, seeds: {...garden.seeds, gourd: 1}});
      const before = await stored();
      for (const kind of ['sunflower', 'lavender', 'gourd']) {
        await assertFails(plantIn('home_0_1', kind));
      }
      expect(await stored()).toEqual(before);
    });

    test.each(['sunflower', 'lavender'])(
      'may change the plant for a %s, once', async (kind) => {
        await seed(GARDEN_PATH, garden);
        await assertSucceeds(plantIn('home_0_1', kind, gourdBack));
        await assertFails(plantIn('home_0_1', kind, gourdBack));
        const {seeds, beds} = await stored();
        expect(beds).toEqual({home_0_1: {...plant, kind}});
        expect(seeds).toEqual(
          {...garden.seeds, gourd: 1, [kind]: garden.seeds[kind] - 1});
      });

    test('give a golden lavender back', async () => {
      await seed(GARDEN_PATH, {
        ...garden, beds: {home_0_1: {...plant, kind: 'lavender'}},
      });
      await assertSucceeds(
        plantIn('home_0_1', 'sunflower', {lavender: increment(1)}));
      expect((await stored()).seeds.lavender).toBe(2);
    });

    test('get no more than the seed in the bed', async () => {
      await seed(GARDEN_PATH, garden);
      await assertFails(
        plantIn('home_0_1', 'sunflower', {gourd: increment(2)}));
      await assertFails(
        plantIn('home_0_1', 'sunflower', {pinwheel: increment(1)}));
      await assertFails(plantIn('home_0_1', 'sunflower',
        {...gourdBack, pinwheel: increment(1)}));
      await assertFails(plantIn('home_1_1', 'sunflower', gourdBack));
      await assertFails(change({
        planted: 'home_0_1',
        seeds: {sunflower: increment(-1), ...gourdBack},
      }));
      await assertFails(change({planted: 'home_0_1', seeds: gourdBack}));
    });

    test('may use a bed where late water left no plant', async () => {
      await seed(GARDEN_PATH, {
        ...garden,
        beds: {home_0_1: {waterings: 2, lastWatered: '2026-01-30'}},
      });
      await assertSucceeds(plantIn('home_0_1', 'sunflower'));
    });
  });

  describe('two devices that move plants', () => {
    const grown = {...plant, waterings: 7, lastWatered: '2026-01-30'};
    const gourd = garden.beds.home_0_1;
    const move = (from, to, moving) => change({
      moved: {from, to},
      beds: {[from]: deleteField(), [to]: moving},
    });

    test('never replace a plant', async () => {
      await seed(GARDEN_PATH, {
        ...garden, beds: {...garden.beds, home_1_1: grown},
      });
      await assertFails(move('home_0_1', 'home_1_1', gourd));
      expect((await stored()).beds).toEqual({...garden.beds, home_1_1: grown});
    });

    test('never copy a plant', async () => {
      await seed(GARDEN_PATH, garden);
      await assertSucceeds(move('home_0_1', 'home_1_1', gourd));
      await assertFails(move('home_0_1', 'home_2_2', gourd));
      expect((await stored()).beds).toEqual({home_1_1: gourd});
    });

    test('never take a newer plant for the one that has gone', async () => {
      await seed(GARDEN_PATH, garden);
      await assertSucceeds(move('home_0_1', 'home_1_1', gourd));
      await assertSucceeds(change({
        planted: 'home_0_1',
        seeds: {sunflower: increment(-1)},
        beds: {home_0_1: plant},
      }));
      await assertFails(move('home_0_1', 'home_2_2', gourd));
      await assertFails(move('home_0_1', 'home_1_1', gourd));
      expect((await stored()).beds)
        .toEqual({home_0_1: plant, home_1_1: gourd});
    });

    test('may use a bed where late water left no plant', async () => {
      await seed(GARDEN_PATH, {
        ...garden,
        beds: {...garden.beds, home_1_1: {waterings: 2, lastWatered: ''}},
      });
      await assertSucceeds(move('home_0_1', 'home_1_1', gourd));
      await assertSucceeds(move('home_1_1', 'home_0_1', gourd));
      await assertSucceeds(move('home_0_1', 'home_1_1', gourd));
    });

    test('empty only the bed that the move names', async () => {
      await seed(GARDEN_PATH, {
        ...garden, beds: {...garden.beds, home_1_1: grown},
      });
      await assertFails(change({beds: {home_1_1: deleteField()}}));
      await assertFails(change({
        moved: {from: 'home_0_1', to: 'home_2_2'},
        beds: {
          home_0_1: deleteField(), home_1_1: deleteField(), home_2_2: gourd,
        },
      }));
      await assertFails(change({
        moved: {from: 'home_0_1', to: 'home_2_2', by: 'x'},
        beds: {home_0_1: deleteField(), home_2_2: gourd},
      }));
      await assertFails(change({moved: 'home_0_1'}));
    });
  });

  test('a plant without a seed passes, since rules cannot loop', async () => {
    await seed(GARDEN_PATH, garden);
    await assertSucceeds(change({beds: {home_1_1: plant}}));
  });

  test('devices that water other beds keep the water of both', async () => {
    await seed(GARDEN_PATH, {
      ...garden, beds: {...garden.beds, home_1_1: plant},
    });
    // Each device computed its values before it saw the other's write.
    const day = '2026-02-02';
    await assertSucceeds(change(
      {beds: {home_0_1: {waterings: 2, lastWatered: day}}}, aliceDb(),
    ));
    await assertSucceeds(change(
      {beds: {home_1_1: {waterings: 1, lastWatered: day}}}, aliceDb(),
    ));
    expect((await stored()).beds).toEqual({
      home_0_1: {kind: 'gourd', waterings: 2, lastWatered: day},
      home_1_1: {kind: 'sunflower', waterings: 1, lastWatered: day},
    });
  });

  const water = (waterings, day) => change({
    wateredOn: day,
    beds: {home_0_1: {waterings, lastWatered: day}},
  });

  test('water that syncs late never replaces newer water', async () => {
    await seed(GARDEN_PATH, garden);
    for (let day = 5; day <= 12; day++) {
      const date = `2026-02-${String(day).padStart(2, '0')}`;
      await assertSucceeds(water(day - 3, date));
    }
    const before = await stored();
    await assertFails(water(3, '2026-02-05'));
    expect(await stored()).toEqual(before);
    expect(before.beds.home_0_1).toEqual({
      kind: 'gourd', waterings: 9, lastWatered: '2026-02-12',
    });
    // Another bed on the same day.
    await assertSucceeds(water(9, '2026-02-12'));
  });

  test('late rain is refused with its payment', async () => {
    const userPath = `users/${ALICE}`;
    await seed(GARDEN_PATH, {...garden, wateredOn: '2026-02-12'});
    await seed(userPath, {...SIGN_UP_DOC, ...baseUserDoc, points: 30});
    const rain = (day) => buyInGarden(aliceDb(), {
      wateredOn: day, beds: {home_0_1: {waterings: 2, lastWatered: day}},
    }, 15);
    await assertFails(rain('2026-02-05'));
    expect((await getDoc(doc(aliceDb(), userPath))).data())
      .not.toHaveProperty('pointsSpent');
    await assertSucceeds(rain('2026-02-13'));
  });

  test('the day of water is at most one day ahead', async () => {
    const day = (ahead) => new Date(Date.now() + ahead * 86400000)
      .toISOString().slice(0, 10);
    await seed(GARDEN_PATH, garden);
    await assertFails(change({wateredOn: day(2)}));
    await assertSucceeds(change({wateredOn: day(0)}));
    await assertSucceeds(change({wateredOn: day(1)}));
    await assertFails(change({wateredOn: day(0)}));
    await assertFails(change({wateredOn: deleteField()}));
    await assertSucceeds(change({seeds: {sunflower: increment(-1)}}));
  });

  test('after a flight west, water keeps the later stored day', async () => {
    const day = (ahead) => new Date(Date.now() + ahead * 86400000)
      .toISOString().slice(0, 10);
    await seed(GARDEN_PATH, {...garden, wateredOn: day(1)});
    const west = (wateredOn) => change({
      wateredOn, beds: {home_0_1: {waterings: 2, lastWatered: day(0)}},
    });
    await assertFails(west(day(0)));
    await assertSucceeds(west(day(1)));
  });

  test.each([
    20260212, 'today', '2026-2-12', '2026-02-12T00', '2026-13-01',
    Timestamp.now(), null,
  ])('rejects %s as the day of water', async (wateredOn) => {
    await seed(GARDEN_PATH, garden);
    await assertFails(change({wateredOn}));
  });

  describe('the golden drop of an eco action', () => {
    const offer = (day, more = {}) => change({
      goldenDrop: {day, bed: 'home_0_1', kind: 'gourd', ...more},
    });
    const claim = (day = '2026-02-01', wateredOn = '') => change({
      wateredOn,
      beds: {home_0_1: {waterings: 2}},
      goldenDrop: {day, bed: ''},
    });

    test('comes once a day', async () => {
      await seed(GARDEN_PATH, garden);
      await assertSucceeds(offer('2026-02-01'));
      await assertSucceeds(offer('2026-02-01'));
      await assertFails(offer('2026-02-01', {bed: 'home_1_1'}));
      await assertFails(offer('2026-01-31'));
      await assertSucceeds(claim());
      await assertFails(offer('2026-02-01'));
      expect((await stored()).beds.home_0_1)
        .toEqual({...garden.beds.home_0_1, waterings: 2});
      await assertSucceeds(offer('2026-02-02'));
    });

    test('a claim empties only the bed, and may come twice', async () => {
      await seed(GARDEN_PATH, garden);
      await assertFails(claim());
      await assertSucceeds(offer('2026-02-01'));
      await assertFails(change({goldenDrop: {bed: '', kind: 'dewdrop'}}));
      await assertFails(change({goldenDrop: deleteField()}));
      await assertSucceeds(change({seeds: {sunflower: increment(-1)}}));
      await assertSucceeds(claim());
      await assertSucceeds(claim());
    });

    test('a late claim never takes growth away', async () => {
      await seed(GARDEN_PATH, garden);
      await assertSucceeds(offer('2026-02-01'));
      await assertSucceeds(claim());
      await assertSucceeds(water(3, '2026-02-02'));
      const watered = await stored();
      await assertFails(claim());
      await assertFails(claim('2026-02-01', '2026-02-01'));
      expect(await stored()).toEqual(watered);

      await assertSucceeds(offer('2026-02-03'));
      const offered = await stored();
      await assertFails(claim('2026-02-01', '2026-02-02'));
      expect(await stored()).toEqual(offered);
      await assertSucceeds(claim('2026-02-03', '2026-02-02'));
    });

    test('a late clear leaves a newer drop', async () => {
      const clear = (day) => change({goldenDrop: {day, bed: ''}});
      await seed(GARDEN_PATH, garden);
      await assertSucceeds(offer('2026-02-01'));
      await assertSucceeds(offer('2026-02-02'));
      await assertFails(clear('2026-02-01'));
      await assertSucceeds(clear('2026-02-02'));
    });

    test.each([
      ['a day far ahead', {day: '2999-01-01'}],
      ['no real day', {day: 'today'}],
      ['a number as the bed', {bed: 1}],
      ['a long bed', {bed: 'x'.repeat(17)}],
      ['a number as the kind', {kind: 1}],
      ['a long kind', {kind: 'x'.repeat(33)}],
      ['an unknown field', {points: 1}],
    ])('rejects %s', async (_, more) => {
      await seed(GARDEN_PATH, garden);
      await assertFails(offer('2026-02-01', more));
    });
  });

  test('rain waters the largest garden in one write', async () => {
    await seed(GARDEN_PATH, {
      ...garden,
      biomes: Object.fromEntries(
        ['home', 'left', 'right'].map((it) => [it, {cols: 5, rows: 5}]),
      ),
      beds: allBeds(9, '2026-01-30'),
    });
    await seed(`users/${ALICE}`, {...SIGN_UP_DOC, ...baseUserDoc, points: 15});
    await assertSucceeds(
      buyInGarden(aliceDb(), {
        wateredOn: '2026-01-31', beds: allBeds(10, '2026-01-31'),
      }, 15),
    );
    await assertFails(change({beds: {home_5_0: plant}}));
    await testEnv.withSecurityRulesDisabled((context) => changeGarden(
      context.firestore(), {beds: {right_4_4: deleteField()}},
    ));
    const moving = (await stored()).beds.right_4_3;
    await assertSucceeds(change({
      moved: {from: 'right_4_3', to: 'right_4_4'},
      beds: {right_4_4: moving, right_4_3: deleteField()},
    }));
  });

  test.each([
    'flood', '1_3', 'home_5_0', 'home_0_5', 'desert_0_0', 'left_0_0x',
    'left_00_0', 'right_0_0', 'home_3_0', 'home_0_3', 'left_2_0',
    'left_0_2',
  ])('rejects a plant in %s', async (bed) => {
    await assertFails(change({beds: {[bed]: plant}}));
    await seed(GARDEN_PATH, garden);
    await assertFails(change({beds: {[bed]: plant}}));
  });

  test('plants go only in the beds of the bought size', async () => {
    const sides = [0, 1, 2, 3, 4];
    const lists = (bed, {cols, rows}) => bed.col < cols && bed.row < rows;
    for (const biome of ['home', 'left', 'right']) {
      for (const size of [{cols: 3, rows: 4}, {cols: 4, rows: 3}]) {
        await seed(GARDEN_PATH, {...garden, biomes: {[biome]: size}, beds: {}});
        for (const col of sides) {
          for (const row of sides) {
            const write = change({beds: {[`${biome}_${col}_${row}`]: plant}});
            await (lists({col, row}, size)
              ? assertSucceeds(write) : assertFails(write));
          }
        }
      }
    }
  });

  test.each([
    ['an unknown seed', {seeds: {cactus: 1}}],
    ['a golden lavender without a birthday',
      {seeds: {lavender: increment(1)}}],
    ['a fraction of a seed', {seeds: {gourd: 0.5}}],
    ['a text', {seeds: {gourd: '1'}}],
    ['less than no seeds', {seeds: {gourd: -1}}],
    ['too many seeds', {seeds: {gourd: 10000}}],
    ['an emptied bag', {seeds: {}}],
    ['a lost seed kind', {seeds: {gourd: deleteField()}}],
    ['an unknown field', {bonus: 1}],
    ['a number as the planted bed', {planted: 1}],
    ['beds that are no map', {beds: 'big'}],
    ['beds that are a list', {beds: ['home_0_0']}],
    ['seeds that are no map', {seeds: [1]}],
    ['biomes that are no map', {biomes: 5}],
    ['no beds', {beds: deleteField()}],
    ['an unknown biome', {biomes: {desert: {cols: 2, rows: 2}}}],
    ['a large new biome', {biomes: {right: {cols: 3, rows: 2}}}],
    ['two lines at once', {biomes: {left: {cols: 3, rows: 3}}}],
    ['one line for another', {biomes: {left: {cols: 1, rows: 4}}}],
    ['a smaller biome', {biomes: {left: {cols: 2, rows: 1}}}],
    ['a lost biome', {biomes: {left: deleteField()}}],
    ['an odd size', {biomes: {left: {cols: 2.5, rows: 2.5}}}],
    ['a size with more', {biomes: {left: {cols: 3, x: 1}}}],
    ['a large home', {biomes: {home: {cols: 4, rows: 4}}}],
    ['a small home', {biomes: {home: {cols: 2, rows: 2}}}],
    ['two biomes at once', {
      biomes: {right: {cols: 2, rows: 2}, left: {cols: 3}},
    }],
  ])('rejects %s', async (_, fields) => {
    await seed(GARDEN_PATH, garden);
    await assertFails(change(fields));
  });

  const rich = {...SIGN_UP_DOC, ...baseUserDoc, points: 5000, pointsSpent: 10};
  const buy = (fields, price) => buyInGarden(aliceDb(), fields, price);
  const grow = (biome, cols, rows) => ({
    biomes: {[biome]: {cols: increment(cols), rows: increment(rows)}},
  });

  test('a biome comes 2x2 and grows a line at a time to 5x5', async () => {
    await seed(`users/${ALICE}`, rich);
    await seed(GARDEN_PATH, garden);
    await assertSucceeds(buy(grow('right', 2, 2), 600));
    // The same purchase from a second device.
    await assertFails(buy(grow('right', 2, 2), 600));
    for (const [cols, rows, price] of
      [[1, 0, 80], [0, 1, 120], [1, 0, 120], [1, 0, 120]]) {
      await assertSucceeds(buy(grow('right', cols, rows), price));
    }
    await assertFails(buy(grow('right', 1, 0), 1000));
  });

  test.each([
    ['a seed', {seeds: {gourd: increment(1)}}, 75],
    ['the second sunflower', {seeds: {sunflower: increment(1)}}, 75],
    ['three seeds', {seeds: {gourd: increment(3)}}, 225],
    ['a new biome', grow('right', 2, 2), 600],
    ['a column', grow('left', 1, 0), 80],
    ['a row', grow('left', 0, 1), 80],
    // The free home is not stored before its first line.
    ['the first home column', grow('home', 4, 3), 120],
    ['the first home row', grow('home', 3, 4), 120],
  ])('%s comes only for its price', async (_, fields, price) => {
    await seed(`users/${ALICE}`, rich);
    await seed(GARDEN_PATH, garden);
    await assertFails(change(fields));
    await assertFails(buy(fields, 0));
    await assertFails(buy(fields, price - 1));
    await assertSucceeds(buy(fields, price));
  });

  test('a line of a grown biome costs by its beds', async () => {
    await seed(`users/${ALICE}`, rich);
    await seed(GARDEN_PATH, {
      ...garden, biomes: {home: {cols: 4, rows: 3}},
    });
    await assertFails(buy(grow('home', 0, 1), 120));
    await assertSucceeds(buy(grow('home', 0, 1), 160));
  });

  test('one payment buys one thing', async () => {
    await seed(`users/${ALICE}`, rich);
    await seed(GARDEN_PATH, garden);
    const seeds = {gourd: increment(1)};
    await assertFails(
      buy({seeds: {...seeds, trumpet: increment(1)}}, 75),
    );
    await assertFails(buy({seeds, ...grow('right', 2, 2)}, 600));
    // A birthday gift does not pay for another seed.
    await assertFails(buy(
      {birthdaySeeds: 2, seeds: {...seeds, lavender: increment(1)}}, 0,
    ));
    const db = aliceDb();
    const twice = writeBatch(db);
    for (const kind of ['gourd', 'trumpet']) {
      twice.set(
        doc(db, GARDEN_PATH),
        {seeds: {[kind]: increment(1)}},
        {merge: true},
      );
    }
    twice.update(doc(db, `users/${ALICE}`), {pointsSpent: increment(75)});
    await assertFails(twice.commit());
  });

  test('a rain is water, which is free by hand', async () => {
    await seed(`users/${ALICE}`, rich);
    await seed(GARDEN_PATH, garden);
    const rain = {
      wateredOn: '2026-01-31',
      beds: {home_0_1: {waterings: 2, lastWatered: '2026-01-31'}},
    };
    await assertSucceeds(buy(rain, 15));
    await seed(GARDEN_PATH, garden);
    await assertSucceeds(change(rain));
  });

  test('water keeps the kind that only a newer app knows', async () => {
    const newer = {kind: 'moonflower', petals: 7};
    await seed(GARDEN_PATH, {
      ...garden, beds: {...garden.beds, home_2_2: newer},
    });
    await assertSucceeds(change({
      wateredOn: '2026-01-31',
      beds: {home_0_1: {waterings: 2, lastWatered: '2026-01-31'}},
    }));
    expect((await stored()).beds.home_2_2).toEqual(newer);
  });

  test('the first seed comes once, and more only for points', async () => {
    const more = (kind, count, fields = {}) =>
      change({...fields, seeds: {[kind]: increment(count)}});
    await seed(`users/${ALICE}`, {...SIGN_UP_DOC, ...baseUserDoc, points: 90});
    await assertFails(more('sunflower', 1));
    await assertFails(more('sunflower', 2, {welcomed: true}));
    await assertFails(more('gourd', 1, {welcomed: true}));
    await assertSucceeds(more('sunflower', 1, {welcomed: true}));
    await assertFails(more('sunflower', 1, {welcomed: true}));
    await assertFails(more('sunflower', 1));
    await assertFails(more('gourd', 1));
    const seeds = {gourd: increment(1)};
    await assertFails(buyInGarden(aliceDb(), {seeds}, 0));
    await assertSucceeds(buyInGarden(aliceDb(), {seeds}, 75));
  });

  test('a birthday seed comes with its claim, once', async () => {
    const claim = (birthdaySeeds, seeds) =>
      change({birthdaySeeds, seeds: {lavender: increment(seeds)}});
    await seed(GARDEN_PATH, garden);
    await assertFails(claim(2, 2));
    await assertSucceeds(claim(3, 2));
    await assertFails(claim(3, 2));
    await assertFails(claim(2, 0));
    await assertFails(claim(1001, 998));
    await assertFails(change({birthdaySeeds: 3.5}));
    await assertFails(change({birthdaySeeds: deleteField()}));
  });

  test('only the verified owner reads and writes, and only here', async () => {
    const fields = {seeds: {sunflower: increment(-1)}};
    await seed(GARDEN_PATH, garden);
    for (const db of [bobDb(), anonDb()]) {
      await assertFails(getDoc(doc(db, GARDEN_PATH)));
      await assertFails(change(fields, db));
    }
    await assertFails(change(fields, alicePasswordDb(false)));
    await assertSucceeds(change(fields, alicePasswordDb(true)));
    await assertFails(deleteDoc(doc(aliceDb(), GARDEN_PATH)));
    await assertFails(
      setDoc(doc(aliceDb(), `users/${ALICE}/garden/second`), {welcomed: true}),
    );
  });
});

describe('users/{userId} pointsSpent', () => {
  const userPath = `users/${ALICE}`;
  const rich = {
    ...SIGN_UP_DOC, ...baseUserDoc, points: 5000, level: 9, pointsSpent: 100,
  };
  const update = (data, db = aliceDb()) => updateDoc(doc(db, userPath), data);

  test('rises and stays within the points', async () => {
    await seed(userPath, rich);
    for (const pointsSpent of [99, deleteField(), 100.5, '200', 5001]) {
      await assertFails(update({pointsSpent}));
    }
    await assertSucceeds(update({pointsSpent: 5000}));
  });

  test('starts with the first purchase', async () => {
    await seed(userPath, {...SIGN_UP_DOC, ...baseUserDoc, points: 80});
    await assertSucceeds(update({pointsSpent: increment(75)}));
    await assertFails(update({pointsSpent: increment(75)}));
  });

  test.each([
    ['points', {points: 6000}],
    ['a level', {level: 10}],
    ['a profile field', {language: 'ja'}],
  ])('a payment never changes %s', async (_, change) => {
    await seed(userPath, rich);
    await assertFails(update({...change, pointsSpent: increment(75)}));
  });

  test('a second device cannot spend the same balance', async () => {
    await seed(userPath, {...rich, pointsSpent: 4900});
    await assertSucceeds(
      buyInGarden(aliceDb(), {seeds: {gourd: increment(1)}}, 75),
    );
    // Nothing of the refused batch stays, in either document.
    await assertFails(
      buyInGarden(aliceDb(), {seeds: {trumpet: increment(1)}}, 75),
    );
    const garden = (await getDoc(doc(aliceDb(), GARDEN_PATH))).data();
    const user = (await getDoc(doc(aliceDb(), userPath))).data();
    expect(garden).toEqual({seeds: {gourd: 1}});
    expect(user.pointsSpent).toBe(4975);
  });

  test('a lost user document brings no balance back', async () => {
    await seed(GARDEN_PATH, {seeds: {sunflower: 40}});
    await assertFails(writeUser({points: 5000}));
    await assertSucceeds(writeUser({}));
    await assertFails(
      buyInGarden(aliceDb(), {seeds: {sunflower: increment(1)}}, 75),
    );
  });

  test('a new account cannot bring points spent', async () => {
    await assertFails(writeUser({pointsSpent: 0}));
    await assertFails(writeUser({garden: {}}));
    await assertSucceeds(writeUser({}));
  });

  test('only the verified owner pays', async () => {
    const pay = {pointsSpent: increment(75)};
    await seed(userPath, rich);
    await assertFails(update(pay, bobDb()));
    await assertFails(update(pay, anonDb()));
    await assertFails(update(pay, alicePasswordDb(false)));
    await assertSucceeds(update(pay, alicePasswordDb(true)));
  });

  test('a scoring write still works after a purchase', async () => {
    await seed(userPath, {
      ...rich, totalActionsCount: 3, lastActionDate: secondsAgo(60),
    });
    await assertSucceeds(update({
      points: 5010,
      totalActionsCount: 4,
      lastActionDate: serverTimestamp(),
    }));
  });
});

describe('users/{userId}/customActions/{actionId}', () => {
  const customPath = `users/${ALICE}/customActions/c1`;
  const userPath = `users/${ALICE}`;
  const validCustom = {
    name: 'Chose Rail over Air',
    co2Grams: 112000,
    points: 105,
    category: 'transport',
    relatedSdgs: ['11', '13'],
    createdAt: Timestamp.now(),
  };

  function createTemplate(db, data = validCustom, path = customPath) {
    const batch = writeBatch(db);
    batch.set(doc(db, path), data);
    batch.update(doc(db, userPath), {
      lastCustomActionAt: serverTimestamp(),
      lastCustomActionId: path.split('/').pop(),
    });
    return batch.commit();
  }

  beforeEach(async () => {
    await seed(userPath, baseUserDoc);
  });

  test('owner can create a valid template', async () => {
    await assertSucceeds(createTemplate(aliceDb()));
  });

  test('rejects a missing required field', async () => {
    const {points, ...noPoints} = validCustom;
    await assertFails(createTemplate(aliceDb(), noPoints));
  });

  test('rejects relatedSdgs that are not SDG ids', async () => {
    await assertFails(
      createTemplate(aliceDb(), {
        ...validCustom,
        relatedSdgs: ['x'.repeat(1000)],
      }),
    );
  });

  test('rejects negative co2Grams', async () => {
    await assertFails(
      createTemplate(aliceDb(), {...validCustom, co2Grams: -1}),
    );
  });

  test('accepts co2Grams at the 100 t ceiling', async () => {
    await assertSucceeds(
      createTemplate(aliceDb(), {...validCustom, co2Grams: 100000000}),
    );
  });

  test('rejects co2Grams above the 100 t ceiling', async () => {
    await assertFails(
      createTemplate(aliceDb(), {...validCustom, co2Grams: 100000001}),
    );
  });

  test('rejects points above the 10000 ceiling', async () => {
    await assertFails(
      createTemplate(aliceDb(), {...validCustom, points: 10001}),
    );
  });

  test('rejects fields outside the whitelist', async () => {
    await assertFails(
      createTemplate(aliceDb(), {...validCustom, bonus: 1}),
    );
  });

  test('templates are immutable (no update)', async () => {
    await seed(customPath, validCustom);
    await assertFails(
      updateDoc(doc(aliceDb(), customPath), {co2Grams: 1}),
    );
  });

  test('owner can delete a template', async () => {
    await seed(customPath, validCustom);
    await assertSucceeds(deleteDoc(doc(aliceDb(), customPath)));
  });

  test('another user cannot read or create', async () => {
    await seed(customPath, validCustom);
    await assertFails(getDoc(doc(bobDb(), customPath)));
    await assertFails(
      setDoc(doc(bobDb(), `users/${ALICE}/customActions/c2`), validCustom),
    );
  });

  describe('rate gate', () => {
    test('a template create without the user bump is denied', async () => {
      await assertFails(setDoc(doc(aliceDb(), customPath), validCustom));
    });

    test('a template create with no user doc is denied', async () => {
      await testEnv.clearFirestore();
      const db = aliceDb();
      const batch = writeBatch(db);
      batch.set(doc(db, customPath), validCustom);
      batch.set(doc(db, userPath), {
        ...baseUserDoc,
        lastCustomActionAt: serverTimestamp(),
        lastCustomActionId: 'c1',
      });
      await assertFails(batch.commit());
    });

    test('a batch of two creates on one bump is denied', async () => {
      const db = aliceDb();
      const batch = writeBatch(db);
      batch.set(doc(db, customPath), validCustom);
      batch.set(doc(db, `${customPath}2`), validCustom);
      batch.update(doc(db, userPath), {
        lastCustomActionAt: serverTimestamp(),
        lastCustomActionId: 'c1',
      });
      await assertFails(batch.commit());
    });

    test('a bump that names another template is denied', async () => {
      const db = aliceDb();
      const batch = writeBatch(db);
      batch.set(doc(db, customPath), validCustom);
      batch.update(doc(db, userPath), {
        lastCustomActionAt: serverTimestamp(),
        lastCustomActionId: 'other',
      });
      await assertFails(batch.commit());
    });

    test('a second create within 5s is denied', async () => {
      await seed(userPath, {...baseUserDoc, lastCustomActionAt: secondsAgo(1)});
      await assertFails(createTemplate(aliceDb()));
    });

    test('a create more than 5s after the last one is allowed', async () => {
      await seed(userPath, {...baseUserDoc, lastCustomActionAt: secondsAgo(30)});
      await assertSucceeds(createTemplate(aliceDb()));
    });

    test('back to back creates are denied after the first', async () => {
      await assertSucceeds(createTemplate(aliceDb()));
      await assertFails(
        createTemplate(aliceDb(), validCustom, `${customPath}2`),
      );
    });

    test('a client timestamp for lastCustomActionAt is denied', async () => {
      await assertFails(
        updateDoc(doc(aliceDb(), userPath), {
          lastCustomActionAt: Timestamp.now(),
        }),
      );
    });

    test('a client timestamp in the batch is denied', async () => {
      const db = aliceDb();
      const batch = writeBatch(db);
      batch.set(doc(db, customPath), validCustom);
      batch.update(doc(db, userPath), {
        lastCustomActionAt: Timestamp.now(),
        lastCustomActionId: 'c1',
      });
      await assertFails(batch.commit());
    });

    test('removing lastCustomActionAt is denied', async () => {
      await seed(userPath, {...baseUserDoc, lastCustomActionAt: secondsAgo(60)});
      await assertFails(
        updateDoc(doc(aliceDb(), userPath), {
          lastCustomActionAt: deleteField(),
        }),
      );
    });
  });
});

describe('users/{userId}/dailySummaries/{summaryId}', () => {
  const SUMMARY_ID = new Date().toISOString().slice(0, 10);
  const summaryPath = `users/${ALICE}/dailySummaries/${SUMMARY_ID}`;

  const validSummary = {
    date: SUMMARY_ID,
    goalCount: 1,
    completedSdgs: [12, 13],
    totalPoints: 10,
    totalCo2Grams: 500,
    categoryCo2Grams: {recycling: 500},
    createdAt: Timestamp.now(),
    updatedAt: Timestamp.now(),
  };

  // Summaries must ride the scoring write, which bumps lastActionDate.
  function coupledSummary(db, data, id = SUMMARY_ID, update = false) {
    const batch = writeBatch(db);
    const ref = doc(db, `users/${ALICE}/dailySummaries/${id}`);
    update ? batch.update(ref, data) : batch.set(ref, data);
    batch.update(doc(db, `users/${ALICE}`), {
      lastActionDate: serverTimestamp(),
    });
    return batch.commit();
  }

  beforeEach(async () => {
    await seed(`users/${ALICE}`, baseUserDoc);
  });

  test('owner can read their own summary', async () => {
    await seed(summaryPath, validSummary);
    await assertSucceeds(getDoc(doc(aliceDb(), summaryPath)));
  });

  test('another user cannot read it', async () => {
    await seed(summaryPath, validSummary);
    await assertFails(getDoc(doc(bobDb(), summaryPath)));
  });

  test('owner can create a well-formed summary', async () => {
    await assertSucceeds(coupledSummary(aliceDb(), validSummary));
  });

  test('rejects a summary written outside the scoring write', async () => {
    await assertFails(setDoc(doc(aliceDb(), summaryPath), validSummary));
  });

  test('owner can increment an existing summary', async () => {
    await seed(summaryPath, validSummary);
    await assertSucceeds(
      coupledSummary(
        aliceDb(),
        {
          goalCount: increment(1),
          totalPoints: increment(10),
          totalCo2Grams: increment(500),
          'categoryCo2Grams.recycling': increment(500),
          updatedAt: serverTimestamp(),
        },
        SUMMARY_ID,
        true,
      ),
    );
  });

  test('rejects a non-date document id', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {...validSummary, date: 'junk'}, 'junk'),
    );
  });

  test('rejects a date field that mismatches the id', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        date: '2026-01-01',
      }),
    );
  });

  test('rejects fields outside the whitelist', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        payload: 'x'.repeat(100),
      }),
    );
  });

  test('rejects negative totals', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        totalPoints: -5,
      }),
    );
  });

  test('rejects a non-integer goalCount', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        goalCount: 1.5,
      }),
    );
  });

  test('rejects completedSdgs over 17 entries', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        completedSdgs: Array.from({length: 18}, (_, i) => i + 1),
      }),
    );
  });

  test('rejects completedSdgs that are not SDG numbers', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {...validSummary, completedSdgs: ['x']}),
    );
  });

  test('rejects an unknown category key', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        categoryCo2Grams: {junk: 500},
      }),
    );
  });

  test('rejects a non-integer category value', async () => {
    await assertFails(
      coupledSummary(aliceDb(), {
        ...validSummary,
        categoryCo2Grams: {recycling: 'x'.repeat(100)},
      }),
    );
  });

  test('rejects a summary for a day far from today', async () => {
    for (const id of ['1990-01-01', '2999-01-01']) {
      await assertFails(
        coupledSummary(aliceDb(), {...validSummary, date: id}, id),
      );
    }
  });

  test('accepts yesterday and tomorrow for clients in other zones',
    async () => {
      for (const offsetDays of [-1, 1]) {
        const id = new Date(Date.now() + offsetDays * 86400000)
          .toISOString()
          .slice(0, 10);
        await testEnv.clearFirestore();
        await seed(`users/${ALICE}`, baseUserDoc);
        await assertSucceeds(
          coupledSummary(aliceDb(), {...validSummary, date: id}, id),
        );
      }
    });

  test('another user cannot write it', async () => {
    await assertFails(
      setDoc(doc(bobDb(), summaryPath), validSummary),
    );
  });

  test('summaries cannot be deleted by the client', async () => {
    await seed(summaryPath, validSummary);
    await assertFails(deleteDoc(doc(aliceDb(), summaryPath)));
  });

  test('an unverified password account cannot write summaries',
    async () => {
      await assertFails(
        coupledSummary(alicePasswordDb(false), validSummary),
      );
    });
});

describe('read-only collections', () => {
  const cases = [
    ['actionLibrary', 'a1'],
    ['mascotSpecies', 's1'],
    ['cosmeticItems', 'c1'],
  ];

  for (const [collection, id] of cases) {
    test(`${collection} is readable when authenticated`, async () => {
      await seed(`${collection}/${id}`, {name: 'x'});
      await assertSucceeds(getDoc(doc(aliceDb(), `${collection}/${id}`)));
    });

    test(`${collection} is not client-writable`, async () => {
      await assertFails(
        setDoc(doc(aliceDb(), `${collection}/${id}`), {name: 'x'}),
      );
    });
  }
});
