import { Router } from 'express';
import bcrypt from 'bcrypt';
import { pool } from '../db';
import { SignupSchema, LoginSchema } from '../schemas';
import { signAccessToken, signRefreshToken, verifyRefreshToken } from './jwt';
import { requireAuth, AuthRequest } from './middleware';

export const authRoutes = Router();

authRoutes.post('/signup', async (req, res) => {
  try {
    const data = SignupSchema.parse(req.body);
    const passwordHash = await bcrypt.hash(data.password, 10);

    const result = await pool.query(
      'INSERT INTO users (email, password_hash, full_name, id_number, role) VALUES ($1, $2, $3, $4, $5) RETURNING id, email, full_name, role',
      [data.email, passwordHash, data.full_name, data.id_number, data.role]
    );

    res.status(201).json(result.rows[0]);
  } catch (err: any) {
    if (err.code === '23505') {
      return res.status(400).json({ error: 'Email already exists' });
    }
    res.status(400).json({ error: err.message || 'Signup failed' });
  }
});

authRoutes.post('/login', async (req, res) => {
  try {
    const data = LoginSchema.parse(req.body);
    const result = await pool.query('SELECT * FROM users WHERE email = $1', [data.email]);
    const user = result.rows[0];

    if (!user || !(await bcrypt.compare(data.password, user.password_hash))) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const access = signAccessToken({ sub: user.id, role: user.role });
    const refresh = signRefreshToken({ sub: user.id });

    res.json({
      access,
      refresh,
      user: {
        id: user.id,
        email: user.email,
        full_name: user.full_name,
        role: user.role,
      },
    });
  } catch (err: any) {
    res.status(400).json({ error: err.message || 'Login failed' });
  }
});

authRoutes.post('/refresh', async (req, res) => {
  const { refresh } = req.body;
  if (!refresh) return res.status(400).json({ error: 'Refresh token required' });

  try {
    const payload = verifyRefreshToken(refresh);
    const result = await pool.query('SELECT role FROM users WHERE id = $1', [payload.sub]);
    const user = result.rows[0];

    if (!user) return res.status(401).json({ error: 'User not found' });

    const access = signAccessToken({ sub: payload.sub, role: user.role });
    res.json({ access });
  } catch (err) {
    res.status(401).json({ error: 'Invalid refresh token' });
  }
});

authRoutes.get('/me', requireAuth, async (req: AuthRequest, res) => {
  const result = await pool.query('SELECT id, email, full_name, id_number, role FROM users WHERE id = $1', [req.user?.sub]);
  res.json(result.rows[0]);
});
