const MAX_TAGS = 5;
const MAX_URL = 255;

const pad = (n) => String(n).padStart(2, '0');
const toDateStr = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const todayStr = () => toDateStr(new Date());
const minDateStr = () => {
  const d = new Date();
  d.setDate(d.getDate() - 30);
  return toDateStr(d);
};

function isValidDate(str) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(str)) return false;
  const [y, m, d] = str.split('-').map(Number);
  const dt = new Date(y, m - 1, d);
  return dt.getFullYear() === y && dt.getMonth() === m - 1 && dt.getDate() === d;
}

// Alamat IP privat atau loopback tidak bisa dibuka orang lain
function isPrivateIp(host) {
  const m = host.match(/^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/);
  if (!m) return false;
  const a = Number(m[1]);
  const b = Number(m[2]);
  return (
    a === 0 || a === 10 || a === 127 ||
    (a === 169 && b === 254) ||
    (a === 192 && b === 168) ||
    (a === 172 && b >= 16 && b <= 31)
  );
}

// Tautan bukti: repositori, demo, atau artikel. Hanya http/https ke alamat publik.
// Mengembalikan { value } (null jika kosong) atau { error }.
function normalizeEvidenceUrl(raw) {
  if (raw === undefined || raw === null) return { value: null };
  if (typeof raw !== 'string') return { error: 'Tautan bukti harus berupa teks' };
  let text = raw.trim();
  if (text === '') return { value: null };
  if (!/^https?:\/\//i.test(text)) text = 'https://' + text;

  let url;
  try {
    url = new URL(text);
  } catch (err) {
    return { error: 'Tautan bukti tidak valid' };
  }

  if (url.username || url.password) {
    return { error: 'Tautan bukti tidak boleh memuat nama pengguna atau kata sandi' };
  }
  const host = url.hostname.toLowerCase();
  if (!host.includes('.') || host === 'localhost' || isPrivateIp(host)) {
    return { error: 'Tautan bukti harus berupa alamat publik yang bisa dibuka orang lain' };
  }
  const value = url.href;
  if (value.length > MAX_URL) return { error: `Tautan bukti maksimal ${MAX_URL} karakter` };
  return { value };
}

// Mengembalikan { error } atau { value }
function validateLog(body) {
  const b = body || {};

  // Judul
  const title = typeof b.title === 'string' ? b.title.trim() : '';
  if (!title) return { error: 'Judul wajib diisi' };
  if (title.length > 120) return { error: 'Judul maksimal 120 karakter' };

  // Refleksi (opsional)
  let reflection = null;
  if (b.reflection !== undefined && b.reflection !== null && b.reflection !== '') {
    if (typeof b.reflection !== 'string') return { error: 'Refleksi harus berupa teks' };
    reflection = b.reflection.trim();
    if (reflection.length > 2000) return { error: 'Refleksi maksimal 2.000 karakter' };
    if (reflection === '') reflection = null;
  }

  // Tautan bukti (opsional)
  const evidence = normalizeEvidenceUrl(b.evidence_url);
  if (evidence.error) return { error: evidence.error };

  // Durasi (dalam menit)
  const duration = b.duration_minutes;
  if (!Number.isInteger(duration) || duration < 1 || duration > 1440) {
    return { error: 'Durasi harus bilangan bulat antara 1 dan 1.440 menit' };
  }

  // Tanggal
  const logDate = b.log_date === undefined ? todayStr() : b.log_date;
  if (typeof logDate !== 'string' || !isValidDate(logDate)) {
    return { error: 'Format tanggal harus YYYY-MM-DD' };
  }
  if (logDate > todayStr()) return { error: 'Tanggal tidak boleh di masa depan' };
  if (logDate < minDateStr()) return { error: 'Tanggal maksimal 30 hari ke belakang' };

  // Tag
  const rawTags = b.tags === undefined ? [] : b.tags;
  if (!Array.isArray(rawTags)) return { error: 'Tag harus berupa daftar' };
  const tags = [];
  const seen = new Set();
  for (const raw of rawTags) {
    if (typeof raw !== 'string') return { error: 'Setiap tag harus berupa teks' };
    const display = raw.trim().replace(/^#+/, '').trim();
    if (!display) return { error: 'Tag tidak boleh kosong' };
    if (display.length > 50) return { error: 'Tag maksimal 50 karakter' };
    const name = display.toLowerCase();
    if (!seen.has(name)) {
      seen.add(name);
      tags.push({ name, display });
    }
  }
  if (tags.length > MAX_TAGS) return { error: `Maksimal ${MAX_TAGS} tag per log` };

  return {
    value: {
      title,
      reflection,
      evidence_url: evidence.value,
      duration_minutes: duration,
      log_date: logDate,
      tags,
    },
  };
}

module.exports = { validateLog };