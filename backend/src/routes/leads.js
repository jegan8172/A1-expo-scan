const router = require('express').Router();
const ExcelJS = require('exceljs');
const db = require('../db');
const { requireAuth, requireAdmin } = require('../auth');

const FIELDS = ['expo_id', 'company_name', 'contact_person', 'designation', 'phone', 'alt_phone', 'email', 'website',
  'company_address', 'city', 'industry', 'product_interest', 'rating', 'notes', 'source', 'raw_text'];

router.use(requireAuth);

function pick(body) {
  const out = {};
  for (const k of FIELDS) if (body?.[k] !== undefined) out[k] = body[k] === '' ? null : body[k];
  if (out.email) out.email = String(out.email).trim().toLowerCase();
  if (out.rating && !['hot', 'warm', 'cold'].includes(out.rating)) out.rating = null;
  if (out.source && !['qr', 'card', 'manual'].includes(out.source)) out.source = 'manual';
  return out;
}

function buildFilter(q) {
  const where = []; const vals = [];
  if (q.expo_id) { where.push('l.expo_id = ?'); vals.push(q.expo_id); }
  if (q.industry) { where.push('l.industry = ?'); vals.push(q.industry); }
  if (q.rating) { where.push('l.rating = ?'); vals.push(q.rating); }
  if (q.captured_by) { where.push('l.captured_by = ?'); vals.push(q.captured_by); }
  if (q.from) { where.push('l.created_at >= ?'); vals.push(q.from); }
  if (q.to) { where.push('l.created_at < DATE_ADD(?, INTERVAL 1 DAY)'); vals.push(q.to); }
  if (q.search) {
    const s = `%${q.search}%`;
    where.push('(l.company_name LIKE ? OR l.contact_person LIKE ? OR l.phone LIKE ? OR l.email LIKE ? OR l.city LIKE ?)');
    vals.push(s, s, s, s, s);
  }
  return { sql: where.length ? 'WHERE ' + where.join(' AND ') : '', vals };
}

const SELECT = `SELECT l.*, e.name AS expo_name, u.name AS captured_by_name
  FROM leads l LEFT JOIN expos e ON e.id = l.expo_id LEFT JOIN users u ON u.id = l.captured_by`;

// List with filters + paging
router.get('/', async (req, res, next) => {
  try {
    const { sql, vals } = buildFilter(req.query);
    const limit = Math.min(Number(req.query.limit) || 50, 200);
    const offset = Math.max(Number(req.query.offset) || 0, 0);
    const [rows] = await db.query(`${SELECT} ${sql} ORDER BY l.created_at DESC LIMIT ? OFFSET ?`, [...vals, limit, offset]);
    const [[{ total }]] = await db.query(`SELECT COUNT(*) AS total FROM leads l ${sql}`, vals);
    res.json({ total, rows });
  } catch (e) { next(e); }
});

// Dashboard numbers
router.get('/stats', async (req, res, next) => {
  try {
    const { sql, vals } = buildFilter(req.query);
    const [[totals]] = await db.query(
      `SELECT COUNT(*) AS total,
        CAST(COALESCE(SUM(DATE(l.created_at) = CURDATE()),0) AS UNSIGNED) AS today,
        CAST(COALESCE(SUM(l.rating = 'hot'),0) AS UNSIGNED) AS hot, CAST(COALESCE(SUM(l.rating = 'warm'),0) AS UNSIGNED) AS warm, CAST(COALESCE(SUM(l.rating = 'cold'),0) AS UNSIGNED) AS cold
       FROM leads l ${sql}`, vals);
    const [byIndustry] = await db.query(
      `SELECT COALESCE(l.industry, 'Not set') AS industry, COUNT(*) AS count FROM leads l ${sql}
       GROUP BY COALESCE(l.industry, 'Not set') ORDER BY count DESC LIMIT 10`, vals);
    const [byStaff] = await db.query(
      `SELECT COALESCE(u.name, 'Unknown') AS staff, COUNT(*) AS count FROM leads l LEFT JOIN users u ON u.id = l.captured_by ${sql}
       GROUP BY COALESCE(u.name, 'Unknown') ORDER BY count DESC`, vals);
    res.json({ totals, byIndustry, byStaff });
  } catch (e) { next(e); }
});

// Distinct industries for filter dropdown
router.get('/industries', async (req, res, next) => {
  try {
    const [rows] = await db.query('SELECT DISTINCT industry FROM leads WHERE industry IS NOT NULL ORDER BY industry');
    res.json(rows.map((r) => r.industry));
  } catch (e) { next(e); }
});

// Duplicate check before saving (same phone or email)
router.get('/check-duplicate', async (req, res, next) => {
  try {
    const { phone, email } = req.query;
    if (!phone && !email) return res.json([]);
    const [rows] = await db.query(
      `${SELECT} WHERE (? IS NOT NULL AND l.phone = ?) OR (? IS NOT NULL AND l.email = ?) LIMIT 5`,
      [phone || null, phone || null, email ? email.toLowerCase() : null, email ? email.toLowerCase() : null]);
    res.json(rows);
  } catch (e) { next(e); }
});

// Excel export
router.get('/export', async (req, res, next) => {
  try {
    const { sql, vals } = buildFilter(req.query);
    const [rows] = await db.query(`${SELECT} ${sql} ORDER BY l.created_at DESC`, vals);
    const wb = new ExcelJS.Workbook();
    const ws = wb.addWorksheet('Leads');
    ws.columns = [
      { header: 'Date', key: 'created_at', width: 20 },
      { header: 'Expo', key: 'expo_name', width: 24 },
      { header: 'Company Name', key: 'company_name', width: 30 },
      { header: 'Contact Person', key: 'contact_person', width: 24 },
      { header: 'Designation', key: 'designation', width: 20 },
      { header: 'Phone', key: 'phone', width: 18 },
      { header: 'Alt Phone', key: 'alt_phone', width: 18 },
      { header: 'Email', key: 'email', width: 30 },
      { header: 'Website', key: 'website', width: 26 },
      { header: 'Company Address', key: 'company_address', width: 40 },
      { header: 'City', key: 'city', width: 16 },
      { header: 'Industry', key: 'industry', width: 20 },
      { header: 'Product Interest', key: 'product_interest', width: 24 },
      { header: 'Rating', key: 'rating', width: 10 },
      { header: 'Notes', key: 'notes', width: 40 },
      { header: 'Source', key: 'source', width: 10 },
      { header: 'Captured By', key: 'captured_by_name', width: 20 },
    ];
    ws.getRow(1).font = { bold: true };
    ws.views = [{ state: 'frozen', ySplit: 1 }];
    rows.forEach((r) => ws.addRow(r));
    res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    res.setHeader('Content-Disposition', `attachment; filename="expo-leads-${new Date().toISOString().slice(0, 10)}.xlsx"`);
    await wb.xlsx.write(res);
    res.end();
  } catch (e) { next(e); }
});

router.get('/:id', async (req, res, next) => {
  try {
    const [rows] = await db.query(`${SELECT} WHERE l.id = ?`, [req.params.id]);
    if (!rows[0]) return res.status(404).json({ error: 'Not found' });
    res.json(rows[0]);
  } catch (e) { next(e); }
});

router.post('/', async (req, res, next) => {
  try {
    const data = pick(req.body);
    if (!data.company_name && !data.contact_person && !data.phone && !data.email) {
      return res.status(400).json({ error: 'Enter at least a company, name, phone or email' });
    }
    data.captured_by = req.user.id;
    const keys = Object.keys(data);
    const [r] = await db.query(`INSERT INTO leads (${keys.join(', ')}) VALUES (${keys.map(() => '?').join(', ')})`, keys.map((k) => data[k]));
    res.status(201).json({ id: r.insertId });
  } catch (e) { next(e); }
});

router.put('/:id', async (req, res, next) => {
  try {
    const data = pick(req.body);
    const keys = Object.keys(data);
    if (!keys.length) return res.status(400).json({ error: 'Nothing to update' });
    // Staff can edit only their own leads; admins can edit all
    const guard = req.user.role === 'admin' ? '' : ' AND captured_by = ?';
    const vals = [...keys.map((k) => data[k]), req.params.id];
    if (guard) vals.push(req.user.id);
    const [r] = await db.query(`UPDATE leads SET ${keys.map((k) => `${k} = ?`).join(', ')} WHERE id = ?${guard}`, vals);
    if (!r.affectedRows) return res.status(404).json({ error: 'Not found or not allowed' });
    res.json({ ok: true });
  } catch (e) { next(e); }
});

router.delete('/:id', requireAdmin, async (req, res, next) => {
  try {
    await db.query('DELETE FROM leads WHERE id = ?', [req.params.id]);
    res.json({ ok: true });
  } catch (e) { next(e); }
});

module.exports = router;
