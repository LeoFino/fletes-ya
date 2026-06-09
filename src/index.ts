import express from 'express';
import cors from 'cors';
import morgan from 'morgan';
import dotenv from 'dotenv';

import authRoutes        from './routes/auth.routes';
import usuarioRoutes     from './routes/usuario.routes';
import conductorRoutes   from './routes/conductor.routes';
import viajeRoutes       from './routes/viaje.routes';
import calificacionRoutes from './routes/calificacion.routes';
import { errorHandler }  from './middlewares/errorHandler';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

// ── Middlewares globales ──────────────────────────────
app.use(cors());
app.use(morgan('dev'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// ── Rutas ─────────────────────────────────────────────
app.use('/api/auth',           authRoutes);
app.use('/api/usuarios',       usuarioRoutes);
app.use('/api/conductores',    conductorRoutes);
app.use('/api/viajes',         viajeRoutes);
app.use('/api/calificaciones', calificacionRoutes);

// ── Health check ──────────────────────────────────────
app.get('/health', (_req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// ── Manejo de errores (siempre al final) ─────────────
app.use(errorHandler);

app.listen(PORT, () => {
  console.log(`🚛 Fletes Ya API corriendo en http://localhost:${PORT}`);
});

export default app;
