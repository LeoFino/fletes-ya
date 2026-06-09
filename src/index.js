import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import sequelize from './config/database.js';
import './models/index.js'; // registra todos los modelos

// Rutas
import authRoutes from './routes/authRoutes.js';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

// ── Middlewares globales ───────────────────────────────────
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// ── Rutas ──────────────────────────────────────────────────
app.use('/api/auth', authRoutes);

// Ruta de prueba para verificar que el servidor anda
app.get('/', (req, res) => {
  res.json({ mensaje: '🚛 FleteYa API corriendo', version: '1.0.0' });
});

// ── Conectar DB y levantar servidor ───────────────────────
sequelize.sync({ alter: true })
  .then(() => {
    console.log('✅ Base de datos conectada');
    app.listen(PORT, () => {
      console.log(`🚀 Servidor corriendo en http://localhost:${PORT}`);
      console.log(`📋 Endpoints disponibles:`);
      console.log(`   POST http://localhost:${PORT}/api/auth/registro`);
      console.log(`   POST http://localhost:${PORT}/api/auth/login`);
    });
  })
  .catch(err => {
    console.error('❌ Error al conectar la base de datos:', err);
  });
