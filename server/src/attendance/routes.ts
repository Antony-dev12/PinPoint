import { Router } from 'express';
import { pool } from '../db';
import { AttendanceSchema } from '../schemas';
import { requireAuth, requireRole, AuthRequest } from '../auth/middleware';

export const attendanceRoutes = Router();

// Haversine distance in meters
function getDistance(lat1: number, lon1: number, lat2: number, lon2: number) {
  const R = 6371e3; // metres
  const φ1 = lat1 * Math.PI / 180;
  const φ2 = lat2 * Math.PI / 180;
  const Δφ = (lat2 - lat1) * Math.PI / 180;
  const Δλ = (lon2 - lon1) * Math.PI / 180;

  const a = Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
            Math.cos(φ1) * Math.cos(φ2) *
            Math.sin(Δλ / 2) * Math.sin(Δλ / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return R * c;
}

attendanceRoutes.post('/mark', requireAuth, requireRole('student'), async (req: AuthRequest, res) => {
  try {
    const data = AttendanceSchema.parse(req.body);

    // 1. Fetch session
    const sessionResult = await pool.query('SELECT * FROM class_sessions WHERE id = $1', [data.session_id]);
    const session = sessionResult.rows[0];

    if (!session) return res.status(404).json({ error: 'Session not found' });

    // 2. Check timing
    const now = new Date();
    if (now < new Date(session.starts_at) || now > new Date(session.ends_at)) {
      return res.status(422).json({ error: 'Session is not active' });
    }

    // 3. Check distance
    const distance = getDistance(data.latitude, data.longitude, session.latitude, session.longitude);
    if (distance > session.radius_meters) {
      return res.status(422).json({ error: `Outside classroom radius. Distance: ${Math.round(distance)}m` });
    }

    // 4. Log attendance
    const result = await pool.query(
      `INSERT INTO attendance (session_id, student_id, latitude, longitude, device_id) 
       VALUES ($1, $2, $3, $4, $5) 
       RETURNING *`,
      [data.session_id, req.user!.sub, data.latitude, data.longitude, data.device_id]
    );

    res.status(201).json(result.rows[0]);
  } catch (err: any) {
    if (err.code === '23505') {
      return res.status(400).json({ error: 'Attendance already marked for this session' });
    }
    res.status(400).json({ error: err.message });
  }
});

attendanceRoutes.get('/me', requireAuth, requireRole('student'), async (req: AuthRequest, res) => {
  try {
    const result = await pool.query(
      `SELECT a.*, s.course_code, s.title, s.starts_at 
       FROM attendance a 
       JOIN class_sessions s ON a.session_id = s.id 
       WHERE a.student_id = $1 
       ORDER BY a.marked_at DESC`,
      [req.user!.sub]
    );
    res.json(result.rows);
  } catch (err: any) {
    res.status(400).json({ error: err.message });
  }
});
