// Usage: node scripts/create-admin.js "Admin Name" admin@example.com StrongPassword123
require('dotenv').config();
const bcrypt = require('bcryptjs');
const db = require('../src/db');

(async () => {
  const [name, email, password] = process.argv.slice(2);
  if (!name || !email || !password || password.length < 8) {
    console.error('Usage: node scripts/create-admin.js "Name" email password(min 8 chars)');
    process.exit(1);
  }
  await db.query(
    `INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, 'admin')
     ON DUPLICATE KEY UPDATE password_hash = VALUES(password_hash), role = 'admin', is_active = 1`,
    [name, email.toLowerCase(), await bcrypt.hash(password, 10)]
  );
  console.log('Admin ready:', email);
  process.exit(0);
})().catch((e) => { console.error(e.message); process.exit(1); });
