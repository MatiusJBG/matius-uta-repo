# Arquitectura de los proyectos · Sprint 1

**Responsable de preparación:** Matías Morales (S1-T01 y S1-T04). **Revisión:** Cristian/Jhon para backend; Alexis para frontend.

## 1. Alcance

Esta guía cubre la creación inicial de las aplicaciones, sus carpetas, configuración de TypeScript, composición y documentación de arranque. El producto se mantiene en dos repositorios Git independientes: backend (API) y frontend (web). Cada repo tiene su `package.json`, `package-lock.json`, configuración, README y pipeline propios; no hay workspaces ni lockfile común.

Esta guía no contiene instrucciones para crear, iniciar, modificar o borrar bases de datos. Leerla o preparar los proyectos no autoriza a ejecutar Docker, SQL ni herramientas de Prisma. PostgreSQL, Compose, migraciones, seeds, roles, permisos, credenciales, URLs de conexión y Prisma pertenecen exclusivamente a [Manual de operaciones de la base de datos](../instrucciones-base-datos/CREAR_Y_OPERAR_BASE_DATOS_DOCKER_POSTGRESQL.md), y sus comandos se ejecutan solo cuando Matías lo solicite expresamente.

## 2. Decisiones de arquitectura

- **Backend:** Node.js 24 LTS, Express 5 y TypeScript 6.0.3. La API es un monolito modular con módulos `zones` y `orders`.
- **Frontend:** React 19.3, Vite 8.3 y TypeScript 6.0.3. La web consume el backend únicamente por HTTP.
- **Repositorios separados:** no importar archivos del otro clon ni compartir dependencias mediante rutas locales. Cristian mantiene el contrato HTTP canónico en `backend/docs/contracts/openapi.yaml`; Alexis consume una copia versionada en frontend e identifica la revisión backend.
- **Clean Architecture:** Domain contiene reglas y modelos puros; Application contiene casos de uso y puertos; Infrastructure implementa adaptadores; Presentation contiene HTTP o UI; Bootstrap configura dependencias y arranca el proceso.
- **Dirección de dependencias:** Domain/Application no importan frameworks, ORM, SQL, HTTP, entorno ni IO. Presentation depende de casos y tipos de Application, no de adapters concretos. Bootstrap conecta los módulos. No se permiten ciclos, tampoco por aliases, imports de tipos ni reexports.
- **SOLID:** cada pieza tiene una responsabilidad y propietario; los puertos describen operaciones mínimas; implementaciones distintas deben conservar semántica; la composición depende de abstracciones internas.
- Validar entradas en los bordes, mapear errores técnicos y de dominio, parametrizar consultas y mantener secretos fuera de Git. Los detalles de acceso a PostgreSQL se definen en el manual DB.

## 3. Estructura objetivo del backend

Rutas relativas a la raíz del clon backend:

```text
/
  package.json
  package-lock.json
  tsconfig.json
  .nvmrc
  .env.example
  README.md
  src/
    bootstrap/                     createApp, configuración e inicio con listen
    modules/
      zones/
        domain/                    Zone y política de nombre
        application/
          ports/                   ZoneReader/ZoneWriter
          use-cases/                CreateZone/ListZones
        infrastructure/postgres/   adapters y mappers (DB manual)
        presentation/http/          router/controller y mapper HTTP
      orders/
        domain/                    Pedido, dirección y valores fecha/hora
        application/
          ports/                   OrderReader/Writer, ZoneLookup, Clock
          use-cases/                RegisterOrder/GetOrder/ListOrders
        infrastructure/             adapters y bridge ZoneLookup (DB manual)
        presentation/http/          HTTP sin reglas de negocio ni ORM
  test/integration/                 ubicación de la suite API de Jhon
  prisma/                           ubicación definida por el manual DB
  database/                         solo recursos definidos por el manual DB
```

El backend separa `createApp(dependencies)` de la entrada que inicia `listen`. La configuración de proceso se lee en Bootstrap y se inyecta. Los módulos no leen variables globales ni crean clientes de infraestructura.

## 4. Estructura objetivo del frontend

Rutas relativas a la raíz del clon frontend:

```text
/
  package.json
  package-lock.json
  tsconfig.json
  vite.config.ts
  index.html
  .nvmrc
  .env.example
  README.md
  src/
    bootstrap/                     entrada React y composition root
    shared/
      ui/                           componentes y tokens únicos (Alexis)
      infrastructure/http/          cliente HTTP único (Alexis)
    features/
      zones/
        domain/                     modelos propios del cliente
        application/                casos/servicios y puerto ZoneGateway
        infrastructure/http/        HttpZoneGateway y mapper JSON
        presentation/                formularios, lista y selector React
      orders/                       mismas capas para registro/listado/filtros
  docs/contracts/                   revisión aprobada del OpenAPI consumido
  cypress/                          única suite E2E (Matías)
```

Los componentes no llaman `fetch` ni conocen DTOs de base de datos. Bootstrap inyecta gateways mediante composición, factories, props o contexto de servicios. Las entidades Prisma no se copian al dominio ni al contrato HTTP.

## 5. Preparación y comandos de aplicación

Las versiones de runtime y herramientas usadas en D1 están fijadas en los `package.json` y lockfiles de cada clon. El scaffold se prepara una sola vez; el equipo continúa dentro de esos repositorios y no vuelve a generar el proyecto completo.

| Repo | Versión base | Comandos documentados en su README |
|---|---|---|
| Backend | Node 24, npm 11, TypeScript 6.0.3, Express 5.3.0 | `npm ci`, `npm run dev`, `npm run typecheck`, `npm run build`, `npm start` |
| Frontend | Node 24, npm 11, TypeScript 6.0.3, React 19.3.0, Vite 8.3.2 | `npm ci`, `npm run dev`, `npm run typecheck`, `npm run build`, `npm run preview` |

El frontend usa `VITE_API_BASE_URL` como configuración pública. El backend define su puerto y el origen web permitido mediante configuración inyectada desde Bootstrap. Ningún valor `VITE_*` puede contener credenciales.

El README de aplicaciones solo documenta desarrollo, tipos, build y runners de ese repo. Los comandos y procedimientos para PostgreSQL permanecen únicamente en el manual DB.

## 6. Integración entre los repositorios

- La única frontera web/backend es HTTP. La URL base la configura el frontend; el backend restringe CORS al origen web acordado. La autorización de la API y los permisos de la cuenta PostgreSQL se especifican en sus documentos propios.
- Cada cambio incompatible del contrato requiere coordinar PR de ambos repos. La copia OpenAPI de frontend registra el commit/hash de backend; no se usa una dependencia por ruta local.
- Los jobs no asumen que el otro clon está en una carpeta hermana. CI fija explícitamente la revisión de backend que atiende a Cypress.
- No copiar Compose, migraciones, semillas o secretos al frontend.

## 7. Responsabilidades y límites de esta preparación

| Trabajo | Responsable | Documento/ubicación |
|---|---|---|
| Scaffold, configuración base y carpetas de las dos apps | Matías | Este documento y README de cada repo |
| Contrato HTTP canónico | Cristian | `backend/docs/contracts/openapi.yaml` |
| Zonas y calidad/integración backend | Jhon | módulos backend y configuración backend |
| Features, UI, cliente HTTP y calidad frontend | Alexis | `frontend/src` y configuración frontend |
| PostgreSQL, Compose, migraciones, permisos, Prisma y fixtures | Matías | Manual DB y solo el repositorio backend |
| CI y Cypress | Matías con la configuración de calidad de Jhon/Alexis | workflows propios y `frontend/cypress` |

La configuración ESLint/Sonar de los repositorios la mantiene su responsable de calidad. Esta preparación no crea reglas alternativas, pruebas unitarias, una suite contractual ni una segunda suite E2E.

## 8. Criterios de aceptación de T01/T04

- Ambos clones conservan sus remotos Git; cada aplicación tiene su lockfile y configuración estricta independientes.
- Backend separa `createApp` de `listen`; frontend arranca desde `src/bootstrap` y `index.html` apunta a esa entrada.
- La estructura por capas está preparada sin lógica de negocio, contrato paralelo ni adapters duplicados.
- Los README indican versiones y comandos de aplicación disponibles.
- No se crea, inicia, modifica ni elimina PostgreSQL como parte de T01/T04. Su estado se informa solamente en el manual DB y requiere una solicitud explícita para ejecutar operaciones.

No crear pruebas vacías para presentar un pipeline aprobado. El equipo acordó excluir pruebas unitarias; esa exclusión no se declara como cumplimiento del requisito del enunciado.
