# 🐒 MonkeyType — Typing Speed Test

Clon de MonkeyType con backend propio en TypeScript + Express + MongoDB.

## 📁 Estructura del proyecto

```
MonkeyType/
├── docker-compose.yml
├── .env
├── .env.example
├── package.json
├── tsconfig.json
├── public/                  ← Frontend estático (servido por Express)
├── src/
│   ├── app.ts
│   ├── core/                ← Configuración técnica compartida (env, jwt, bcrypt)
│   ├── domain/              ← Entidades, puertos, casos de uso, reglas de negocio
│   ├── infrastructure/      ← Persistencia Mongo, repositorios y adaptadores
│   └── presentation/        ← Rutas HTTP, controladores y middlewares
└── mongo/                   ← Volumen local de datos de MongoDB
```

## 🚀 Cómo correr el proyecto

### Prerrequisitos
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) instalado y corriendo
- [Node.js 18+](https://nodejs.org/) instalado

### Paso 1 — Levantar MongoDB con Docker

Desde la raíz del proyecto:

```bash
docker compose up -d
```

Para detenerlo:

```bash
docker compose down
```

### Paso 2 — Configurar variables de entorno

En la raíz del proyecto:

```bash
copy .env.example .env
```

### Paso 3 — Instalar dependencias

```bash
npm install
```

### Paso 4 — Correr en modo desarrollo

```bash
npm run dev
```

Abre el navegador en **http://localhost:3000**.

## 📦 Scripts disponibles

| Comando | Descripción |
|---|---|
| `npm run dev` | Desarrollo con hot-reload (ts-node-dev) |
| `npm run build` | Compila TypeScript a JavaScript en `dist/` |
| `npm start` | Compila y ejecuta en producción |
