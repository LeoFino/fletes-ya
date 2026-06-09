import express from 'express';
import { registro, login } from '../controllers/authController.js';

const router = express.Router();

// POST /api/auth/registro
router.post('/registro', registro);

// POST /api/auth/login
router.post('/login', login);

export default router;
