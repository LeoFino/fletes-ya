import { Sequelize } from 'sequelize';
import dotenv from 'dotenv';
dotenv.config();

// SQLite para desarrollo local (sin instalar nada)
// Cambia a PostgreSQL descomentando las líneas del .env
const sequelize = new Sequelize({
  dialect: process.env.DB_DIALECT || 'sqlite',
  storage: process.env.DB_STORAGE || './fleteya.sqlite',

  // Para cuando cambien a PostgreSQL:
  host:     process.env.DB_HOST,
  port:     process.env.DB_PORT,
  database: process.env.DB_NAME,
  username: process.env.DB_USERNAME,
  password: process.env.DB_PASSWORD,

  logging: false, // cambiar a console.log para ver las queries SQL
});

export default sequelize;
