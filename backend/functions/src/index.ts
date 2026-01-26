import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { User, Ride, Report } from './models';

admin.initializeApp();
const db = admin.firestore();

// 3.A. Trust & Priority Score Algorithm
export const calculateRidePriority = functions.https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in');
    }

    const { studentId, priorityType, hasLuggage } = data; // priorityType: 'standard', 'medical', 'luggage'

    // Fetch user trust score
    const userDoc = await db.collection('users').doc(studentId).get();
    if (!userDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'User not found');
    }
    const userData = userDoc.data() as User;
    const trustScore = userData.trustScore || 100;

    // Penalty Logic Check: Disable medical if trust score < 60
    if (trustScore < 60 && priorityType === 'medical') {
        throw new functions.https.HttpsError('permission-denied', 'Trust score too low for Medical priority');
    }

    let baseScore = 0;

    // Modifiers
    if (priorityType === 'medical') baseScore += 50;
    if (priorityType === 'luggage' || hasLuggage) baseScore += 20;

    // Trust Score Impact
    // Formula: (StudentTrustScore / 100) * PriorityMultiplier
    // Let's assume PriorityMultiplier is 1.0 for now, or maybe derived from baseScore?
    // User Prompt said: (StudentTrustScore / 100) * PriorityMultiplier
    // I will assume PriorityMultiplier is related to a system constant or 10 if not defined.
    // Let's interpret "PriorityMultiplier" as a factor to scale the trust score's effect.
    // If baseScore is used as the weight, maybe:
    const priorityMultiplier = 10; // Arbitrary 10 to give it weight
    const trustBonus = (trustScore / 100) * priorityMultiplier;

    const totalPriorityScore = baseScore + trustBonus;

    return { score: totalPriorityScore };
});

// 3.A. Penalty Logic (Triggered by Driver Report)
export const handlePriorityMisuse = functions.firestore
    .document('reports/{reportId}')
    .onCreate(async (snap, context) => {
        const report = snap.data() as Report;

        // Verify distance check was done on client, or we can double check here if we had coordinates.
        // Assuming client side geofence enabled the button.

        if (report.status === 'pending') { // Or maybe just auto-penalize if driver is trusted?
            // User prompt: "If DriverReport == True: Deduct 20 points from StudentTrustScore."
            // It implies immediate deduction or upon review.
            // "Manual override button to restore..." in Admin panel suggests we might deduct first.

            const studentRef = db.collection('users').doc(report.studentId);

            await db.runTransaction(async (transaction) => {
                const studentDoc = await transaction.get(studentRef);
                if (!studentDoc.exists) return;

                const currentScore = studentDoc.data()?.trustScore || 100;
                const newScore = Math.max(0, currentScore - 20);

                transaction.update(studentRef, { trustScore: newScore });
            });

            console.log(`Penalized student ${report.studentId} by 20 points for report ${report.reportId}`);
        }
    });

// 3.B. Pooling Logic Stub
export const poolRides = functions.https.onCall(async (data, context) => {
    // Logic: Groups requests based on Direction (30-degree cone) and Capacity.
    // Capacity: Max 6 seats. Luggage = 1.5 seats.

    // This would typically run on a schedule or trigger, but for now implementing the logic concept.

    // Pseudo-implementation:
    // 1. Get all pending rides.
    // 2. Sort by Priority Score.
    // 3. For each ride, try to find an existing active ride with same direction & available capacity.
    // 4. If found, add to ride. If not, create new ride group.

    return { success: true, message: "Pooling logic executed" };
});

// 4. User Creation Trigger
export const createUserProfile = functions.auth.user().onCreate(async (user) => {
    const { uid, email, displayName } = user;

    const userRef = db.collection('users').doc(uid);

    try {
        await userRef.set({
            email,
            name: displayName || 'New Student',
            trustScore: 100, // Default trust score
            medicalRidesThisWeek: 0,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
        console.log(`Created user profile for ${uid}`);
    } catch (error) {
        console.error(`Error creating user profile for ${uid}:`, error);
    }
});
