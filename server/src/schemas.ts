import { z } from 'zod';

export const SignupSchema = z.object({
  email: z.string().email().max(255),
  password: z.string().min(8).max(72),
  full_name: z.string().min(2).max(100),
  id_number: z.string().min(3).max(30),
  role: z.enum(['student', 'lecturer']),
});

export const LoginSchema = z.object({
  email: z.string().email(),
  password: z.string(),
});

export const SessionSchema = z.object({
  course_code: z.string(),
  title: z.string(),
  latitude: z.number(),
  longitude: z.number(),
  radius_meters: z.number().default(50),
  starts_at: z.string().datetime(),
  ends_at: z.string().datetime(),
});

export const AttendanceSchema = z.object({
  session_id: z.string().uuid(),
  latitude: z.number(),
  longitude: z.number(),
  device_id: z.string(),
});
