# 🚛 Fletes Ya

> App tipo Uber para fletes — conecta usuarios con conductores verificados para trasladar objetos grandes o pesados.

**Equipo:** Carrasco Gustavo · Fino Leandro · Reche Ezequiel  
**Instituto:** I.E.S. N° 9-012 San Rafael — Informática

---

## 🏗️ Stack Tecnológico

| Capa | Tecnología |
|------|-----------|
| Runtime | Node.js 20+ |
| Framework | Express.js |
| Lenguaje | TypeScript |
| Base de datos | PostgreSQL 15 |
| ORM | Prisma |
| Autenticación | JWT |
| Contenedores | Docker + Docker Compose |
| Frontend | React Native (Expo) |

---

## 📁 Estructura del Proyecto

```
fletes-ya/
├── src/
│   ├── controllers/     # Reciben requests HTTP y llaman a services
│   ├── services/        # Lógica de negocio
│   ├── repositories/    # Acceso a base de datos (via Prisma)
│   ├── routes/          # Definición de rutas de la API
│   ├── middlewares/      # Auth JWT, validaciones, manejo de errores
│   ├── models/          # Tipos e interfaces TypeScript
│   ├── utils/           # Helpers reutilizables
│   ├── config/          # Configuración (db, jwt, etc.)
│   └── types/           # Types globales de TypeScript
├── database/
│   ├── migrations/      # Scripts SQL versionados
│   └── seeds/           # Datos de prueba
├── prisma/
│   └── schema.prisma    # Esquema de base de datos
├── docs/                # Documentación adicional
├── .env.example         # Variables de entorno de ejemplo
├── docker-compose.yml   # Entorno local completo
└── README.md
```

---

## 🚀 Cómo levantar el proyecto

### Requisitos
- Node.js 20+
- Docker Desktop

### 1. Clonar el repo
```bash
git clone https://github.com/TU_USUARIO/fletes-ya.git
cd fletes-ya
```

### 2. Configurar variables de entorno
```bash
cp .env.example .env
# Editá el .env con tus valores
```

### 3. Levantar base de datos
```bash
docker-compose up -d postgres
```

### 4. Instalar dependencias y correr migraciones
```bash
npm install
npx prisma migrate dev
npx prisma db seed
```

### 5. Iniciar el servidor
```bash
npm run dev
# API disponible en http://localhost:3000
```

---

## 🌿 Ramas

| Rama | Uso |
|------|-----|
| `main` | Producción — solo código estable |
| `develop` | Integración — base de trabajo diario |
| `feature/nombre` | Nueva funcionalidad |
| `fix/nombre` | Corrección de bugs |

### Flujo
```
feature/mi-feature → develop → main
```

---

## 👥 Distribución de tareas

| Integrante | Área |
|-----------|------|
| Leandro Fino | Infraestructura, DB, Docker, Auth API |
| Gustavo Carrasco | Endpoints de viajes y conductores |
| Ezequiel Reche | Frontend React Native |

---

## 📡 Endpoints principales

```
POST   /api/auth/registro     — Registro de usuario
POST   /api/auth/login        — Login, devuelve JWT
GET    /api/usuarios/:id      — Perfil de usuario
GET    /api/conductores       — Lista conductores disponibles
POST   /api/viajes            — Crear solicitud de flete
GET    /api/viajes/:id        — Detalle de un viaje
PATCH  /api/viajes/:id/estado — Actualizar estado del viaje
POST   /api/calificaciones    — Calificar un viaje
```
