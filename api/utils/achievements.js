// Menghitung streak dan lencana dari data log. Tidak memerlukan tabel baru.

const DAY_MS = 86400000;

const pad = (n) => String(n).padStart(2, '0');
const todayStr = () => {
  const d = new Date();
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
};

// "2026-11-29" -> nomor hari (bilangan bulat), supaya selisih hari mudah dihitung
const toDayNumber = (str) => {
  const [y, m, d] = str.split('-').map(Number);
  return Math.round(Date.UTC(y, m - 1, d) / DAY_MS);
};

// Daftar lencana. Tambah atau ubah ambang di sini; tidak perlu mengubah bagian lain.
const BADGES = [
  {
    id: 'streak_7',
    title: '7 Hari Beruntun',
    description: 'Mencatat log belajar 7 hari berturut-turut',
    target: 7,
    value: (s) => s.longest_streak,
    label: (v, t) => `${Math.min(v, t)}/${t} hari`,
  },
  {
    id: 'logs_10',
    title: '10 Log',
    description: 'Mencatat 10 log belajar',
    target: 10,
    value: (s) => s.total_logs,
    label: (v, t) => `${Math.min(v, t)}/${t} log`,
  },
  {
    id: 'hours_50',
    title: '50 Jam Belajar',
    description: 'Mengumpulkan total 50 jam belajar',
    target: 3000, // dalam menit
    value: (s) => s.total_minutes,
    label: (v, t) => `${Math.floor(Math.min(v, t) / 60)}/${t / 60} jam`,
  },
];

// Streak = jumlah hari berturut-turut yang memiliki minimal satu log.
// Streak saat ini tetap hidup jika log terakhir jatuh hari ini atau kemarin.
function computeStreaks(dates) {
  const days = [...new Set(dates)].map(toDayNumber).sort((a, b) => a - b);
  if (days.length === 0) return { current: 0, longest: 0 };

  let longest = 1;
  let run = 1;
  for (let i = 1; i < days.length; i++) {
    run = days[i] === days[i - 1] + 1 ? run + 1 : 1;
    if (run > longest) longest = run;
  }
  // setelah perulangan, `run` adalah panjang rangkaian terakhir
  const last = days[days.length - 1];
  const today = toDayNumber(todayStr());
  const current = last >= today - 1 ? run : 0;
  return { current, longest };
}

// dates: array "YYYY-MM-DD" (boleh ganda); total_logs dan total_minutes dihitung pemanggil
// dari sekumpulan log yang sama (semua log untuk pemilik, hanya log publik untuk pengunjung).
function computeAchievements({ dates, total_logs, total_minutes }) {
  const { current, longest } = computeStreaks(dates);
  const stats = {
    current_streak: current,
    longest_streak: longest,
    total_logs,
    total_minutes,
  };
  return {
    ...stats,
    badges: BADGES.map((b) => {
      const v = b.value(stats);
      return {
        id: b.id,
        title: b.title,
        description: b.description,
        earned: v >= b.target,
        progress_label: b.label(v, b.target),
      };
    }),
  };
}

module.exports = { computeAchievements };