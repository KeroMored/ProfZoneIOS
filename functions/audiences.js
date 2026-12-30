/**
 * Audiences — قوائم المستلمين المجهّزة مسبقًا.
 *
 * الفكرة: وقت الإرسال مبنقراش لا teacher_student_links ولا users ولا كل
 * fcm_tokens. بنقرا مستند (أو 2-3 لو الجمهور كبير) فيه التوكنز جاهزة.
 *
 * - audiences/teacher_<teacherId>  : توكنز طلاب المدرس النشطين.
 * - audiences/all_users            : كل الأجهزة اللي عليها التطبيق.
 *
 * كل مستند: tokens: string[]، tokenCount، chunkCount، studentCount، updatedAt.
 * لو الجمهور أكبر من 2500 توكن، بيتقسم على teacher_<id>_1، _2 ... وكلهم
 * بيتقروا وقت الإرسال (chunkCount هو اللي بيقول عندنا كام جزء).
 *
 * الصيانة بتحصل وقت التغيير بس، مش وقت الإرسال:
 * - رابط طالب جديد/محذوف → إضافة/شيل توكنه + studentCount.
 * - توكن الجهاز اتغيّر → يتشال القديم ويتضاف الجديد في كل جمهور الطالب فيه.
 * - مفيش أي read-modify-write للمصفوفة: arrayUnion / arrayRemove.
 *
 * المجموعة دي للسيرفر بس (Firestore rules بتمنع أي عميل).
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');

const AUDIENCES = 'audiences';
const CHUNK_SIZE = 2500;
const ALL_USERS_ID = 'all_users';
const MAX_IN_QUERY = 30;

const db = () => admin.firestore();
const now = () => admin.firestore.FieldValue.serverTimestamp();
const increment = (n) => admin.firestore.FieldValue.increment(n);

function teacherAudienceId(teacherId) {
  return `teacher_${teacherId}`;
}

function chunkDocId(baseId, index) {
  return index === 0 ? baseId : `${baseId}_${index}`;
}

function cleanToken(value) {
  return value == null ? '' : String(value).trim();
}

/**
 * بيقرا جمهور كامل: كل الأجزاء + عدد الطلاب.
 * الإرسال بيستخدم الدالة دي بس.
 */
async function readAudience(baseId) {
  const firestore = db();
  const baseRef = firestore.collection(AUDIENCES).doc(baseId);
  const base = await baseRef.get();

  if (!base.exists) {
    return { found: false, tokens: [], studentCount: 0, chunks: [] };
  }

  const chunkCount = Math.max(1, Number(base.get('chunkCount') || 1));
  const chunks = [{ ref: baseRef, tokens: base.get('tokens') || [] }];

  for (let i = 1; i < chunkCount; i++) {
    const ref = firestore.collection(AUDIENCES).doc(chunkDocId(baseId, i));
    const snap = await ref.get();
    if (snap.exists) {
      chunks.push({ ref, tokens: snap.get('tokens') || [] });
    }
  }

  return {
    found: true,
    tokens: chunks.flatMap((chunk) => chunk.tokens),
    studentCount: Number(base.get('studentCount') || 0),
    chunks,
  };
}

/**
 * بيضيف توكن للجمهور من غير ما يعيد كتابة المصفوفة.
 * studentDelta: +1/-1 لعدد الطلاب (بيتطبق على المستند الأساسي).
 */
async function addTokenToAudience(baseId, rawToken, { studentDelta = 0 } = {}) {
  const token = cleanToken(rawToken);
  if (!token) return { added: false };

  const firestore = db();
  const baseRef = firestore.collection(AUDIENCES).doc(baseId);
  const base = await baseRef.get();

  if (!base.exists) {
    await baseRef.set({
      tokens: [token],
      tokenCount: 1,
      chunkCount: 1,
      studentCount: Math.max(0, studentDelta),
      updatedAt: now(),
    });
    return { added: true, created: true };
  }

  const chunkCount = Math.max(1, Number(base.get('chunkCount') || 1));
  let roomRef = null;

  for (let i = 0; i < chunkCount; i++) {
    const ref =
      i === 0
        ? baseRef
        : firestore.collection(AUDIENCES).doc(chunkDocId(baseId, i));
    const snap = i === 0 ? base : await ref.get();
    if (!snap.exists) continue;

    const tokens = snap.get('tokens') || [];
    if (tokens.includes(token)) {
      // موجود بالفعل — مفيش كتابة على المصفوفة، بس studentCount لو مطلوب
      if (studentDelta !== 0) {
        await baseRef.update({ studentCount: increment(studentDelta), updatedAt: now() });
      }
      return { added: false };
    }
    if (
      !roomRef &&
      Number(snap.get('tokenCount') || tokens.length) < CHUNK_SIZE
    ) {
      roomRef = ref;
    }
  }

  const baseUpdate = { updatedAt: now() };
  if (studentDelta !== 0) baseUpdate.studentCount = increment(studentDelta);

  if (roomRef) {
    await roomRef.update({
      tokens: admin.firestore.FieldValue.arrayUnion(token),
      tokenCount: increment(1),
      updatedAt: now(),
    });
  } else {
    const newIndex = chunkCount;
    await firestore
      .collection(AUDIENCES)
      .doc(chunkDocId(baseId, newIndex))
      .set({ tokens: [token], tokenCount: 1, updatedAt: now() });
    baseUpdate.chunkCount = newIndex + 1;
  }

  if (Object.keys(baseUpdate).length > 0) {
    await baseRef.update(baseUpdate);
  }

  return { added: true };
}

/** بيشيل توكن من الجمهور (arrayRemove) وبيعدّل studentCount لو مطلوب. */
async function removeTokenFromAudience(baseId, rawToken, { studentDelta = 0 } = {}) {
  const token = cleanToken(rawToken);
  const firestore = db();
  const baseRef = firestore.collection(AUDIENCES).doc(baseId);

  if (token) {
    const base = await baseRef.get();
    if (base.exists) {
      const chunkCount = Math.max(1, Number(base.get('chunkCount') || 1));
      for (let i = 0; i < chunkCount; i++) {
        const ref =
          i === 0
            ? baseRef
            : firestore.collection(AUDIENCES).doc(chunkDocId(baseId, i));
        const snap = i === 0 ? base : await ref.get();
        if (!snap.exists) continue;

        const tokens = snap.get('tokens') || [];
        if (!tokens.includes(token)) continue;

        await ref.update({
          tokens: admin.firestore.FieldValue.arrayRemove(token),
          tokenCount: increment(-1),
          updatedAt: now(),
        });
        break;
      }
    }
  }

  if (studentDelta !== 0) {
    const base = await baseRef.get();
    if (base.exists) {
      const current = Number(base.get('studentCount') || 0);
      await baseRef.update({
        studentCount: Math.max(0, current + studentDelta),
        updatedAt: now(),
      });
    }
  }
}

/** بيعدّل عدد طلاب المدرس على المستند الأساسي (من غير ما يلمس التوكنز). */
async function bumpStudentCount(baseId, delta) {
  if (!delta) return;
  const firestore = db();
  const baseRef = firestore.collection(AUDIENCES).doc(baseId);
  const base = await baseRef.get();

  if (!base.exists) {
    if (delta > 0) {
      await baseRef.set({
        tokens: [],
        tokenCount: 0,
        chunkCount: 1,
        studentCount: delta,
        updatedAt: now(),
      });
    }
    return;
  }

  const current = Number(base.get('studentCount') || 0);
  await baseRef.update({
    studentCount: Math.max(0, current + delta),
    updatedAt: now(),
  });
}

/**
 * بيجيب توكنز الطالب من كل المفاتيح المحتملة:
 * studentId، studentCode، id مستند users، و currentAuthUid القديم.
 */
async function tokensForStudent({ studentId, studentCode }) {
  const firestore = db();
  const keys = new Set();
  if (studentId) keys.add(studentId);
  if (studentCode) keys.add(studentCode);

  const ids = [...keys].filter(Boolean).slice(0, MAX_IN_QUERY);
  if (ids.length > 0) {
    const usersSnap = await firestore
      .collection('users')
      .where('studentId', 'in', ids)
      .get();
    usersSnap.docs.forEach((doc) => {
      const data = doc.data() || {};
      keys.add(doc.id);
      if (data.currentAuthUid) keys.add(data.currentAuthUid);
      if (data.studentId) keys.add(data.studentId);
      if (data.studentCode) keys.add(data.studentCode);
    });
  }

  const tokens = new Set();
  const refs = [...keys]
    .filter(Boolean)
    .map((id) => firestore.collection('fcm_tokens').doc(id));
  for (let i = 0; i < refs.length; i += 300) {
    const docs = await firestore.getAll(...refs.slice(i, i + 300));
    docs.forEach((doc) => {
      const token = doc.exists ? cleanToken(doc.get('token')) : '';
      if (token) tokens.add(token);
    });
  }
  return [...tokens];
}

/** كل المدرسين اللي الطالب ده مربوط بيهم بروابط نشطة. */
async function teachersForUser(userId) {
  const firestore = db();
  const userSnap = await firestore.collection('users').doc(userId).get();
  if (!userSnap.exists) return [];

  const data = userSnap.data() || {};
  const studentIds = [data.studentId, data.studentCode, userId].filter(Boolean);
  const teacherIds = new Set();

  for (const studentId of new Set(studentIds)) {
    const links = await firestore
      .collection('teacher_student_links')
      .where('studentId', '==', studentId)
      .where('isActive', '==', true)
      .get();
    links.docs.forEach((doc) => {
      const link = doc.data() || {};
      if (link.teacherId) teacherIds.add(link.teacherId);
    });
  }

  return [...teacherIds];
}

// ============================================
// الصيانة — بتشتغل وقت التغيير بس
// ============================================

/** رابط طالب اتضاف أو اتشال أو اتنشّط/اتوقف. */
exports.onLinkWrite = functions.firestore
  .document('teacher_student_links/{linkId}')
  .onWrite(async (change) => {
    const before = change.before.exists ? change.before.data() : null;
    const after = change.after.exists ? change.after.data() : null;

    const teacherId = (after && after.teacherId) || (before && before.teacherId);
    const studentId = (after && after.studentId) || (before && before.studentId);
    const studentCode =
      (after && after.studentCode) || (before && before.studentCode);

    if (!teacherId || (!studentId && !studentCode)) return null;

    const wasActive = !!(before && before.isActive);
    const isActive = !!(after && after.isActive);
    if (wasActive === isActive) return null;

    const baseId = teacherAudienceId(teacherId);
    const tokens = await tokensForStudent({ studentId, studentCode });

    if (isActive) {
      await bumpStudentCount(baseId, 1);
      for (const token of tokens) {
        await addTokenToAudience(baseId, token);
      }
    } else {
      for (const token of tokens) {
        await removeTokenFromAudience(baseId, token);
      }
      await bumpStudentCount(baseId, -1);
    }

    console.log(
      `👥 [AUDIENCE] link ${change.after.id || change.before.id} teacher=${teacherId} ` +
        `active=${isActive} tokens=${tokens.length}`
    );
    return null;
  });

/** توكن جهاز اتكتب/اتغيّر/اتحذف. */
exports.onTokenWrite = functions.firestore
  .document('fcm_tokens/{userId}')
  .onWrite(async (change, context) => {
    const userId = context.params.userId;
    const before = change.before.exists ? change.before.data() : null;
    const after = change.after.exists ? change.after.data() : null;

    const beforeToken = before ? cleanToken(before.token) : '';
    const afterToken = after ? cleanToken(after.token) : '';

    // نفس التوكن = مجرد فتح للتطبيق، مفيش أي شغل ولا قراءات
    if (beforeToken === afterToken) return null;

    // 1) كل الأجهزة
    if (beforeToken) await removeTokenFromAudience(ALL_USERS_ID, beforeToken);
    if (afterToken) await addTokenToAudience(ALL_USERS_ID, afterToken);

    // 2) جماهير المدرسين اللي الطالب مربوط بيهم
    const teacherIds = await teachersForUser(userId);
    for (const teacherId of teacherIds) {
      const baseId = teacherAudienceId(teacherId);
      if (beforeToken) await removeTokenFromAudience(baseId, beforeToken);
      if (afterToken) await addTokenToAudience(baseId, afterToken);
    }

    console.log(
      `🔑 [AUDIENCE] token write user=${userId} teachers=${teacherIds.length} ` +
        `changed=${beforeToken !== afterToken}`
    );
    return null;
  });

// ============================================
// البناء الأول (مرة واحدة) — من الكونسول
// ============================================

async function deleteAllAudiences() {
  const firestore = db();
  let deleted = 0;
  for (;;) {
    const snap = await firestore.collection(AUDIENCES).limit(400).get();
    if (snap.empty) break;
    const batch = firestore.batch();
    snap.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    deleted += snap.size;
    if (snap.size < 400) break;
  }
  return deleted;
}

async function writeAudience(baseId, tokens, studentCount) {
  const firestore = db();
  const unique = [...new Set(tokens.filter(Boolean))];
  const parts = [];
  for (let i = 0; i < unique.length; i += CHUNK_SIZE) {
    parts.push(unique.slice(i, i + CHUNK_SIZE));
  }
  if (parts.length === 0) parts.push([]);

  for (let index = 0; index < parts.length; index++) {
    const ref = firestore
      .collection(AUDIENCES)
      .doc(chunkDocId(baseId, index));
    const payload = {
      tokens: parts[index],
      tokenCount: parts[index].length,
      updatedAt: now(),
    };
    if (index === 0) {
      payload.chunkCount = parts.length;
      payload.studentCount = studentCount;
    }
    await ref.set(payload);
  }

  return unique.length;
}

async function rebuildAudiences() {
  const firestore = db();

  const deleted = await deleteAllAudiences();

  // 1) كل الأجهزة
  const tokensSnap = await firestore.collection('fcm_tokens').get();
  const allTokens = [];
  tokensSnap.docs.forEach((doc) => {
    const token = cleanToken(doc.get('token'));
    if (token) allTokens.push(token);
  });
  const allUsersCount = await writeAudience(ALL_USERS_ID, allTokens, 0);

  // 2) جمهور كل مدرس
  const linksSnap = await firestore
    .collection('teacher_student_links')
    .where('isActive', '==', true)
    .get();

  const byTeacher = new Map();
  linksSnap.docs.forEach((doc) => {
    const link = doc.data() || {};
    if (!link.teacherId) return;
    const list = byTeacher.get(link.teacherId) || [];
    list.push({ studentId: link.studentId, studentCode: link.studentCode });
    byTeacher.set(link.teacherId, list);
  });

  let teacherCount = 0;
  let teacherTokenTotal = 0;

  for (const [teacherId, students] of byTeacher.entries()) {
    const tokens = new Set();
    for (const student of students) {
      const studentTokens = await tokensForStudent(student);
      studentTokens.forEach((token) => tokens.add(token));
    }
    teacherTokenTotal += await writeAudience(
      teacherAudienceId(teacherId),
      [...tokens],
      students.length
    );
    teacherCount += 1;
  }

  return {
    deletedAudienceDocs: deleted,
    allUsersTokens: allUsersCount,
    teachers: teacherCount,
    teacherTokens: teacherTokenTotal,
  };
}

/**
 * تشغيل البناء الأول من الكونسول:
 * Firestore → اعمل مستند جديد في admin_jobs → الحقل type = rebuild_audiences
 */
exports.rebuildJob = functions
  .runWith({ timeoutSeconds: 540, memory: '512MB' })
  .firestore.document('admin_jobs/{jobId}')
  .onCreate(async (snap, context) => {
    const job = snap.data() || {};
    if (job.type !== 'rebuild_audiences') return null;

    const jobRef = snap.ref;
    await jobRef.update({
      status: 'running',
      startedAt: now(),
    });

    try {
      const result = await rebuildAudiences();
      await jobRef.update({
        status: 'done',
        finishedAt: now(),
        result,
      });
      console.log('✅ [AUDIENCE] rebuild done', result);
      return result;
    } catch (error) {
      console.error('❌ [AUDIENCE] rebuild failed', error);
      await jobRef.update({
        status: 'failed',
        finishedAt: now(),
        error: (error && error.message) || 'unknown error',
      });
      return null;
    }
  });

module.exports = {
  AUDIENCES,
  CHUNK_SIZE,
  ALL_USERS_ID,
  teacherAudienceId,
  chunkDocId,
  readAudience,
  addTokenToAudience,
  removeTokenFromAudience,
  tokensForStudent,
  bumpStudentCount,
  teachersForUser,
  rebuildAudiences,
  onLinkWrite: exports.onLinkWrite,
  onTokenWrite: exports.onTokenWrite,
  rebuildJob: exports.rebuildJob,
};
