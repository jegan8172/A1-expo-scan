const router = require('express').Router();
const db = require('../db');
const { requireAuth, requireAdmin } = require('../auth');

router.use(requireAuth);

router.get('/', async (req, res, next) => {
  try {
    const onlyActive = req.query.active === '1';
    const [rows] = await db.query(
      `SELECT e.*, (SELECT COUNT(*) FROM leads l WHERE l.expo_id = e.id) AS lead_count
       FROM expos e ${onlyActive ? 'WHERE e.is_active = 1' : ''} ORDER BY e.start_date DESC, e.id DESC`
    );
    res.json(rows);
  } catch (e) { next(e); }
});

router.post('/', requireAdmin, async (req, res, next) => {
  try {
    const { name, city = null, start_date = null, end_date = null } = req.body || {};
    if (!name) return res.status(400).json({ error: 'Expo name required' });
    const [r] = await db.query('INSERT INTO expos (name, city, start_date, end_date) VALUES (?, ?, ?, ?)',
      [name.trim(), city, start_date || null, end_date || null]);
    res.status(201).json({ id: r.insertId });
  } catch (e) { next(e); }
});

router.put('/:id', requireAdmin, async (req, res, next) => {
  try {
    const allowed = ['name', 'city', 'start_date', 'end_date', 'is_active'];
    const sets = []; const vals = [];
    for (const k of allowed) if (req.body?.[k] !== undefined) { sets.push(`${k} = ?`); vals.push(req.body[k] === '' ? null : req.body[k]); }
    if (!sets.length) return res.status(400).json({ error: 'Nothing to update' });
    vals.push(req.params.id);
    await db.query(`UPDATE expos SET ${sets.join(', ')} WHERE id = ?`, vals);
    res.json({ ok: true });
  } catch (e) { next(e); }
});

module.exports = router;
