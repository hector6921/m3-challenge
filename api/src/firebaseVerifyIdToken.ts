import admin from 'firebase-admin';

let app: admin.app.App | null = null;
export function initFirebase(projectId: string) {
  if (!app) {
    app = admin.initializeApp({ projectId });
  }
}

export async function verifyIdToken(idToken: string) {
  if (!app) throw new Error('Firebase not initialized');
  return admin.auth().verifyIdToken(idToken);
}
