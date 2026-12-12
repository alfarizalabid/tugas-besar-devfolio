const express = require('express');
const pool = require('../db');
const auth = require('../middleware/auth');
const { computeAchievements } = require('../utils/achievements');

const router = express.Router();
router.use(auth); // hanya pemilik; dihitung dari SEMUA log miliknya (privat dan publik)

// GET /api/stats
router.get('/', async (req, res) => {
  try {
    const [[sum]] = await pool.query(
      `SELECT COUNT(*) AS total_logs, COALESCE(SUM(duration_minutes), 0) AS total_minutes
         FROM logs WHERE user_id = ?`,
      [req.user.id]
    );
    const [dateRows] = await pool.query(
      'SELECT DISTINCT log_date FROM logs WHERE user_id = ?',
      [req.user.id]
    );
    res.json(
      computeAchievements({
        dates: dateRows.map((r) => r.log_date),
        total_logs: Number(sum.total_logs),
        total_minutes: Number(sum.total_minutes),
      })
    );
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

module.exports = router;