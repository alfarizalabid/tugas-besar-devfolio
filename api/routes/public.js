const express = require("express");
const pool = require("../db");
const { computeAchievements } = require("../utils/achievements");

const router = express.Router();

const pad = (n) => String(n).padStart(2, "0");
const toDateStr = (d) =>
  `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;

function parseTags(raw) {
  return (raw || "")
    .split(",")
    .map((t) => t.trim().replace(/^#+/, "").toLowerCase())
    .filter(Boolean);
}

// GET /api/public/:identifier/heatmap?weeks=20
// Jumlah menit belajar per hari, HANYA dari log publik. Dipakai untuk heatmap konsistensi.
router.get("/:identifier/heatmap", async (req, res) => {
  const identifier = String(req.params.identifier || "").toLowerCase();
  const weeks = Math.min(Math.max(parseInt(req.query.weeks, 10) || 20, 4), 52);

  try {
    const [users] = await pool.query(
      "SELECT id FROM users WHERE public_identifier = ?",
      [identifier],
    );
    if (users.length === 0)
      return res.status(404).json({ message: "Portofolio tidak ditemukan" });

    // Rentang: dari hari Senin pada minggu ke-(weeks) terakhir sampai hari ini
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const start = new Date(today);
    start.setDate(start.getDate() - (weeks - 1) * 7);
    start.setDate(start.getDate() - ((start.getDay() + 6) % 7)); // mundur ke Senin
    const from = toDateStr(start);
    const to = toDateStr(today);

    const [rows] = await pool.query(
      `SELECT log_date AS date, SUM(duration_minutes) AS minutes, COUNT(*) AS logs
         FROM logs
        WHERE user_id = ? AND is_public = 1 AND log_date BETWEEN ? AND ?
        GROUP BY log_date
        ORDER BY log_date`,
      [users[0].id, from, to],
    );

    res.json({
      from,
      to,
      days: rows.map((r) => ({
        date: r.date,
        minutes: Number(r.minutes),
        logs: Number(r.logs),
      })),
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  }
});

// GET /api/public/:identifier?limit=10&offset=0&tag=flutter
router.get("/:identifier", async (req, res) => {
  const identifier = String(req.params.identifier || "").toLowerCase();
  const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 10, 1), 50);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);
  const tags = parseTags(req.query.tag);

  try {
    const [users] = await pool.query(
      "SELECT id, display_name, public_identifier, bio, github_url, linkedin_url, open_to_internship FROM users WHERE public_identifier = ?",
      [identifier],
    );
    if (users.length === 0)
      return res.status(404).json({ message: "Portofolio tidak ditemukan" });
    const user = users[0];

    // Ringkasan: dihitung HANYA dari log publik
    const [[sum]] = await pool.query(
      `SELECT COUNT(*) AS total_logs,
              COALESCE(SUM(duration_minutes), 0) AS total_minutes,
              COUNT(DISTINCT log_date) AS active_days,
              MIN(log_date) AS first_date,
              MAX(log_date) AS last_date
         FROM logs WHERE user_id = ? AND is_public = 1`,
      [user.id],
    );

    // Pencapaian (streak dan lencana): dihitung HANYA dari log publik
    const [dateRows] = await pool.query(
      "SELECT DISTINCT log_date FROM logs WHERE user_id = ? AND is_public = 1",
      [user.id],
    );
    const achievements = computeAchievements({
      dates: dateRows.map((r) => r.log_date),
      total_logs: Number(sum.total_logs),
      total_minutes: Number(sum.total_minutes),
    });

    // Tag yang tersedia untuk filter: hanya tag dari log publik
    const [tagRows] = await pool.query(
      `SELECT DISTINCT t.name, t.display_name
         FROM tags t
         JOIN log_tags lt ON lt.tag_id = t.id
         JOIN logs l ON l.id = lt.log_id
        WHERE l.user_id = ? AND l.is_public = 1
        ORDER BY t.display_name`,
      [user.id],
    );

    let where = "user_id = ? AND is_public = 1";
    const params = [user.id];
    if (tags.length) {
      where += ` AND id IN (
        SELECT lt.log_id FROM log_tags lt JOIN tags t ON t.id = lt.tag_id
         WHERE t.user_id = ? AND t.name IN (?))`;
      params.push(user.id, tags);
    }

    const [[{ total }]] = await pool.query(
      `SELECT COUNT(*) AS total FROM logs WHERE ${where}`,
      params,
    );
    const [rows] = await pool.query(
      `SELECT id, title, reflection, evidence_url, duration_minutes, log_date FROM logs WHERE ${where}
        ORDER BY log_date DESC, created_at DESC, id DESC LIMIT ? OFFSET ?`,
      [...params, limit, offset],
    );

    // Tag tiap log
    const tagMap = {};
    if (rows.length) {
      const [lt] = await pool.query(
        `SELECT lt.log_id, t.display_name FROM log_tags lt JOIN tags t ON t.id = lt.tag_id
          WHERE lt.log_id IN (?) ORDER BY t.display_name`,
        [rows.map((r) => r.id)],
      );
      lt.forEach((r) => (tagMap[r.log_id] ||= []).push(r.display_name));
    }

    res.json({
      user: {
        display_name: user.display_name,
        public_identifier: user.public_identifier,
      },
      profile: {
        bio: user.bio || null,
        github_url: user.github_url || null,
        linkedin_url: user.linkedin_url || null,
        open_to_internship: !!user.open_to_internship,
      },
      summary: {
        total_logs: Number(sum.total_logs),
        total_minutes: Number(sum.total_minutes),
        active_days: Number(sum.active_days),
        first_date: sum.first_date || null, // null jika belum ada log publik
        last_date: sum.last_date || null,
      },
      achievements,
      available_tags: tagRows,
      data: rows.map((r) => ({ ...r, tags: tagMap[r.id] || [] })),
      total,
      limit,
      offset,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  }
});

module.exports = router;
