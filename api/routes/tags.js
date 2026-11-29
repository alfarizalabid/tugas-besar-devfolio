const express = require("express");
const pool = require("../db");
const auth = require("../middleware/auth");

const router = express.Router();

// GET /api/tags : semua tag milik pengguna
router.get("/", auth, async (req, res) => {
  try {
    const [rows] = await pool.query(
      "SELECT id, name, display_name FROM tags WHERE user_id = ? ORDER BY display_name",
      [req.user.id],
    );
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: "Terjadi kesalahan pada server" });
  }
});

module.exports = router;
