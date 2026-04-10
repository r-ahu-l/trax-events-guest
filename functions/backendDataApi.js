import { onCall, HttpsError } from "firebase-functions/v2/https";
import { FieldPath, FieldValue, Timestamp } from "firebase-admin/firestore";
import { randomUUID } from "node:crypto";
import { db } from "./admin.js";
import {
  collectGroupItemIds,
  getEventDataByEventId,
  normalizeAllergens,
  normalizeIds,
  sanitizeMenuItemGroups,
} from "./menuSelectionHelpers.js";

function asString(value) {
  return (value ?? "").toString().trim();
}

function asBool(value, fallback = false) {
  if (typeof value === "boolean") return value;
  if (typeof value === "number") return value !== 0;
  const s = asString(value).toLowerCase();
  if (s === "true" || s === "1" || s === "yes") return true;
  if (s === "false" || s === "0" || s === "no") return false;
  return fallback;
}

function asInt(value, fallback = 0) {
  if (typeof value === "number") return Math.trunc(value);
  const n = Number.parseInt(asString(value), 10);
  return Number.isFinite(n) ? n : fallback;
}

function fromMillis(value) {
  if (value == null) return null;
  if (value instanceof Timestamp) return value;
  if (value instanceof Date) return Timestamp.fromDate(value);

  if (typeof value === "number") {
    if (!Number.isFinite(value)) return null;
    return Timestamp.fromMillis(Math.trunc(value));
  }

  if (typeof value === "string") {
    const raw = value.trim();
    if (!raw) return null;
    const asNum = Number(raw);
    if (Number.isFinite(asNum)) return Timestamp.fromMillis(Math.trunc(asNum));
    const d = new Date(raw);
    if (!Number.isNaN(d.getTime())) return Timestamp.fromDate(d);
    return null;
  }

  if (typeof value === "object") {
    const seconds = value.seconds ?? value._seconds;
    const nanos = value.nanoseconds ?? value._nanoseconds ?? 0;
    if (typeof seconds === "number") {
      return new Timestamp(seconds, typeof nanos === "number" ? nanos : 0);
    }
  }

  return null;
}

function toClient(value) {
  if (value == null) return value;

  if (value instanceof Timestamp) {
    return value.toMillis();
  }

  if (value instanceof Date) {
    return value.getTime();
  }

  if (Array.isArray(value)) {
    return value.map((item) => toClient(item));
  }

  if (typeof value === "object") {
    const out = {};
    for (const [k, v] of Object.entries(value)) {
      out[k] = toClient(v);
    }
    return out;
  }

  return value;
}

function chunk(list, size) {
  const out = [];
  for (let i = 0; i < list.length; i += size) {
    out.push(list.slice(i, i + size));
  }
  return out;
}

async function getEventByIdAction(payload) {
  const eventId = asString(payload?.eventId);
  if (!eventId) {
    throw new HttpsError("invalid-argument", "eventId is required");
  }

  let snap = await db.collection("events").doc(eventId).get();
  if (!snap.exists) {
    const q = await db
      .collection("events")
      .where("eventId", "==", eventId)
      .limit(1)
      .get();

    if (!q.empty) {
      snap = q.docs[0];
    }
  }

  if (!snap.exists) {
    throw new HttpsError("not-found", "Event not found");
  }

  return {
    event: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function getInvitationByIdAction(payload) {
  const invitationId = asString(payload?.invitationId);
  if (!invitationId) {
    throw new HttpsError("invalid-argument", "invitationId is required");
  }

  const snap = await db.collection("invitations").doc(invitationId).get();
  if (!snap.exists) return { invitation: null };

  return {
    invitation: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function getVenueByIdAction(payload) {
  const venueId = asString(payload?.venueId);
  if (!venueId) {
    throw new HttpsError("invalid-argument", "venueId is required");
  }

  const venues = db.collection("venues");

  const direct = await venues.doc(venueId).get();
  if (direct.exists) {
    return { venue: toClient({ id: direct.id, ...direct.data() }) };
  }

  const byVenueID = await venues
    .where("venueID", "==", venueId)
    .limit(1)
    .get();
  if (!byVenueID.empty) {
    const doc = byVenueID.docs[0];
    return { venue: toClient({ id: doc.id, ...doc.data() }) };
  }

  const byVenueId = await venues.where("venueId", "==", venueId).limit(1).get();
  if (!byVenueId.empty) {
    const doc = byVenueId.docs[0];
    return { venue: toClient({ id: doc.id, ...doc.data() }) };
  }

  return { venue: null };
}

async function validateGuestLoginAction(payload) {
  const invitationCode = asString(payload?.invitationCode).toUpperCase();
  const batchId = asString(payload?.batchId);

  if (!invitationCode || !batchId) {
    throw new HttpsError("invalid-argument", "invitationCode and batchId are required");
  }

  const invQ = await db
    .collection("invitations")
    .where("invitationCode", "==", invitationCode)
    .where("batchId", "==", batchId)
    .limit(1)
    .get();

  if (invQ.empty) {
    return { ok: false, reason: "invitation_not_found" };
  }

  const invDoc = invQ.docs[0];
  const inv = invDoc.data() || {};

  const token = asString(inv.token);
  const eventId = asString(inv.eventId);
  if (!eventId || !token) {
    return { ok: false, reason: "invalid_invitation_payload" };
  }

  let eventDoc = await db.collection("events").doc(eventId).get();
  if (!eventDoc.exists) {
    const q = await db.collection("events").where("eventId", "==", eventId).limit(1).get();
    if (!q.empty) eventDoc = q.docs[0];
  }

  if (!eventDoc.exists) {
    return { ok: false, reason: "event_not_found" };
  }

  const guestId = asString(inv.guestId);
  let guestData = null;
  if (guestId) {
    const byDoc = await db.collection("guests").doc(guestId).get();
    if (byDoc.exists) {
      guestData = { id: byDoc.id, ...byDoc.data() };
    } else {
      const byField = await db.collection("guests").where("guestId", "==", guestId).limit(1).get();
      if (!byField.empty) {
        const g = byField.docs[0];
        guestData = { id: g.id, ...g.data() };
      }
    }
  }

  if (!guestData) {
    guestData = {
      id: guestId,
      guestId,
      name: inv.guestName ?? "",
      email: inv.guestEmail ?? "",
      eventId,
      isCompanion: false,
      isDisabled: false,
      isInvited: true,
      batchId: inv.batchId ?? null,
      groupId: inv.guestId ?? null,
    };
  }

  return {
    ok: true,
    invitationId: invDoc.id,
    token,
    invitation: toClient({ id: invDoc.id, ...inv }),
    event: toClient({ id: eventDoc.id, ...eventDoc.data() }),
    guest: toClient(guestData),
  };
}

async function getGroupIdForMainGuestAction(payload) {
  const mainGuestId = asString(payload?.mainGuestId);
  if (!mainGuestId) {
    throw new HttpsError("invalid-argument", "mainGuestId is required");
  }

  const byField = await db
    .collection("guests")
    .where("guestId", "==", mainGuestId)
    .limit(1)
    .get();

  if (!byField.empty) {
    const groupId = asString(byField.docs[0].data()?.groupId);
    return { groupId: groupId || null };
  }

  const byDoc = await db.collection("guests").doc(mainGuestId).get();
  if (byDoc.exists) {
    const groupId = asString(byDoc.data()?.groupId);
    return { groupId: groupId || null };
  }

  return { groupId: null };
}

async function getCompanionCountByGroupIdAction(payload) {
  const groupId = asString(payload?.groupId);
  if (!groupId) {
    throw new HttpsError("invalid-argument", "groupId is required");
  }

  const q = await db
    .collection("guests")
    .where("groupId", "==", groupId)
    .where("isCompanion", "==", true)
    .get();

  return { count: q.size };
}

async function getOrgPublicSettingsAction(payload) {
  const orgId = asString(payload?.orgId);
  if (!orgId) {
    throw new HttpsError("invalid-argument", "orgId is required");
  }

  const snap = await db.collection("orgPublicSettings").doc(orgId).get();
  if (!snap.exists) {
    return { settings: { showMenuItemPrices: true } };
  }

  return {
    settings: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function getDemographicQuestionSetAction(payload) {
  const questionSetId = asString(payload?.questionSetId);
  if (!questionSetId) {
    throw new HttpsError("invalid-argument", "questionSetId is required");
  }

  const snap = await db.collection("demographicQuestionSets").doc(questionSetId).get();
  if (!snap.exists) return { questionSet: null };

  return {
    questionSet: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function getDemographicQuestionsAction(payload) {
  const questionSetId = asString(payload?.questionSetId);
  if (!questionSetId) {
    throw new HttpsError("invalid-argument", "questionSetId is required");
  }

  const snap = await db
    .collection("demographicQuestions")
    .where("questionSetId", "==", questionSetId)
    .get();

  const questions = snap.docs
    .map((doc) => ({ id: doc.id, ...doc.data() }))
    .filter((q) => asBool(q.isDisabled, false) !== true)
    .sort((a, b) => {
      const ad = asInt(a.displayOrder, 0);
      const bd = asInt(b.displayOrder, 0);
      if (ad !== bd) return ad - bd;
      return asString(a.questionId || a.id).localeCompare(asString(b.questionId || b.id));
    });

  return {
    questions: toClient(questions),
  };
}

async function getDemographicOptionsAction(payload) {
  const ids = Array.isArray(payload?.questionIds)
    ? payload.questionIds.map((v) => asString(v)).filter((v) => v)
    : [];

  if (!ids.length) return { optionsByQuestionId: {} };

  const out = {};

  for (const batch of chunk(ids, 30)) {
    const snap = await db
      .collection("demographicQuestionOptions")
      .where("questionId", "in", batch)
      .get();

    for (const doc of snap.docs) {
      const data = doc.data() || {};
      if (asBool(data.isDisabled, false)) continue;

      const qid = asString(data.questionId);
      if (!qid) continue;

      const item = { id: doc.id, ...data };
      out[qid] = out[qid] || [];
      out[qid].push(item);
    }
  }

  for (const [qid, list] of Object.entries(out)) {
    list.sort((a, b) => {
      const ad = asInt(a.displayOrder, 0);
      const bd = asInt(b.displayOrder, 0);
      if (ad !== bd) return ad - bd;
      return asString(a.label).toLowerCase().localeCompare(asString(b.label).toLowerCase());
    });
    out[qid] = list;
  }

  return {
    optionsByQuestionId: toClient(out),
  };
}

async function getQuestionSetIdAction(payload) {
  const invitation = payload?.invitation && typeof payload.invitation === "object"
    ? payload.invitation
    : {};

  const allowEventFallback = asBool(payload?.allowEventFallback, false);
  const direct = asString(invitation.demographicQuestionSetId);
  if (direct) return { questionSetId: direct };
  if (!allowEventFallback) return { questionSetId: null };

  const eventId = asString(invitation.eventId);
  if (!eventId) return { questionSetId: null };

  let eventDoc = await db.collection("events").doc(eventId).get();
  if (!eventDoc.exists) {
    const q = await db.collection("events").where("eventId", "==", eventId).limit(1).get();
    if (!q.empty) eventDoc = q.docs[0];
  }

  if (!eventDoc.exists) return { questionSetId: null };

  const questionSetId = asString(eventDoc.data()?.selectedDemographicQuestionSetId);
  return { questionSetId: questionSetId || null };
}

function mapMenuItem(doc) {
  const data = doc.data() || {};
  return {
    id: doc.id,
    name: data.name ?? data.title ?? "Menu item",
    description: asString(data.description),
    price: data.price ?? null,
    category: asString(data.category),
    foodType: data.foodType ?? null,
    allergens: normalizeAllergens(data.allergens),
    imagePath: data.imagePath ?? null,
    imageUrl: data.imageUrl ?? null,
    isDisabled: asBool(data.isDisabled, false),
  };
}

async function getMenuItemsByIdsAction(payload) {
  const itemIds = Array.isArray(payload?.itemIds)
    ? payload.itemIds.map((id) => asString(id)).filter((id) => id)
    : [];

  if (!itemIds.length) return { items: [] };

  const byId = new Map();

  for (const batch of chunk(itemIds, 10)) {
    const snap = await db
      .collection("menu_items")
      .where(FieldPath.documentId(), "in", batch)
      .get();

    for (const doc of snap.docs) {
      const item = mapMenuItem(doc);
      if (item.isDisabled) continue;
      byId.set(item.id, item);
    }
  }

  const ordered = [];
  for (const id of itemIds) {
    if (byId.has(id)) ordered.push(byId.get(id));
  }

  return {
    items: toClient(ordered),
  };
}

async function fetchDemographicResponseAction(payload) {
  const guestId = asString(payload?.guestId);
  const eventId = asString(payload?.eventId);
  if (!guestId || !eventId) {
    throw new HttpsError("invalid-argument", "guestId and eventId are required");
  }

  const q = await db
    .collection("demographicQuestionsResponses")
    .where("guestId", "==", guestId)
    .where("eventId", "==", eventId)
    .limit(1)
    .get();

  if (q.empty) return { response: null };

  const doc = q.docs[0];
  return {
    response: toClient({ responseId: doc.id, ...doc.data() }),
  };
}

async function fetchMenuSelectionResponseAction(payload) {
  const guestId = asString(payload?.guestId);
  const eventId = asString(payload?.eventId);
  if (!guestId || !eventId) {
    throw new HttpsError("invalid-argument", "guestId and eventId are required");
  }

  const q = await db
    .collection("menuSelectedItemsResponses")
    .where("guestId", "==", guestId)
    .where("eventId", "==", eventId)
    .limit(1)
    .get();

  if (q.empty) return { response: null };

  const doc = q.docs[0];
  return {
    response: toClient({ responseId: doc.id, ...doc.data() }),
  };
}

function stripServerFields(payload) {
  const data = { ...(payload || {}) };
  delete data.createdAt;
  delete data.modifiedAt;
  return data;
}

async function upsertDemographicResponseAction(payload) {
  const response = payload?.response && typeof payload.response === "object"
    ? payload.response
    : null;

  if (!response) {
    throw new HttpsError("invalid-argument", "response is required");
  }

  const responseId = asString(response.responseId);
  const data = stripServerFields(response);
  delete data.responseId;

  if (!responseId) {
    const ref = db.collection("demographicQuestionsResponses").doc();
    await ref.set({
      ...data,
      createdAt: FieldValue.serverTimestamp(),
      modifiedAt: FieldValue.serverTimestamp(),
    });

    const snap = await ref.get();
    return {
      response: toClient({ responseId: ref.id, ...snap.data() }),
    };
  }

  const ref = db.collection("demographicQuestionsResponses").doc(responseId);
  await ref.set(
    {
      ...data,
      modifiedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  const snap = await ref.get();
  return {
    response: toClient({ responseId: ref.id, ...snap.data() }),
  };
}

async function updateMenuSelectionResponseAction(payload) {
  const response = payload?.response && typeof payload.response === "object"
    ? payload.response
    : null;

  if (!response) {
    throw new HttpsError("invalid-argument", "response is required");
  }

  const responseId = asString(response.responseId);
  if (!responseId) {
    throw new HttpsError("invalid-argument", "response.responseId is required");
  }

  const data = stripServerFields(response);
  delete data.responseId;

  const normalizedPref = asString(data.dietPreference) || "all";
  const normalizedAllergenValues = normalizeAllergens(data.allergens);
  let selectedMenuItemIds = normalizeIds(data.selectedMenuItemIds);

  data.dietPreference = normalizedPref;
  data.allergens = normalizedAllergenValues;

  const eventId = asString(data.eventId);
  let groupSelections = {};

  if (eventId) {
    const eventObj = await getEventDataByEventId(eventId);
    if (eventObj) {
      const eventData = eventObj.data || {};
      const rawGroups = Array.isArray(eventData.menuItemGroups)
        ? eventData.menuItemGroups
        : [];
      const allowedIds = new Set(normalizeIds([
        ...normalizeIds(eventData.selectedMenuItemIds),
        ...collectGroupItemIds(rawGroups),
      ]));

      selectedMenuItemIds = selectedMenuItemIds.filter((id) => allowedIds.has(id));

      const selectedSet = new Set(selectedMenuItemIds);
      const { groups: safeGroups } = sanitizeMenuItemGroups(rawGroups, allowedIds, null);

      for (const group of safeGroups) {
        const picked = group.itemIds.filter((id) => selectedSet.has(id));
        if (picked.length > group.maxPick) {
          throw new HttpsError(
            "invalid-argument",
            `You can select only ${group.maxPick} item(s) from "${group.name}".`,
          );
        }
        groupSelections[group.groupId] = picked;
      }
    }
  }

  data.selectedMenuItemIds = selectedMenuItemIds;
  data.groupSelections = groupSelections;

  const ref = db.collection("menuSelectedItemsResponses").doc(responseId);
  await ref.set(
    {
      ...data,
      modifiedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  const invitationId = asString(data.invitationId);
  if (invitationId) {
    const invitationRef = db.collection("invitations").doc(invitationId);
    const invitationSnap = await invitationRef.get();

    if (invitationSnap.exists) {
      const invitation = invitationSnap.data() || {};
      const companionIndex = data.companionIndex == null
        ? null
        : asInt(data.companionIndex, -1);
      const isCompanion =
        asBool(data.isCompanion, false) ||
        (companionIndex != null && companionIndex >= 0);
      const personKey = isCompanion ? `c${companionIndex}` : "main";

      const invitationUpdate = {
        [`dietPreferenceByPerson.${personKey}`]: normalizedPref,
        [`allergensByPerson.${personKey}`]: normalizedAllergenValues,
        [`menuSelectionByPerson.${personKey}`]: {
          dietPreference: normalizedPref,
          allergens: normalizedAllergenValues,
          selectedMenuItemIds,
          groupSelections,
          updatedAt: FieldValue.serverTimestamp(),
        },
        modifiedAt: FieldValue.serverTimestamp(),
      };

      if (isCompanion && companionIndex != null && companionIndex >= 0) {
        const companions = Array.isArray(invitation.companions)
          ? [...invitation.companions]
          : [];

        if (companionIndex < companions.length) {
          companions[companionIndex] = {
            ...companions[companionIndex],
            dietPreference: normalizedPref,
            allergens: normalizedAllergenValues,
            selectedMenuItemIds,
            groupSelections,
          };
          invitationUpdate.companions = companions;
        }
      }

      await invitationRef.update(invitationUpdate);
    }
  }

  const snap = await ref.get();
  return {
    response: toClient({ responseId: ref.id, ...snap.data() }),
  };
}

async function hasResponseAction(payload, collectionName) {
  const guestId = asString(payload?.guestId);
  const eventId = asString(payload?.eventId);
  if (!guestId || !eventId) {
    throw new HttpsError("invalid-argument", "guestId and eventId are required");
  }

  const q = await db
    .collection(collectionName)
    .where("guestId", "==", guestId)
    .where("eventId", "==", eventId)
    .limit(1)
    .get();

  return { exists: !q.empty };
}

async function fetchGroupGuestsAction(payload) {
  const groupId = asString(payload?.groupId);
  const eventId = asString(payload?.eventId);

  if (!groupId || !eventId) {
    throw new HttpsError("invalid-argument", "groupId and eventId are required");
  }

  const q = await db
    .collection("guests")
    .where("groupId", "==", groupId)
    .where("eventId", "==", eventId)
    .get();

  const guests = q.docs
    .map((doc) => ({ id: doc.id, ...doc.data() }))
    .filter((g) => asBool(g.isDisabled, false) !== true)
    .sort((a, b) => {
      if (asBool(a.isCompanion) === asBool(b.isCompanion)) return 0;
      return asBool(a.isCompanion) ? 1 : -1;
    });

  return {
    guests: toClient(guests),
  };
}

async function submitRsvpAction(payload) {
  const invitationId = asString(payload?.invitationId);
  const isAttending = payload?.isAttending;
  const declineReason = asString(payload?.declineReason);

  if (!invitationId || typeof isAttending !== "boolean") {
    throw new HttpsError("invalid-argument", "invitationId and isAttending are required");
  }

  const update = {
    hasResponded: true,
    isAttending,
    rsvpSubmittedAt: FieldValue.serverTimestamp(),
  };

  if (!isAttending && declineReason) {
    update.declineReason = declineReason;
  } else {
    update.declineReason = FieldValue.delete();
  }

  await db.collection("invitations").doc(invitationId).update(update);
  return { ok: true };
}

async function submitCompanionsAction(payload) {
  const invitationId = asString(payload?.invitationId);
  const companionsCount = asInt(payload?.companionsCount, 0);
  const isInvitingCompanionsByEmail = payload?.isInvitingCompanionsByEmail;

  if (!invitationId) {
    throw new HttpsError("invalid-argument", "invitationId is required");
  }

  const update = {
    companionsCount,
    companionsSubmittedAt: FieldValue.serverTimestamp(),
  };

  if (companionsCount > 0) {
    update.isInvitingCompanionsByEmail = asBool(isInvitingCompanionsByEmail, false);
  } else {
    update.isInvitingCompanionsByEmail = FieldValue.delete();
  }

  await db.collection("invitations").doc(invitationId).update(update);
  return { ok: true };
}

async function checkRsvpStatusAction(payload) {
  const invitationId = asString(payload?.invitationId);
  if (!invitationId) {
    throw new HttpsError("invalid-argument", "invitationId is required");
  }

  const doc = await db.collection("invitations").doc(invitationId).get();
  if (!doc.exists) return { invitation: null };

  return {
    invitation: toClient({ id: doc.id, ...doc.data() }),
  };
}

async function getInvitationByEmailAndEventAction(payload) {
  const email = asString(payload?.email).toLowerCase();
  const eventId = asString(payload?.eventId);

  if (!email || !eventId) {
    throw new HttpsError("invalid-argument", "email and eventId are required");
  }

  const q = await db
    .collection("invitations")
    .where("guestEmailLower", "==", email)
    .where("eventId", "==", eventId)
    .limit(1)
    .get();

  if (q.empty) return { invitation: null };
  const doc = q.docs[0];
  return {
    invitation: toClient({ id: doc.id, ...doc.data() }),
  };
}

async function validateInvitationTokenAction(payload) {
  const invitationId = asString(payload?.invitationId);
  const token = asString(payload?.token);

  if (!invitationId || !token) {
    throw new HttpsError("invalid-argument", "invitationId and token are required");
  }

  const doc = await db.collection("invitations").doc(invitationId).get();
  if (!doc.exists) return { isValid: false };
  const data = doc.data() || {};
  return { isValid: asString(data.token) === token };
}

async function submitDemographicResponseAction(payload) {
  const invitationId = asString(payload?.invitationId);
  const eventId = asString(payload?.eventId);
  const answers = Array.isArray(payload?.answers) ? payload.answers : null;

  if (!invitationId || !eventId || !answers) {
    throw new HttpsError("invalid-argument", "invitationId, eventId and answers are required");
  }

  await db.collection("demographicQuestionsResponses").doc(invitationId).set({
    invitationId,
    eventId,
    answers,
    submittedAt: FieldValue.serverTimestamp(),
  }, { merge: true });

  await db.collection("invitations").doc(invitationId).update({
    used: true,
    demographicsSubmittedAt: FieldValue.serverTimestamp(),
  });

  return { ok: true };
}

async function submitMenuResponseAction(payload) {
  const invitationId = asString(payload?.invitationId);
  const eventId = asString(payload?.eventId);
  const selectedMenuItemIds = Array.isArray(payload?.selectedMenuItemIds)
    ? payload.selectedMenuItemIds.map((id) => asString(id)).filter((id) => id)
    : null;

  if (!invitationId || !eventId || !selectedMenuItemIds) {
    throw new HttpsError("invalid-argument", "invitationId, eventId and selectedMenuItemIds are required");
  }

  await db.collection("menuSelectedItemsResponses").doc(invitationId).set({
    invitationId,
    eventId,
    selectedMenuItemIds,
    submittedAt: FieldValue.serverTimestamp(),
  }, { merge: true });

  await db.collection("invitations").doc(invitationId).update({
    menuSelectionSubmitted: true,
    menuSubmittedAt: FieldValue.serverTimestamp(),
  });

  return { ok: true };
}

async function updateInvitationAction(payload) {
  const invitationId = asString(payload?.invitationId);
  const fields = payload?.fields && typeof payload.fields === "object"
    ? payload.fields
    : null;

  if (!invitationId || !fields) {
    throw new HttpsError("invalid-argument", "invitationId and fields are required");
  }

  await db.collection("invitations").doc(invitationId).update({
    ...fields,
    modifiedAt: FieldValue.serverTimestamp(),
  });

  return { ok: true };
}

async function getDemographicResponseByDocIdAction(payload) {
  const responseId = asString(payload?.responseId);
  if (!responseId) {
    throw new HttpsError("invalid-argument", "responseId is required");
  }

  const doc = await db.collection("demographicQuestionsResponses").doc(responseId).get();
  if (!doc.exists) return { response: null };
  return {
    response: toClient({ responseId: doc.id, ...doc.data() }),
  };
}

async function getMenuResponseByDocIdAction(payload) {
  const responseId = asString(payload?.responseId);
  if (!responseId) {
    throw new HttpsError("invalid-argument", "responseId is required");
  }

  const doc = await db.collection("menuSelectedItemsResponses").doc(responseId).get();
  if (!doc.exists) return { response: null };
  return {
    response: toClient({ responseId: doc.id, ...doc.data() }),
  };
}

async function getInvitationsForEventAction(payload) {
  const eventId = asString(payload?.eventId);
  if (!eventId) {
    throw new HttpsError("invalid-argument", "eventId is required");
  }

  const q = await db.collection("invitations").where("eventId", "==", eventId).get();
  const invitations = q.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  return { invitations: toClient(invitations) };
}

async function getDemographicResponsesForEventAction(payload) {
  const eventId = asString(payload?.eventId);
  if (!eventId) {
    throw new HttpsError("invalid-argument", "eventId is required");
  }

  const q = await db
    .collection("demographicQuestionsResponses")
    .where("eventId", "==", eventId)
    .get();

  const responses = q.docs.map((doc) => ({ responseId: doc.id, ...doc.data() }));
  return { responses: toClient(responses) };
}

async function getMenuResponsesForEventAction(payload) {
  const eventId = asString(payload?.eventId);
  if (!eventId) {
    throw new HttpsError("invalid-argument", "eventId is required");
  }

  const q = await db
    .collection("menuSelectedItemsResponses")
    .where("eventId", "==", eventId)
    .get();

  const responses = q.docs.map((doc) => ({ responseId: doc.id, ...doc.data() }));
  return { responses: toClient(responses) };
}

async function createMessageAction(payload) {
  const eventId = asString(payload?.eventId);
  const message = payload?.message && typeof payload.message === "object"
    ? payload.message
    : null;

  if (!eventId || !message) {
    throw new HttpsError("invalid-argument", "eventId and message are required");
  }

  const messageId = asString(message.messageId) || randomUUID();
  const ref = db
    .collection("events")
    .doc(eventId)
    .collection("messages")
    .doc(messageId);

  await ref.set({
    ...message,
    messageId,
    createdAt: FieldValue.serverTimestamp(),
    modifiedAt: FieldValue.serverTimestamp(),
  }, { merge: true });

  const snap = await ref.get();
  return {
    message: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function getMessagesAction(payload) {
  const eventId = asString(payload?.eventId);
  const limit = Math.max(1, Math.min(200, asInt(payload?.limit, 20)));
  const cursorMillis = payload?.cursorMillis;

  if (!eventId) {
    throw new HttpsError("invalid-argument", "eventId is required");
  }

  let q = db
    .collection("events")
    .doc(eventId)
    .collection("messages")
    .where("isDisabled", "==", false)
    .orderBy("createdAt", "desc")
    .limit(limit);

  const cursorTs = fromMillis(cursorMillis);
  if (cursorTs) {
    q = q.startAfter(cursorTs);
  }

  const snap = await q.get();
  const messages = snap.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  return {
    messages: toClient(messages),
  };
}

async function updateMessageAction(payload) {
  const eventId = asString(payload?.eventId);
  const messageId = asString(payload?.messageId);

  if (!eventId || !messageId) {
    throw new HttpsError("invalid-argument", "eventId and messageId are required");
  }

  const update = {
    text: payload?.text ?? "",
    attachments: Array.isArray(payload?.attachments) ? payload.attachments : [],
    modifiedAt: FieldValue.serverTimestamp(),
  };

  await db
    .collection("events")
    .doc(eventId)
    .collection("messages")
    .doc(messageId)
    .update(update);

  const snap = await db
    .collection("events")
    .doc(eventId)
    .collection("messages")
    .doc(messageId)
    .get();

  if (!snap.exists) {
    throw new HttpsError("not-found", "Message not found");
  }

  return {
    message: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function softDeleteMessageAction(payload) {
  const eventId = asString(payload?.eventId);
  const messageId = asString(payload?.messageId);

  if (!eventId || !messageId) {
    throw new HttpsError("invalid-argument", "eventId and messageId are required");
  }

  await db
    .collection("events")
    .doc(eventId)
    .collection("messages")
    .doc(messageId)
    .update({
      isDisabled: true,
      modifiedAt: FieldValue.serverTimestamp(),
    });

  return { ok: true };
}

async function getMessageByIdAction(payload) {
  const eventId = asString(payload?.eventId);
  const messageId = asString(payload?.messageId);

  if (!eventId || !messageId) {
    throw new HttpsError("invalid-argument", "eventId and messageId are required");
  }

  const snap = await db
    .collection("events")
    .doc(eventId)
    .collection("messages")
    .doc(messageId)
    .get();

  if (!snap.exists) {
    throw new HttpsError("not-found", "Message not found");
  }

  return {
    message: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function saveUserAction(payload) {
  const user = payload?.user && typeof payload.user === "object" ? payload.user : null;
  if (!user) throw new HttpsError("invalid-argument", "user is required");

  const userId = asString(user.userId) || randomUUID();
  const ref = db.collection("users").doc();
  await ref.set({
    ...user,
    userId,
    createdAt: FieldValue.serverTimestamp(),
    modifiedAt: FieldValue.serverTimestamp(),
  }, { merge: true });

  const snap = await ref.get();
  return {
    user: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function deleteUserAction(payload) {
  const userId = asString(payload?.userId);
  if (!userId) throw new HttpsError("invalid-argument", "userId is required");

  const q = await db.collection("users").where("userId", "==", userId).limit(1).get();
  if (q.empty) return { ok: true, deleted: false };

  await q.docs[0].ref.delete();
  return { ok: true, deleted: true };
}

async function updateUserAction(payload) {
  const user = payload?.user && typeof payload.user === "object" ? payload.user : null;
  if (!user) throw new HttpsError("invalid-argument", "user is required");

  const userId = asString(user.userId);
  if (!userId) throw new HttpsError("invalid-argument", "user.userId is required");

  const q = await db.collection("users").where("userId", "==", userId).limit(1).get();
  if (q.empty) throw new HttpsError("not-found", "User not found");

  await q.docs[0].ref.set({
    ...user,
    modifiedAt: FieldValue.serverTimestamp(),
  }, { merge: true });

  const snap = await q.docs[0].ref.get();
  return {
    user: toClient({ id: snap.id, ...snap.data() }),
  };
}

async function getUserWithRoleAction(payload) {
  const userId = asString(payload?.userId);
  const organisationId = asString(payload?.organisationId);

  if (!userId || !organisationId) {
    throw new HttpsError("invalid-argument", "userId and organisationId are required");
  }

  const q = await db
    .collection("users")
    .where("userId", "==", userId)
    .where("organisationId", "==", organisationId)
    .where("isDisabled", "==", false)
    .limit(1)
    .get();

  if (q.empty) return { user: null };
  const doc = q.docs[0];
  return {
    user: toClient({ id: doc.id, ...doc.data() }),
  };
}

async function getAllUsersWithRoleAction(payload) {
  const organisationId = asString(payload?.organisationId);
  if (!organisationId) {
    throw new HttpsError("invalid-argument", "organisationId is required");
  }

  const q = await db
    .collection("users")
    .where("organisationId", "==", organisationId)
    .where("isDisabled", "==", false)
    .get();

  const users = q.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  return {
    users: toClient(users),
  };
}

const ACTIONS = {
  getEventById: getEventByIdAction,
  getInvitationById: getInvitationByIdAction,
  getVenueById: getVenueByIdAction,
  validateGuestLogin: validateGuestLoginAction,
  getGroupIdForMainGuest: getGroupIdForMainGuestAction,
  getCompanionCountByGroupId: getCompanionCountByGroupIdAction,
  getOrgPublicSettings: getOrgPublicSettingsAction,

  getDemographicQuestionSet: getDemographicQuestionSetAction,
  getDemographicQuestions: getDemographicQuestionsAction,
  getDemographicOptions: getDemographicOptionsAction,
  getQuestionSetId: getQuestionSetIdAction,
  getMenuItemsByIds: getMenuItemsByIdsAction,

  fetchDemographicResponse: fetchDemographicResponseAction,
  fetchMenuSelectionResponse: fetchMenuSelectionResponseAction,
  upsertDemographicResponse: upsertDemographicResponseAction,
  updateMenuSelectionResponse: updateMenuSelectionResponseAction,
  hasDemographicResponse: (payload) => hasResponseAction(payload, "demographicQuestionsResponses"),
  hasMenuSelectionResponse: (payload) => hasResponseAction(payload, "menuSelectedItemsResponses"),
  fetchGroupGuests: fetchGroupGuestsAction,

  submitRsvp: submitRsvpAction,
  submitCompanions: submitCompanionsAction,
  updateInvitation: updateInvitationAction,
  checkRsvpStatus: checkRsvpStatusAction,
  getInvitationByEmailAndEvent: getInvitationByEmailAndEventAction,
  validateInvitationToken: validateInvitationTokenAction,
  submitDemographicResponse: submitDemographicResponseAction,
  submitMenuResponse: submitMenuResponseAction,
  getDemographicResponseByDocId: getDemographicResponseByDocIdAction,
  getMenuResponseByDocId: getMenuResponseByDocIdAction,
  getInvitationsForEvent: getInvitationsForEventAction,
  getDemographicResponsesForEvent: getDemographicResponsesForEventAction,
  getMenuResponsesForEvent: getMenuResponsesForEventAction,

  createMessage: createMessageAction,
  getMessages: getMessagesAction,
  updateMessage: updateMessageAction,
  softDeleteMessage: softDeleteMessageAction,
  getMessageById: getMessageByIdAction,

  saveUser: saveUserAction,
  deleteUser: deleteUserAction,
  updateUser: updateUserAction,
  getUserWithRole: getUserWithRoleAction,
  getAllUsersWithRole: getAllUsersWithRoleAction,
};

export const backendDataApi = onCall(async (request) => {
  try {
    const action = asString(request?.data?.action);
    const payload = request?.data?.payload ?? {};

    if (!action) {
      throw new HttpsError("invalid-argument", "action is required");
    }

    const handler = ACTIONS[action];
    if (!handler) {
      throw new HttpsError("invalid-argument", `Unsupported action: ${action}`);
    }

    const result = await handler(payload, request);
    return {
      ok: true,
      action,
      result: toClient(result ?? {}),
    };
  } catch (err) {
    console.error("backendDataApi error:", err);
    if (err instanceof HttpsError) throw err;
    throw new HttpsError("internal", err?.message ?? "Unknown backendDataApi error");
  }
});
