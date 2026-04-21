import fs from 'fs';
import path from 'path';
import { pool } from './db';

async function migrate() {
  const client = await pool.connect();
  try {
    console.log('Running migrations...');
    const sqlPath = path.join(__dirname, 'migrations', '001_init.sql');
    const sql = fs.readFileSync(sqlPath, 'utf8');
    await client.query(sql);
    console.log('Migrations completed successfully.');
  } catch (err) {
    console.error('Migration failed:', err);
    process.exit(1);
  } finally {
    client.release();
    await pool.end();
  }
}

migrate();
