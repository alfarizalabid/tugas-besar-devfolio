const pool = require("../db");

function toSlug(name) {
  return (
    name
      .toLowerCase()
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "") // buang aksen
      .replace(/[^a-z0-9]+/g, "-") // selain huruf/angka jadi tanda hubung
      .replace(/^-+|-+$/g, "") || "user"
  );
}

async function uniqueSlug(name) {
  const base = toSlug(name);
  let slug = base;
  for (let i = 0; i < 10; i++) {
    const [rows] = await pool.query(
      "SELECT 1 FROM users WHERE public_identifier = ?",
      [slug],
    );
    if (rows.length === 0) return slug;
    slug = `${base}-${Math.floor(100 + Math.random() * 900)}`; // contoh: ahmad-rizky-102
  }
  throw new Error("Gagal membuat slug unik");
}

module.exports = { uniqueSlug };
