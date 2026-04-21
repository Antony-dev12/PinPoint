import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { authRoutes } from './auth/routes';
import { sessionRoutes } from './sessions/routes';
import { attendanceRoutes } from './attendance/routes';

dotenv.config();

const app = express();

app.use(cors());
app.use(express.json({ limit: '64kb' }));

app.get('/health', (_, res) => res.json({ ok: true }));

app.use('/auth', authRoutes);
app.use('/sessions', sessionRoutes);
app.use('/attendance', attendanceRoutes);

const port = Number(process.env.PORT) || 3000;
app.listen(port, () => {
  console.log(`API on :${port}`);
});
