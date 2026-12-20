// One-time migration for existing Kalenderya accounts.
// Run from a trusted admin machine after configuring Firebase Admin
// Application Default Credentials for the target Firebase project:
//   node scripts/migrate_user_roles.js
// Back up Firestore first. Admin SDK credentials bypass Firestore rules.

const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

initializeApp({ credential: applicationDefault() });

async function migrate() {
  const auth = getAuth();
  const db = getFirestore();
  let pageToken;
  let migrated = 0;

  do {
    const page = await auth.listUsers(1000, pageToken);
    for (const account of page.users) {
      const stores = await db
        .collection('stores')
        .where('ownerId', '==', account.uid)
        .get();
      const userRef = db.collection('users').doc(account.uid);
      const existing = await userRef.get();
      const ownedStores = stores.docs;
      const store =
        ownedStores.find((item) => item.id === existing.get('storeId')) ||
        ownedStores.find(
          (item) => (item.get('name') || '').toLowerCase() === 'kitz',
        ) ||
        ownedStores[0];

      await userRef.set(
        {
          name:
            existing.get('name') ||
            account.displayName ||
            account.email?.split('@')[0] ||
            'User',
          phone: existing.get('phone') || account.phoneNumber || '',
          email: existing.get('email') || account.email || '',
          role: store ? 'seller' : 'customer',
          storeId: store ? store.id : null,
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      if (store) {
        console.log(`Set seller role for owner of store "${store.get('name')}".`);
      }
      migrated += 1;
    }
    pageToken = page.pageToken;
  } while (pageToken);

  console.log(`Migrated role profiles for ${migrated} Auth accounts.`);
}

migrate().catch((error) => {
  console.error('Role migration failed:', error);
  process.exitCode = 1;
});
