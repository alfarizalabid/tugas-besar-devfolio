const express = require("express");
const pool = require("../db");
const auth = require("../middleware/auth");
const { validateLog } = require("../utils/validate");

const router = express.Router();
router.use(auth); // semua rute di file ini wajib login

function formatLog(row, tags) {
  return {
    id: row.id,
    title: row.title,
    reflection: row.reflection,
    duration_minutes: row.duration_minutes,
    log_date: row.log_date,
    is_public: !!row.is_public,
    tags,
    created_at: row.created_at,
    updated_at: row.updated_at,
  };
}

// Menempelkan daftar tag ke setiap log
async function attachTags(rows) {
  if (rows.length === 0) return [];
  const ids = rows.map((r) => r.id);
  const [tagRows] = await pool.query(
    `SELECT lt.log_id, t.display_name
       FROM log_tags lt JOIN tags t ON t.id = lt.tag_id
      WHERE lt.log_id IN (?) ORDER BY t.display_name`,
    [ids],
  );
  const map = {};
  tagRows.forEach((r) => {
    (map[r.log_id] ||= []).push(r.display_name);
  });
  return rows.map((r) => formatLog(r, map[r.id] || []));
}

// Mengambil satu log milik pengguna (null jika bukan miliknya / tidak ada)
async function getLog(id, userId) {
  const [rows] = await pool.query(
    "SELECT * FROM logs WHERE id = ? AND user_id = ?",
    [id, userId],
  );
  if (rows.length === 0) return null;
  return (await attachTags(rows))[0];
}

// Menyimpan tag: buat tag baru jika belum ada, lalu hubungkan ke log
async function saveTags(conn, userId, logId, tags) {
  for (const t of tags) {
    const [r] = await conn.query(
      `INSERT INTO tags (user_id, name, display_name) VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE id = LAST_INSERT_ID(id)`,
      [userId, t.name, t.display],
    );
    await conn.query("INSERT INTO log_tags (log_id, tag_id) VALUES (?, ?)", [
      logId,
      r.insertId,
    ]);
  }
}

const parseId = (v) => (/^\d+$/.test(v) ? parseInt(v, 10) : null);

// POST /api/logs : buat log baru (selalu privat)
router.post("/", async (req, res) => {
  const { error, value } = validateLog(req.body);
  if (error) return res.status(400).json({ message: error });

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [r] = await conn.query(
      "INSERT INTO logs (user_id, title, reflection, duration_minutes, log_date) VALUES (?, ?, ?, ?, ?)",
      [
        req.user.id,
        value.title,
        value.reflection,
        value.duration_minutes,
        value.log_date,
      ],
    );
    await saveTags(conn, req.user.id, r.insertId, value.tags);
    await conn.commit();
    res.status(201).json(await getLog(r.insertId, req.user.id));
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  } finally {
    conn.release();
  }
});

// GET /api/logs?limit=10&offset=0&tag=flutter,nodejs  (filter tag memakai logika OR)
router.get('/', async (req, res) => {
  const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 10, 1), 50);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);
  const tags = (req.query.tag || '')
    .split(',')
    .map((t) => t.trim().replace(/^#+/, '').toLowerCase())
    .filter(Boolean);

  let where = 'user_id = ?';
  const params = [req.user.id];
  if (tags.length) {
    where += ` AND id IN (
      SELECT lt.log_id FROM log_tags lt JOIN tags t ON t.id = lt.tag_id
       WHERE t.user_id = ? AND t.name IN (?))`;
    params.push(req.user.id, tags);
  }

  try {
    const [[{ total }]] = await pool.query(`SELECT COUNT(*) AS total FROM logs WHERE ${where}`, params);
    const [rows] = await pool.query(
      `SELECT * FROM logs WHERE ${where}
        ORDER BY log_date DESC, created_at DESC, id DESC LIMIT ? OFFSET ?`,
      [...params, limit, offset]
    );
    res.json({ data: await attachTags(rows), total, limit, offset });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

// GET /api/logs/:id
router.get("/:id", async (req, res) => {
  const id = parseId(req.params.id);
  if (!id) return res.status(404).json({ message: "Log tidak ditemukan" });
  try {
    const log = await getLog(id, req.user.id);
    if (!log) return res.status(404).json({ message: "Log tidak ditemukan" });
    res.json(log);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  }
});

// PUT /api/logs/:id : ubah log (semua field dikirim ulang)
router.put("/:id", async (req, res) => {
  const id = parseId(req.params.id);
  if (!id) return res.status(404).json({ message: "Log tidak ditemukan" });
  const { error, value } = validateLog(req.body);
  if (error) return res.status(400).json({ message: error });

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [r] = await conn.query(
      `UPDATE logs SET title = ?, reflection = ?, duration_minutes = ?, log_date = ?
        WHERE id = ? AND user_id = ?`,
      [
        value.title,
        value.reflection,
        value.duration_minutes,
        value.log_date,
        id,
        req.user.id,
      ],
    );
    if (r.affectedRows === 0) {
      await conn.rollback();
      return res.status(404).json({ message: "Log tidak ditemukan" });
    }
    await conn.query("DELETE FROM log_tags WHERE log_id = ?", [id]);
    await saveTags(conn, req.user.id, id, value.tags);
    await conn.commit();
    res.json(await getLog(id, req.user.id));
  } catch (err) {
    await conn.rollback();
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  } finally {
    conn.release();
  }
});

// DELETE /api/logs/:id : hapus permanen
router.delete("/:id", async (req, res) => {
  const id = parseId(req.params.id);
  if (!id) return res.status(404).json({ message: "Log tidak ditemukan" });
  try {
    const [r] = await pool.query(
      "DELETE FROM logs WHERE id = ? AND user_id = ?",
      [id, req.user.id],
    );
    if (r.affectedRows === 0)
      return res.status(404).json({ message: "Log tidak ditemukan" });
    res.json({ message: "Log dihapus" });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  }
});

// PATCH /api/logs/:id/visibility  body: { "is_public": true }
router.patch('/:id/visibility', async (req, res) => {
  const id = parseId(req.params.id);
  if (!id) return res.status(404).json({ message: 'Log tidak ditemukan' });
  if (typeof (req.body || {}).is_public !== 'boolean') {
    return res.status(400).json({ message: 'is_public harus true atau false' });
  }
  try {
    const [r] = await pool.query(
      'UPDATE logs SET is_public = ? WHERE id = ? AND user_id = ?',
      [req.body.is_public ? 1 : 0, id, req.user.id]
    );
    if (r.affectedRows === 0) return res.status(404).json({ message: 'Log tidak ditemukan' });
    res.json(await getLog(id, req.user.id));
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

module.exports = router;
