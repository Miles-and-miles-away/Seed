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

describe('users/{userId}/gardenBeds/{bedId}', () => {
  const bedPath = `users/${ALICE}/gardenBeds/1_3`;
  const seedling = {kind: 'sunflower', waterings: 0};
  const watered = {kind: 'sunflower', waterings: 1, lastWatered: '2026-01-31'};

  test('owner can plant, water, move and read', async () => {
    const db = aliceDb();
    await assertSucceeds(setDoc(doc(db, bedPath), seedling));
    await assertSucceeds(setDoc(doc(db, bedPath), watered));
    const batch = writeBatch(db);
    batch.delete(doc(db, bedPath));
    batch.set(doc(db, `users/${ALICE}/gardenBeds/5_5`), watered);
    await assertSucceeds(batch.commit());
    await assertSucceeds(getDoc(doc(db, `users/${ALICE}/gardenBeds/5_5`)));
  });

  test.each([
    ['no kind', {waterings: 0}],
    ['a long kind', {...seedling, kind: 'x'.repeat(31)}],
    ['negative waterings', {...seedling, waterings: -1}],
    ['too many waterings', {...seedling, waterings: 100001}],
    ['fractional waterings', {...seedling, waterings: 0.5}],
    ['a bad day', {...watered, lastWatered: 'yesterday'}],
    ['a null day', {...watered, lastWatered: null}],
    ['a day far ahead', {...watered, lastWatered: '9998-01-01'}],
    ['an empty kind', {...seedling, kind: ''}],
    ['an unknown field', {...seedling, bonus: 1}],
  ])('rejects %s', async (_, data) => {
    await assertFails(setDoc(doc(aliceDb(), bedPath), data));
  });

  test('a plant gains one watering per later day', async () => {
    const db = aliceDb();
    await seed(bedPath, watered);
    await assertSucceeds(setDoc(doc(db, bedPath), watered));
    for (const next of [
      {...watered, waterings: 2},
      {...watered, waterings: 2, lastWatered: '2026-01-30'},
      {...watered, waterings: 3, lastWatered: '2026-02-01'},
      {...watered, lastWatered: '2026-02-01'},
      {...watered, waterings: 0, lastWatered: '2026-02-01'},
    ]) {
      await assertFails(setDoc(doc(db, bedPath), next));
    }
    await assertSucceeds(
      setDoc(doc(db, bedPath), {
        ...watered, waterings: 2, lastWatered: '2026-02-01',
      }),
    );
  });

  test('a planted bed takes no other plant', async () => {
    const db = aliceDb();
    await seed(bedPath, watered);
    await assertFails(setDoc(doc(db, bedPath), seedling));
    await assertFails(
      setDoc(doc(db, bedPath), {kind: 'lavender', waterings: 0}),
    );
  });

  test('rejects an id that is not a grid position', async () => {
    for (const id of ['flood', '1_10', '1_3x']) {
      await assertFails(
        setDoc(doc(aliceDb(), `users/${ALICE}/gardenBeds/${id}`), seedling),
      );
    }
  });

  test('an unverified password account cannot plant', async () => {
    await assertFails(setDoc(doc(alicePasswordDb(false), bedPath), seedling));
    await assertSucceeds(setDoc(doc(alicePasswordDb(true), bedPath), seedling));
  });

  test('another user cannot read, plant or dig up', async () => {
    await seed(bedPath, seedling);
    await assertFails(getDoc(doc(bobDb(), bedPath)));
    await assertFails(getDoc(doc(anonDb(), bedPath)));
    await assertFails(setDoc(doc(bobDb(), bedPath), seedling));
    await assertFails(deleteDoc(doc(bobDb(), bedPath)));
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
