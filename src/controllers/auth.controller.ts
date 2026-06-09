import { Request, Response, NextFunction } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { prisma } from '../config/prisma';
import { createError } from '../middlewares/errorHandler';

// POST /api/auth/registro
export const registro = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { nombre, apellido, email, telefono, password } = req.body;

    if (!nombre || !email || !password) {
      return next(createError('Nombre, email y password son requeridos', 400));
    }

    const existe = await prisma.usuario.findUnique({ where: { email } });
    if (existe) return next(createError('El email ya esta registrado', 409));

    const passwordHash = await bcrypt.hash(password, 10);

    const usuario = await prisma.usuario.create({
      data: { nombre, apellido, email, telefono, passwordHash },
      select: { id: true, nombre: true, apellido: true, email: true }
    });

    res.status(201).json({ success: true, data: usuario });
  } catch (err) {
    next(err);
  }
};

// POST /api/auth/login
export const login = async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return next(createError('Email y password son requeridos', 400));
    }

    const usuario = await prisma.usuario.findUnique({ where: { email } });
    if (!usuario) return next(createError('Credenciales invalidas', 401));

    const passwordOk = await bcrypt.compare(password, usuario.passwordHash);
    if (!passwordOk) return next(createError('Credenciales invalidas', 401));

    const token = jwt.sign(
      { id: usuario.id, email: usuario.email, rol: 'usuario' },
      process.env.JWT_SECRET!,
      { expiresIn: '24h' }
    );

    res.json({
      success: true,
      token,
      usuario: { id: usuario.id, nombre: usuario.nombre, email: usuario.email }
    });
  } catch (err) {
    next(err);
  }
};
