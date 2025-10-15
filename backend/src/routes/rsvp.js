import express from 'express';
const router = express.Router();

// Simple in-memory store (replace with DB for production)
const rsvps = [];

/**
 * POST /api/rsvp
 * body: { name, attendance, message, guests }
 */
router.post('/', (req, res) => {
  const { name, attendance, message = '', guests = 0 } = req.body || {};
  if (!name || typeof attendance === 'undefined') {
    return res.status(400).json({ error: 'name and attendance are required' });
  }

  const entry = {
    id: rsvps.length + 1,
    name,
    attendance,
    message,
    guests,
    at: new Date().toISOString()
  };
  rsvps.push(entry);
  // TODO: persist to DB or send email
  return res.status(201).json({ success: true, rsvp: entry });
});

router.get('/', (req, res) => {
  res.json({ count: rsvps.length, items: rsvps });
});

export default router;
