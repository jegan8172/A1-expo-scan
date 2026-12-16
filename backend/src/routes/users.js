const router = require('express').Router();
const bcrypt = require('bcryptjs');
const db = require('../db');
const { requireAuth, requireAdmin } = require('../auth');

router.use(requireAuth, requireAdmin);

router.get('/', async (req, res, next) => {
  try {
    const [rows] = await db.query('SELECT id, name, email, role, is_active, created_at FROM users ORDER BY name');
    res.json(rows);
  } catch (e) { next(e); }
});

router.post('/', async (req, res, next) => {
  try {
    const { name, email, password, role = 'staff' } = req.body || {};
    if (!name || !email || !password || password.length < 8) {
      return res.status(400).json({ error: 'Name, email and a password of at least 8 characters are required' });
    }
    if (!['admin', 'staff'].includes(role)) return res.status(400).json({ error: 'Invalid role' });
    const [r] = await db.query(
      'INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, ?)',
      [name.trim(), email.trim().toLowerCase(), await bcrypt.hash(password, 10), role]
    );
    res.status(201).json({ id: r.insertId });
  } catch (e) {
    if (e.code === 'ER_DUP_ENTRY') return res.status(409).json({ error: 'Email already exists' });
    next(e);
  }
});

router.put('/:id', async (req, res, next) => {
  try {
    const { name, role, is_active, password } = req.body || {};
    const sets = []; const vals = [];
    if (name !== undefined) { sets.push('name = ?'); vals.push(name); }
    if (role !== undefined) {
      if (!['admin', 'staff'].includes(role)) return res.status(400).json({ error: 'Invalid role' });
      sets.push('role = ?'); vals.push(role);
    }
    if (is_active !== undefined) { sets.push('is_active = ?'); vals.push(is_active ? 1 : 0); }
    if (password) {
      if (password.length < 8) return res.status(400).json({ error: 'Password must be at least 8 characters' });
      sets.push('password_hash = ?'); vals.push(await bcrypt.hash(password, 10));
    }
    if (!sets.length) return res.status(400).json({ error: 'Nothing to update' });
    vals.push(req.params.id);
    await db.query(`UPDATE users SET ${sets.join(', ')} WHERE id = ?`, vals);
    res.json({ ok: true });
  } catch (e) { next(e); }
});

module.exports = router;
