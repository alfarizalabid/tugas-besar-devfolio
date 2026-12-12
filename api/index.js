require('dotenv').config();
const path = require('path');
const express = require('express');
const cors = require('cors');
const rateLimit = require('express-rate-limit');
const pool = require('./db');

const app = express();
app.use(cors());
app.use(express.json());

// Batasi percobaan register/login: maks. 30 permintaan per 15 menit per alamat
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 30,
  message: { message: 'Terlalu banyak percobaan, coba lagi nanti' },
});

app.get('/api/health', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT 1 AS ok');
    res.json({ status: 'ok', database: rows[0].ok === 1 });
  } catch (err) {
    console.error(err);
    res.status(500).json({ status: 'error', message: 'Database tidak terhubung' });
  }
});

app.use('/api/auth', authLimiter, require('./routes/auth'));
app.use('/api/logs', require('./routes/logs'));
app.use('/api/tags', require('./routes/tags'));
app.use('/api/profile', require('./routes/profile'));
app.use('/api/stats', require('./routes/stats'));
app.use('/api/public', require('./routes/public')); // tanpa login

// Menyajikan aplikasi Flutter Web hasil build (folder api/public)
const publicDir = path.join(__dirname, 'public');
app.use(express.static(publicDir));
app.get('/p/:slug', (req, res) => res.sendFile(path.join(publicDir, 'index.html')));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`Server jalan di http://localhost:${PORT}`));