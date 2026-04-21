import { Router } from 'express';
import { pool } from '../db';
import { SessionSchema } from '../schemas';
import { requireAuth, requireRole, AuthRequest } from '../auth/middleware';

export const sessionRoutes = Router();

sessionRoutes.post('/', requireAuth, requireRole('lecturer'), async (req: AuthRequest, res) => {
  try {
    const data = SessionSchema.parse(req.body);
    const result = await pool.query(
      `INSERT INTO class_sessions 
      (lecturer_id, course_code, title, latitude, longitude, radius_meters, starts_at, ends_at) 
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8) 
      RETURNING *`,
      [req.user!.sub, data.course_code, data.title, data.latitude, data.longitude, data.radius_meters, data.starts_at, data.ends_at]
    );
    res.status(201).json(result.rows[0]);
  } catch (err: any) {
    res.status(400).json({ error: err.message });
  }
});

sessionRoutes.get('/', requireAuth, async (req: AuthRequest, res) => {
  try {
    let result;
    if (req.user!.role === 'lecturer') {
      result = await pool.query('SELECT * FROM class_sessions WHERE lecturer_id = $1 ORDER BY starts_at DESC', [req.user!.sub]);
    } else {
      // Students see sessions active now or upcoming today
      result = await pool.query(
        'SELECT * FROM class_sessions WHERE ends_at > now() ORDER BY starts_at ASC'
      );
    }
    res.json(result.rows);
  } catch (err: any) {
    res.status(400).json({ error: err.message });
  }
});

sessionRoutes.get('/:id', requireAuth, async (req: AuthRequest, res) => {
  try {
    const sessionResult = await pool.query('SELECT * FROM class_sessions WHERE id = $1', [req.params.id]);
    const session = sessionResult.rows[0];

    if (!session) return res.status(404).json({ error: 'Session not found' });

    if (req.user!.role === 'lecturer' && session.lecturer_id === req.user!.sub) {
      const attendanceResult = await pool.query(
        `SELECT a.*, u.full_name, u.id_number 
         FROM attendance a 
         JOIN users u ON a.student_id = u.id 
         WHERE a.session_id = $1`,
        [req.params.id]
      );
      return res.json({ ...session, attendees: attendanceResult.rows });
    }

    res.json(session);
  } catch (err: any) {
    res.status(400).json({ error: err.message });
  }
});
