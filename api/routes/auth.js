const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const pool = require('../db');
const auth = require('../middleware/auth');
const { uniqueSlug } = require('../utils/slug');

const router = express.Router();
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

// POST /api/auth/register
router.post('/register', async (req, res) => {
  const { display_name, email, password } = req.body || {};
  const name = (display_name || '').trim();
  const mail = (email || '').trim().toLowerCase();

  if (!name || !mail || !password) {
    return res.status(400).json({ message: 'Nama, email, dan password wajib diisi' });
  }
  if (name.length > 100) {
    return res.status(400).json({ message: 'Nama maksimal 100 karakter' });
  }
  if (!EMAIL_RE.test(mail)) {
    return res.status(400).json({ message: 'Format email tidak valid' });
  }
  if (password.length < 8) {
    return res.status(400).json({ message: 'Password minimal 8 karakter' });
  }

  try {
    const hash = await bcrypt.hash(password, 10);
    const slug = await uniqueSlug(name);
    const [result] = await pool.query(
      'INSERT INTO users (email, password_hash, display_name, public_identifier) VALUES (?, ?, ?, ?)',
      [mail, hash, name, slug]
    );
    res.status(201).json({
      id: result.insertId,
      display_name: name,
      email: mail,
      public_identifier: slug,
    });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      const emailDup = (err.sqlMessage || '').includes('email');
      return res.status(409).json({
        message: emailDup ? 'Email sudah terdaftar' : 'Terjadi bentrok data, coba lagi',
      });
    }
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

// POST /api/auth/login
router.post('/login', async (req, res) => {
  const { email, password } = req.body || {};
  if (!email || !password) {
    return res.status(400).json({ message: 'Email dan password wajib diisi' });
  }

  try {
    const [rows] = await pool.query(
      'SELECT id, email, password_hash, display_name, public_identifier FROM users WHERE email = ?',
      [email.trim().toLowerCase()]
    );
    const user = rows[0];
    const cocok = user && (await bcrypt.compare(password, user.password_hash));
    if (!cocok) {
      // pesan sengaja sama, supaya tidak membocorkan email mana yang terdaftar
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const token = jwt.sign({ id: user.id }, process.env.JWT_SECRET, { expiresIn: '7d' });
    res.json({
      token,
      user: {
        id: user.id,
        email: user.email,
        display_name: user.display_name,
        public_identifier: user.public_identifier,
      },
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

// GET /api/auth/me  (butuh token)
router.get('/me', auth, async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, email, display_name, public_identifier FROM users WHERE id = ?',
      [req.user.id]
    );
    if (rows.length === 0) return res.status(404).json({ message: 'Pengguna tidak ditemukan' });
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

module.exports = router;