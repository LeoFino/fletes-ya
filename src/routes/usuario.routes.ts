import { Router } from 'express';
import { authMiddleware } from '../middlewares/auth.middleware';

const router = Router();

// Rutas protegidas con JWT
router.use(authMiddleware as any);

// TODO: agregar endpoints de usuario

export default router;
