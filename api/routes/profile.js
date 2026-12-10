const express = require('express');
const pool = require('../db');
const auth = require('../middleware/auth');

const router = express.Router();
router.use(auth); // semua rute di file ini wajib login

const MAX_BIO = 280;
const MAX_URL = 255;

const isGithubHost = (h) => h === 'github.com' || h === 'www.github.com';
const isLinkedinHost = (h) => h === 'linkedin.com' || h.endsWith('.linkedin.com');

// Merapikan alamat profil. Hanya domain resmi yang diterima, dan hasilnya selalu berawalan https://.
// Mengembalikan { value } (null jika kosong) atau { error }.
function normalizeProfileUrl(raw, label, isAllowedHost) {
  if (raw === undefined || raw === null) return { value: null };
  let text = String(raw).trim();
  if (text === '') return { value: null };
  if (!/^https?:\/\//i.test(text)) text = 'https://' + text;

  let url;
  try {
    url = new URL(text);
  } catch (err) {
    return { error: `Alamat ${label} tidak valid` };
  }

  const host = url.hostname.toLowerCase();
  if (!isAllowedHost(host)) return { error: `Alamat ${label} harus memakai domain resmi ${label}` };

  const path = url.pathname.replace(/\/+$/, '');
  if (!path) return { error: `Sertakan nama profil pada alamat ${label}` };

  const value = `https://${host}${path}`; // parameter query dan fragmen dibuang
  if (value.length > MAX_URL) return { error: `Alamat ${label} terlalu panjang` };
  return { value };
}

function formatProfile(row) {
  return {
    display_name: row.display_name,
    public_identifier: row.public_identifier,
    bio: row.bio || null,
    github_url: row.github_url || null,
    linkedin_url: row.linkedin_url || null,
    open_to_internship: !!row.open_to_internship,
  };
}

// GET /api/profile : profil milik sendiri
router.get('/', async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT display_name, public_identifier, bio, github_url, linkedin_url, open_to_internship
         FROM users WHERE id = ?`,
      [req.user.id]
    );
    if (rows.length === 0) return res.status(404).json({ message: 'Pengguna tidak ditemukan' });
    res.json(formatProfile(rows[0]));
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

// PUT /api/profile : simpan profil (semua field dikirim ulang; yang dikosongkan akan dihapus)
router.put('/', async (req, res) => {
  const b = req.body || {};

  let bio = null;
  if (b.bio !== undefined && b.bio !== null) {
    if (typeof b.bio !== 'string') return res.status(400).json({ message: 'Bio harus berupa teks' });
    bio = b.bio.trim();
    if (bio.length > MAX_BIO) return res.status(400).json({ message: `Bio maksimal ${MAX_BIO} karakter` });
    if (bio === '') bio = null;
  }

  const github = normalizeProfileUrl(b.github_url, 'GitHub', isGithubHost);
  if (github.error) return res.status(400).json({ message: github.error });

  const linkedin = normalizeProfileUrl(b.linkedin_url, 'LinkedIn', isLinkedinHost);
  if (linkedin.error) return res.status(400).json({ message: linkedin.error });

  let openToInternship = false;
  if (b.open_to_internship !== undefined) {
    if (typeof b.open_to_internship !== 'boolean') {
      return res.status(400).json({ message: 'open_to_internship harus true atau false' });
    }
    openToInternship = b.open_to_internship;
  }

  try {
    await pool.query(
      `UPDATE users SET bio = ?, github_url = ?, linkedin_url = ?, open_to_internship = ? WHERE id = ?`,
      [bio, github.value, linkedin.value, openToInternship ? 1 : 0, req.user.id]
    );
    const [rows] = await pool.query(
      `SELECT display_name, public_identifier, bio, github_url, linkedin_url, open_to_internship
         FROM users WHERE id = ?`,
      [req.user.id]
    );
    res.json(formatProfile(rows[0]));
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Terjadi kesalahan pada server' });
  }
});

module.exports = router;