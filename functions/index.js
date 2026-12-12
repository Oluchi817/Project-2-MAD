const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
admin.initializeApp();

// Trigger 1: Notify trip topic when a new member invite is created
exports.onInviteCreated = onDocumentCreated(
  "trips/{tripId}/invites/{inviteId}",
  async (event) => {
    const invite = event.data?.data();
    const tripId = event.params.tripId;
    if (!invite) return;

    await admin.messaging().send({
      topic: `trip_${tripId}`,
      notification: {
        title: "New Trip Invitation",
        body: `${invite.email} was invited as ${invite.role}.`,
      },
      data: { route: "/trip_hub", tripId },
    });
  }
);

// Trigger 2: Log and broadcast when an itinerary item changes
exports.onItineraryItemChanged = onDocumentUpdated(
  "trips/{tripId}/days/{dayId}/items/{itemId}",
  async (event) => {
    const after = event.data?.after.data();
    const tripId = event.params.tripId;
    if (!after) return;

    await admin.firestore().collection("trips").doc(tripId).set(
      {
        lastActivityTitle: after.title,
        lastUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
  }
);
