# Sprint 3 — Diseño y frontend (React)

Documento de ejecución. Está escrito para que se pueda entregar tal cual a una IA (Claude, ChatGPT, Copilot, Gemini) y ella haga todo el sprint sin preguntar nada. No hay decisiones abiertas: todo lo que hay que decidir ya está decidido aquí, y todo el código ya está escrito y probado. La IA solo tiene que crear los archivos exactamente como aparecen y ejecutar los comandos.

## 0. Cómo usar este documento con una IA

1. Crea una carpeta de trabajo (por ejemplo `proyecto-hci`), guarda dentro este archivo (`sprint-3-frontend-diseno.md`) y clona ahí el repositorio:
   ```bash
   git clone https://github.com/AdrianMora8/asistente-ia-usabilidad-hci.git
   ```
   Debe quedar así: `proyecto-hci/sprint-3-frontend-diseno.md` y `proyecto-hci/asistente-ia-usabilidad-hci/`. **Este archivo se queda fuera del repositorio: no lo subas.**
2. Abre la carpeta `asistente-ia-usabilidad-hci` en tu editor o en tu IA con acceso a terminal (Claude Code, Cursor, Copilot Agent, Codex, etc.).
3. Copia y pega este mensaje a la IA:

> Actúa como desarrollador senior. Lee COMPLETO el archivo `../sprint-3-frontend-diseno.md` (está en la carpeta superior de este repositorio, fuera de él; nunca lo agregues a un commit) y ejecútalo de principio a fin sin hacerme preguntas: crea la rama del sprint, escribe cada archivo exactamente como se indica (no cambies ni una línea de código), ejecuta los comandos y las pruebas, y ve haciendo los commits del plan de la sección 4.1 a medida que avanzas (uno por parte, con el mensaje exacto de la tabla; ni un solo commit gigante al final, ni más commits de los indicados). Al terminar, sube la rama y abre UN solo Pull Request hacia `develop` con las líneas `Closes #n` de las Issues del sprint. NO hagas merge: lo revisa y fusiona Adrián. Si algo falla, corrígelo tú. No agregues líneas `Co-Authored-By` ni menciones de IA en los commits. Al terminar, muéstrame la lista de la sección 9 (Definition of Done) marcada con ✅ o ❌.

4. Si tu IA no tiene acceso a los archivos, pégale el contenido completo de este documento y aplica tú los archivos que te devuelva.
5. No necesitas API key: el frontend solo llama al backend del Sprint 2.

## 1. Contexto (léelo, son 6 líneas)

- Proyecto: **Asistente IA para Pruebas de Usabilidad** (HCI, UTA). Un investigador registra observaciones de pruebas de usabilidad; el sistema las convierte con IA en una historia de usuario con criterios de aceptación, severidad y prioridad, que el investigador puede editar antes de exportar.
- El proyecto se divide en 3 sprints consecutivos (2 → 3 → 4). **Este es el Sprint 3: diseño (Mid-Fi y Hi-Fi) y frontend.** El Sprint 2 es el backend (NestJS + Gemini) y el Sprint 4 es exportación (Markdown/PDF) y QA. Los tres se ponen de acuerdo únicamente por el **contrato de la sección 5**.
- Tu carpeta de trabajo es **solo `frontend/`** (más las imágenes y el documento de diseño de `docs/` indicados en F5). No toques `backend/`.
- La carpeta `frontend/src/features/export/` es del Sprint 4. Tú solo creas allí el archivo `ExportPanel.tsx` provisional de F3; **no lo modifiques después** (el compañero del Sprint 4 lo reemplaza).
- Stack fijo: Node.js 20 o superior, Vite, React 19, TypeScript, Vitest, Testing Library. Sin librerías de UI, sin router, sin gestor de estado externo, sin Tailwind. Todo el CSS ya está escrito.
- Los estados de la IA se distinguen visualmente: bloque **"Sugerido por IA"** (borde punteado violeta) y bloque **"Editado por ti" / "Aceptado por ti"** (borde sólido verde azulado). Es un requisito del proyecto: no lo cambies.

## 2. Requisitos previos

| Qué | Cómo |
|---|---|
| Node.js 20+ | `node --version` debe mostrar v20 o superior |
| Git y acceso al repo | Adrián te agregó como colaborador en `AdrianMora8/asistente-ia-usabilidad-hci` |
| GitHub CLI (opcional) | `gh auth login`. Si no lo tienes, haz los Pull Requests desde la web de GitHub |
| Chrome o Chromium (para las capturas de F5) | En Linux: `chromium` o `google-chrome`. En Windows/Mac puedes hacer las capturas a mano (ver F5) |

## 3. Orden de los sprints y plazos

Los sprints se hacen **en orden**: primero el 2, luego el 3 y al final el 4. Cada uno empieza cuando el anterior ya está fusionado en `develop`, y termina con **un solo Pull Request** que revisa y fusiona Adrián.

| Sprint | Qué | Empieza cuando |
|---|---|---|
| 2 | Backend NestJS e IA | Ya está fusionado (es tu punto de partida) |
| **3 (este)** | Frontend y diseño | **Adrián te confirma que el Sprint 2 está fusionado en `develop`** |
| 4 | Exportación y QA | Adrián fusiona tu Pull Request |

**Antes de empezar comprueba** (debe existir el backend del Sprint 2):

```bash
git checkout develop && git pull origin develop && ls backend/src/ai/ai.controller.ts
```

Si el archivo no existe, el Sprint 2 aún no está fusionado: espera y avisa a Adrián.

**Plazos:** Adrián te confirma la hora límite de tu Pull Request. Todo el proyecto debe estar terminado el lunes 28 de septiembre; la verificación final es el martes 29 y la presentación el miércoles 30.

## 4. Reglas de trabajo (Git)

Este sprint se entrega con **una sola rama y un solo Pull Request**, con **varios commits pequeños** hechos a medida que avanzas (ni un commit gigante al final, ni cientos de commits). Si eres una IA, sigue estas reglas al pie de la letra.

1. **Prepara el repositorio.** Ya lo clonaste en la sección 0 y su rama por defecto es `develop`:
   ```bash
   git checkout develop
   git pull origin develop
   git checkout -b feature/sprint-3-frontend-diseno
   ```
2. **Trabaja todas las tareas de la sección 6 en esa misma rama**, en orden. No crees una rama ni un Pull Request por tarea.
3. **Haz los commits del plan de la sección 4.1.** Al terminar cada parte: `git add` de **solo los archivos de esa fila** (nunca `git add .` ni `git add -A` sobre todo el repositorio), revisa con `git status` y ejecuta `git commit -m "<mensaje de la tabla>"`. Usa **exactamente** los mensajes de la tabla. Total: **12 commits**.
4. **Formato de los mensajes** (ya definido en la tabla): `tipo: descripción corta en minúsculas`, máximo 72 caracteres, una sola línea, sin cuerpo. Tipos permitidos: `feat`, `fix`, `test`, `docs`, `refactor`, `chore`. **Prohibido** agregar `Co-Authored-By` o mencionar herramientas de IA en los commits. Si un commit falla (por ejemplo por un hook), corrige el problema y vuelve a hacer el commit; no uses `--no-verify` ni `--amend` sobre commits ya hechos.
5. **Antes de abrir el Pull Request** deben pasar (sin errores): `cd frontend && npm run lint && npm test && npm run build`. Comprueba también que `git status` esté limpio y que `git log --oneline` muestre los 12 commits del plan.
6. **Sube la rama y abre UN solo Pull Request hacia `develop`.** Las Issues de este sprint tienen el código `[F1]`, `[F2]`… en el título; el comando siguiente arma una línea `Closes #<número>` por cada una para que se cierren solas al fusionar:
   ```bash
   git push -u origin feature/sprint-3-frontend-diseno
   CIERRES=$(gh issue list --repo AdrianMora8/asistente-ia-usabilidad-hci --state open --limit 100 --json number,title --jq '.[] | select(.title | startswith("[F")) | "Closes #\(.number)"')
   CUERPO=$(printf 'Implementa el Sprint 3 (tareas F1 a F6).\n\n%s\n' "$CIERRES")
   gh pr create --base develop --title "feat: sprint 3 - frontend y prototipos mid-fi y hi-fi" --body "$CUERPO"
   ```
   Si no tienes `gh`, abre el Pull Request desde la web de GitHub (base: `develop`, compare: `feature/sprint-3-frontend-diseno`) y en la descripción escribe una línea `Closes #<número>` por cada Issue `[F1]`–`[F6]` (búscalas en https://github.com/AdrianMora8/asistente-ia-usabilidad-hci/issues). Debe haber **6** líneas `Closes`; si el comando no muestra ninguna, avisa a Adrián.
7. **No hagas merge.** Adrián revisa el Pull Request y lo fusiona; al fusionar, las Issues del sprint se cierran solas y pasan a Done en el tablero (https://github.com/users/AdrianMora8/projects/1). Avísale por WhatsApp que el PR está listo.
8. Al empezar el sprint, si puedes, mueve sus tarjetas a **In Progress** en el tablero (opcional).
9. **Nunca subas**: `.env`, API keys, `node_modules`, `dist`. El `.gitignore` de la raíz ya los ignora; verifica con `git status` antes de cada commit.
10. **No crees ningún `README.md`** ni archivos que no estén en este documento.
11. Si hay conflicto en `package-lock.json`: acepta la versión de `develop` y ejecuta `npm install` de nuevo.

### 4.1 Plan de commits (12 en total)

Cada fila es un commit. Hazlo cuando termines esa parte de la tarea indicada.

| # | Tarea | Archivos que entran | Mensaje exacto |
|---|---|---|---|
| 1 | [F1] | `frontend/` completo (lo generado por Vite y lo configurado en F1). Comando: `git add frontend/` | `chore: crear proyecto vite react en frontend` |
| 2 | [F2] | `frontend/src/types/contrato.ts`, `frontend/src/lib/etiquetas.ts`, `frontend/src/lib/validacion.ts`, `frontend/src/lib/campo.ts` | `feat: agregar tipos, etiquetas y validacion` |
| 3 | [F2] | `frontend/src/state/sesion.ts`, `frontend/src/state/contexto.ts`, `frontend/src/state/SesionContext.tsx`, `frontend/src/state/useSesion.ts`, `frontend/src/services/api.ts` | `feat: agregar estado de la sesion y cliente de la api` |
| 4 | [F2] | `frontend/src/styles/tokens.css`, `frontend/src/styles/global.css`, `frontend/src/components/ui.tsx` | `feat: agregar estilos base y componentes de interfaz` |
| 5 | [F3] | `frontend/src/features/configuracion/WizardConfiguracion.tsx` | `feat: agregar wizard de configuracion` |
| 6 | [F3] | `frontend/src/features/ejecucion/ListaObservaciones.tsx`, `frontend/src/features/ejecucion/FormularioObservacion.tsx` | `feat: agregar lista y formulario de observaciones` |
| 7 | [F3] | `frontend/src/features/ejecucion/DetalleObservacion.tsx`, `frontend/src/features/ejecucion/BloqueAnalisis.tsx`, `frontend/src/features/ejecucion/EditorAnalisis.tsx` | `feat: agregar detalle de observacion y edicion del analisis` |
| 8 | [F3] | `frontend/src/features/ejecucion/Ejecucion.tsx`, `frontend/src/features/export/ExportPanel.tsx`, `frontend/src/App.tsx`, `frontend/src/main.tsx` y los archivos que borraste de Vite. Comando: `git add -A frontend/src frontend/public` | `feat: conectar las pantallas y agregar panel de exportacion provisional` |
| 9 | [F4] | `frontend/src/lib/validacion.test.ts`, `frontend/src/state/sesion.test.ts`, `frontend/src/test/flujo.test.tsx` | `test: agregar pruebas de validacion, estado y flujos de interfaz` |
| 10 | [F5] | `docs/img/midfi-*.png` y `docs/img/hifi-*.png` (8 imágenes) | `docs: agregar capturas mid-fi y hi-fi` |
| 11 | [F5] | `docs/diseno-fidelidades.md` | `docs: agregar documento de prototipos mid-fi y hi-fi` |
| 12 | [F6] | `docs/sprints-finales/evidencias-sprint-3.md` | `docs: registrar verificacion del frontend con el backend` |

## 5. Contrato de la API (NO MODIFICAR)

Este sprint **consume** el endpoint; lo construye el Sprint 2. Mientras el backend no esté listo, el frontend funciona igual con los datos de ejemplo (botón "Cargar ejemplo") y muestra un mensaje de error claro al analizar.

### Endpoint

`POST http://localhost:3000/ai/analizar-observacion` — `Content-Type: application/json`

### Request

```json
{
  "participanteId": "P1",
  "perfilParticipante": "Estudiante 3er nivel",
  "tareaId": "T2",
  "tareaDescripcion": "Encontrar la tarjeta de asistencia",
  "resultado": "con_ayuda",
  "tiempoSegundos": 35,
  "numeroErrores": 2,
  "comentario": "No encontró asistencia a primera vista",
  "problemaDetectado": "Jerarquía visual débil"
}
```

| Campo | Tipo | Obligatorio | Regla |
|---|---|---|---|
| `participanteId` | string | sí | 1 a 20 caracteres |
| `perfilParticipante` | string | no | máximo 100 |
| `tareaId` | string | sí | 1 a 20 caracteres |
| `tareaDescripcion` | string | no | máximo 300 |
| `resultado` | string | sí | uno de: `si`, `con_ayuda`, `no` |
| `tiempoSegundos` | entero | sí | de 0 a 3600 |
| `numeroErrores` | entero | sí | de 0 a 100 |
| `comentario` | string | sí | 3 a 1000 caracteres |
| `problemaDetectado` | string | no | máximo 300 |

### Response 200

```json
{
  "origen": "gemini",
  "historiaUsuario": "Como estudiante, quiero ver mi asistencia en un lugar destacado, para consultarla sin buscar.",
  "criteriosAceptacion": [
    "La tarjeta de asistencia es visible sin hacer scroll",
    "La tarjeta usa un color de alerta cuando la asistencia es baja"
  ],
  "severidad": "media",
  "prioridad": "media",
  "recomendacion": "Subir la tarjeta de asistencia y aumentar su jerarquía visual."
}
```

| Campo | Valores |
|---|---|
| `origen` | `gemini` (respondió la IA) o `mock` (respuesta simulada) |
| `historiaUsuario` | texto con formato "Como ..., quiero ..., para ..." |
| `criteriosAceptacion` | lista de 1 a 5 textos |
| `severidad`, `prioridad` | `alta`, `media` o `baja` |
| `recomendacion` | texto |

### Errores

- Datos inválidos: **HTTP 400** con el formato estándar de NestJS (`{"message": [...], "error": "Bad Request", "statusCode": 400}`).
- Si Gemini falla (error de red, HTTP 500, respuesta vacía, JSON malformado, sin key): **HTTP 200** con `origen: "mock"`. Nunca se devuelve 500 por culpa de Gemini.

### Otro endpoint

`GET http://localhost:3000/health` → `{"status":"ok"}`


## 6. Tareas

Las tareas se identifican con el código `[F#]` (cada una tiene una Issue con ese código en el título, en el tablero). Haz las tareas **en orden**, todas en la misma rama del sprint, con los commits de la sección 4.1. **No abras Pull Requests por tarea**: el Pull Request es uno solo, al final (sección 4). Todos los comandos se ejecutan desde la raíz del repositorio salvo que se indique otra cosa.

### [F1] Crear el proyecto Vite + React y configurar pruebas

Commits: al terminar esta tarea haz los que le corresponden en la sección 4.1.

```bash
cd frontend
npm create vite@9.2.1 web-temp -- --template react-ts --no-interactive
shopt -s dotglob
mv web-temp/* .
rmdir web-temp
shopt -u dotglob
sed -i 's/web-temp/frontend/g' package.json
rm -f README.md
npm install
npm install --save-exact html2pdf.js@0.14.0
npm install --save-dev --save-exact vitest@5.0.2 jsdom@30.1.1 @testing-library/react@16.3.3 @testing-library/jest-dom@7.0.1 @testing-library/user-event@14.6.7
npm pkg set scripts.test="vitest run"
sed -i 's#"types": \["vite/client"\]#"types": ["vite/client", "vitest/globals"]#' tsconfig.app.json
mkdir -p src/test
```

Es importante usar exactamente `create-vite@9.2.1` y las versiones indicadas. Si `create-vite` crea un `frontend/.gitignore` propio, déjalo.

Ahora crea o reemplaza estos 4 archivos con el contenido exacto:


**Archivo `frontend/vite.config.ts`**

```ts
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

export default defineConfig({
  plugins: [react()],
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: './src/test/setup.ts',
    css: false,
  },
})
```

**Archivo `frontend/src/test/setup.ts`**

```ts
import '@testing-library/jest-dom/vitest'
```

**Archivo `frontend/index.html`**

```html
<!doctype html>
<html lang="es">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Asistente IA para Pruebas de Usabilidad</title>
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link
      rel="stylesheet"
      href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap"
    />
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
```

**Archivo `frontend/.env.example`**

```
VITE_API_URL=http://localhost:3000
```

Comprobación: `npm run build` termina sin errores. Si no existe `frontend/.gitkeep` déjalo así; si existe, puedes borrarlo. Haz los commits de esta tarea según la sección 4.1.

### [F2] Base: tipos, validación, estado, API, estilos y componentes base

Commits: al terminar esta tarea haz los que le corresponden en la sección 4.1.

Crea estos 12 archivos con el contenido exacto. No modifiques nada más en esta tarea.


**Archivo `frontend/src/types/contrato.ts`**

```ts
export type Resultado = 'si' | 'con_ayuda' | 'no'
export type Nivel = 'alta' | 'media' | 'baja'
export type Origen = 'gemini' | 'mock'

export interface AnalizarObservacionRequest {
  participanteId: string
  perfilParticipante?: string
  tareaId: string
  tareaDescripcion?: string
  resultado: Resultado
  tiempoSegundos: number
  numeroErrores: number
  comentario: string
  problemaDetectado?: string
}

export interface AnalisisIA {
  origen: Origen
  historiaUsuario: string
  criteriosAceptacion: string[]
  severidad: Nivel
  prioridad: Nivel
  recomendacion: string
}

export interface AnalisisEditable {
  historiaUsuario: string
  criteriosAceptacion: string[]
  severidad: Nivel
  prioridad: Nivel
  recomendacion: string
}

export interface Proyecto {
  nombre: string
  productOwner: string
  scrumMaster: string
  fechaInicio: string
}

export interface Participante {
  id: string
  perfil: string
}

export interface Tarea {
  id: string
  descripcion: string
}

export type EstadoObservacion = 'capturada' | 'cargando' | 'sugerida' | 'editada' | 'error'

export interface Observacion {
  id: string
  participanteId: string
  tareaId: string
  resultado: Resultado
  tiempoSegundos: number
  numeroErrores: number
  comentario: string
  problemaDetectado?: string
  estado: EstadoObservacion
  analisis?: AnalisisIA
  analisisEditado?: AnalisisEditable
  modificado: boolean
  errorMensaje?: string
  creadaEn: string
}

export interface Sesion {
  proyecto: Proyecto
  participantes: Participante[]
  tareas: Tarea[]
  observaciones: Observacion[]
}
```

**Archivo `frontend/src/lib/etiquetas.ts`**

```ts
import type { Nivel, Resultado } from '../types/contrato'

export const ETIQUETA_RESULTADO: Record<Resultado, string> = {
  si: 'Sí',
  con_ayuda: 'Con ayuda',
  no: 'No',
}

export const ETIQUETA_NIVEL: Record<Nivel, string> = {
  alta: 'Alta',
  media: 'Media',
  baja: 'Baja',
}

export const ICONO_RESULTADO: Record<Resultado, string> = {
  si: '✓',
  con_ayuda: '!',
  no: '✕',
}
```

**Archivo `frontend/src/lib/validacion.ts`**

```ts
import type { Participante, Proyecto, Resultado, Tarea } from '../types/contrato'

export type Errores<K extends string = string> = Partial<Record<K, string>>

export function hayErrores(errores: object): boolean {
  return Object.keys(errores).length > 0
}

export function validarProyecto(p: Proyecto): Errores<keyof Proyecto> {
  const errores: Errores<keyof Proyecto> = {}
  const nombre = p.nombre.trim()
  if (nombre.length < 3 || nombre.length > 80) {
    errores.nombre = 'Escribe el nombre del proyecto (entre 3 y 80 caracteres).'
  }
  if (!p.productOwner.trim()) errores.productOwner = 'Escribe el nombre del Product Owner.'
  if (!p.scrumMaster.trim()) errores.scrumMaster = 'Escribe el nombre del Scrum Master.'
  if (!p.fechaInicio) errores.fechaInicio = 'Selecciona la fecha de inicio.'
  return errores
}

export interface ErroresLista {
  general?: string
  porId: Record<string, string>
}

export function validarParticipantes(lista: Participante[]): ErroresLista {
  const porId: Record<string, string> = {}
  if (lista.length === 0) return { general: 'Agrega al menos un participante.', porId }
  for (const p of lista) {
    if (!p.perfil.trim()) porId[p.id] = 'Describe el perfil del participante.'
  }
  return { porId }
}

export function validarTareas(lista: Tarea[]): ErroresLista {
  const porId: Record<string, string> = {}
  if (lista.length === 0) return { general: 'Agrega al menos una tarea.', porId }
  for (const t of lista) {
    const largo = t.descripcion.trim().length
    if (largo < 5 || largo > 200) porId[t.id] = 'Describe la tarea (entre 5 y 200 caracteres).'
  }
  return { porId }
}

export interface FormularioObservacion {
  participanteId: string
  tareaId: string
  resultado: Resultado | ''
  tiempoSegundos: string
  numeroErrores: string
  comentario: string
  problemaDetectado: string
}

function enteroEnRango(texto: string, min: number, max: number): boolean {
  if (!/^\d+$/.test(texto.trim())) return false
  const n = Number(texto)
  return n >= min && n <= max
}

export function validarObservacion(f: FormularioObservacion): Errores<keyof FormularioObservacion> {
  const errores: Errores<keyof FormularioObservacion> = {}
  if (!f.participanteId) errores.participanteId = 'Selecciona un participante.'
  if (!f.tareaId) errores.tareaId = 'Selecciona una tarea.'
  if (!f.resultado) errores.resultado = 'Selecciona el resultado.'
  if (!enteroEnRango(f.tiempoSegundos, 0, 3600)) {
    errores.tiempoSegundos = 'Ingresa el tiempo en segundos (0 a 3600).'
  }
  if (!enteroEnRango(f.numeroErrores, 0, 100)) {
    errores.numeroErrores = 'Ingresa el número de errores (0 a 100).'
  }
  const comentario = f.comentario.trim()
  if (comentario.length < 3 || comentario.length > 1000) {
    errores.comentario = 'Escribe un comentario de al menos 3 caracteres.'
  }
  return errores
}
```

**Archivo `frontend/src/lib/campo.ts`**

```ts
export function propsCampo(id: string, error?: string) {
  return {
    id,
    'aria-invalid': error ? true : undefined,
    'aria-describedby': error ? `${id}-error` : undefined,
  }
}
```

**Archivo `frontend/src/state/sesion.ts`**

```ts
import type {
  AnalisisEditable,
  AnalisisIA,
  Observacion,
  Proyecto,
  Sesion,
} from '../types/contrato'

export type Fase = 'configuracion' | 'ejecucion'
export type Paso = 1 | 2 | 3

export interface Estado {
  fase: Fase
  paso: Paso
  sesion: Sesion
  seleccionId: string | null
}

export type Accion =
  | { tipo: 'IR_A_PASO'; paso: Paso }
  | { tipo: 'IR_A_FASE'; fase: Fase }
  | { tipo: 'ACTUALIZAR_PROYECTO'; cambios: Partial<Proyecto> }
  | { tipo: 'AGREGAR_PARTICIPANTE' }
  | { tipo: 'ACTUALIZAR_PARTICIPANTE'; id: string; perfil: string }
  | { tipo: 'ELIMINAR_PARTICIPANTE'; id: string }
  | { tipo: 'AGREGAR_TAREA' }
  | { tipo: 'ACTUALIZAR_TAREA'; id: string; descripcion: string }
  | { tipo: 'ELIMINAR_TAREA'; id: string }
  | { tipo: 'AGREGAR_OBSERVACION'; observacion: Observacion }
  | { tipo: 'SELECCIONAR'; id: string | null }
  | { tipo: 'ANALISIS_INICIO'; id: string }
  | { tipo: 'ANALISIS_OK'; id: string; analisis: AnalisisIA }
  | { tipo: 'ANALISIS_ERROR'; id: string; mensaje: string }
  | { tipo: 'ACEPTAR'; id: string }
  | { tipo: 'GUARDAR_EDICION'; id: string; edicion: AnalisisEditable }
  | { tipo: 'CARGAR_EJEMPLO' }
  | { tipo: 'REINICIAR' }

export const CLAVE_ALMACENAMIENTO = 'usabilidad.sesion.v1'

export function sesionVacia(): Sesion {
  return {
    proyecto: { nombre: '', productOwner: '', scrumMaster: '', fechaInicio: '' },
    participantes: [],
    tareas: [],
    observaciones: [],
  }
}

export function estadoVacio(): Estado {
  return { fase: 'configuracion', paso: 1, sesion: sesionVacia(), seleccionId: null }
}

export function siguienteId(prefijo: string, ids: string[]): string {
  const numeros = ids
    .filter((id) => id.startsWith(prefijo))
    .map((id) => Number(id.slice(prefijo.length)))
    .filter((n) => Number.isInteger(n))
  return `${prefijo}${numeros.length ? Math.max(...numeros) + 1 : 1}`
}

export function copiarEditable(a: AnalisisIA | AnalisisEditable): AnalisisEditable {
  return {
    historiaUsuario: a.historiaUsuario,
    criteriosAceptacion: [...a.criteriosAceptacion],
    severidad: a.severidad,
    prioridad: a.prioridad,
    recomendacion: a.recomendacion,
  }
}

export function esModificado(original: AnalisisIA | undefined, edicion: AnalisisEditable): boolean {
  if (!original) return true
  return (
    original.historiaUsuario !== edicion.historiaUsuario ||
    original.severidad !== edicion.severidad ||
    original.prioridad !== edicion.prioridad ||
    original.recomendacion !== edicion.recomendacion ||
    original.criteriosAceptacion.length !== edicion.criteriosAceptacion.length ||
    original.criteriosAceptacion.some((c, i) => c !== edicion.criteriosAceptacion[i])
  )
}

function actualizarObservacion(
  estado: Estado,
  id: string,
  cambiar: (o: Observacion) => Observacion,
): Estado {
  return {
    ...estado,
    sesion: {
      ...estado.sesion,
      observaciones: estado.sesion.observaciones.map((o) => (o.id === id ? cambiar(o) : o)),
    },
  }
}

export function reducer(estado: Estado, accion: Accion): Estado {
  switch (accion.tipo) {
    case 'IR_A_PASO':
      return { ...estado, paso: accion.paso }
    case 'IR_A_FASE':
      return { ...estado, fase: accion.fase }
    case 'ACTUALIZAR_PROYECTO':
      return {
        ...estado,
        sesion: { ...estado.sesion, proyecto: { ...estado.sesion.proyecto, ...accion.cambios } },
      }
    case 'AGREGAR_PARTICIPANTE': {
      const id = siguienteId('P', estado.sesion.participantes.map((p) => p.id))
      return {
        ...estado,
        sesion: {
          ...estado.sesion,
          participantes: [...estado.sesion.participantes, { id, perfil: '' }],
        },
      }
    }
    case 'ACTUALIZAR_PARTICIPANTE':
      return {
        ...estado,
        sesion: {
          ...estado.sesion,
          participantes: estado.sesion.participantes.map((p) =>
            p.id === accion.id ? { ...p, perfil: accion.perfil } : p,
          ),
        },
      }
    case 'ELIMINAR_PARTICIPANTE':
      return {
        ...estado,
        sesion: {
          ...estado.sesion,
          participantes: estado.sesion.participantes.filter((p) => p.id !== accion.id),
        },
      }
    case 'AGREGAR_TAREA': {
      const id = siguienteId('T', estado.sesion.tareas.map((t) => t.id))
      return {
        ...estado,
        sesion: { ...estado.sesion, tareas: [...estado.sesion.tareas, { id, descripcion: '' }] },
      }
    }
    case 'ACTUALIZAR_TAREA':
      return {
        ...estado,
        sesion: {
          ...estado.sesion,
          tareas: estado.sesion.tareas.map((t) =>
            t.id === accion.id ? { ...t, descripcion: accion.descripcion } : t,
          ),
        },
      }
    case 'ELIMINAR_TAREA':
      return {
        ...estado,
        sesion: {
          ...estado.sesion,
          tareas: estado.sesion.tareas.filter((t) => t.id !== accion.id),
        },
      }
    case 'AGREGAR_OBSERVACION':
      return {
        ...estado,
        seleccionId: accion.observacion.id,
        sesion: {
          ...estado.sesion,
          observaciones: [...estado.sesion.observaciones, accion.observacion],
        },
      }
    case 'SELECCIONAR':
      return { ...estado, seleccionId: accion.id }
    case 'ANALISIS_INICIO':
      return actualizarObservacion(estado, accion.id, (o) => ({
        ...o,
        estado: 'cargando',
        errorMensaje: undefined,
      }))
    case 'ANALISIS_OK':
      return actualizarObservacion(estado, accion.id, (o) => ({
        ...o,
        estado: 'sugerida',
        analisis: accion.analisis,
        analisisEditado: copiarEditable(accion.analisis),
        modificado: false,
        errorMensaje: undefined,
      }))
    case 'ANALISIS_ERROR':
      return actualizarObservacion(estado, accion.id, (o) => ({
        ...o,
        estado: 'error',
        errorMensaje: accion.mensaje,
      }))
    case 'ACEPTAR':
      return actualizarObservacion(estado, accion.id, (o) => ({
        ...o,
        estado: 'editada',
        analisisEditado: o.analisisEditado ?? (o.analisis ? copiarEditable(o.analisis) : undefined),
      }))
    case 'GUARDAR_EDICION':
      return actualizarObservacion(estado, accion.id, (o) => ({
        ...o,
        estado: 'editada',
        analisisEditado: copiarEditable(accion.edicion),
        modificado: esModificado(o.analisis, accion.edicion),
      }))
    case 'CARGAR_EJEMPLO':
      return { fase: 'ejecucion', paso: 3, sesion: crearEjemplo(), seleccionId: null }
    case 'REINICIAR':
      return estadoVacio()
  }
}

export function crearEjemplo(): Sesion {
  const creadaEn = '2026-09-26T10:00:00.000Z'
  return {
    proyecto: {
      nombre: 'Dashboard Estudiantil UTA',
      productOwner: 'Adrián Mora',
      scrumMaster: 'Equipo HCI',
      fechaInicio: '2026-09-26',
    },
    participantes: [
      { id: 'P1', perfil: 'Estudiante 3er nivel' },
      { id: 'P2', perfil: 'Estudiante 5to nivel' },
      { id: 'P3', perfil: 'Docente' },
    ],
    tareas: [
      { id: 'T1', descripcion: 'Encontrar el promedio de notas del semestre' },
      { id: 'T2', descripcion: 'Consultar el porcentaje de asistencia' },
      { id: 'T3', descripcion: 'Ver las tareas pendientes' },
    ],
    observaciones: [
      {
        id: 'obs-ejemplo-1',
        participanteId: 'P1',
        tareaId: 'T1',
        resultado: 'si',
        tiempoSegundos: 12,
        numeroErrores: 1,
        comentario: 'Dudó entre "Notas" y "Rendimiento" antes de entrar.',
        problemaDetectado: 'El nombre del menú no es claro',
        estado: 'capturada',
        modificado: false,
        creadaEn,
      },
      {
        id: 'obs-ejemplo-2',
        participanteId: 'P1',
        tareaId: 'T2',
        resultado: 'con_ayuda',
        tiempoSegundos: 35,
        numeroErrores: 2,
        comentario: 'No encontró la asistencia a primera vista.',
        problemaDetectado: 'Jerarquía visual débil',
        estado: 'capturada',
        modificado: false,
        creadaEn,
      },
      {
        id: 'obs-ejemplo-3',
        participanteId: 'P2',
        tareaId: 'T1',
        resultado: 'no',
        tiempoSegundos: 60,
        numeroErrores: 3,
        comentario: 'No vio el botón para descargar el reporte.',
        estado: 'capturada',
        modificado: false,
        creadaEn,
      },
    ],
  }
}

const ANALISIS_EJEMPLO_2: AnalisisIA = {
  origen: 'gemini',
  historiaUsuario:
    'Como estudiante, quiero ver mi porcentaje de asistencia en un lugar destacado, para consultarlo sin buscar.',
  criteriosAceptacion: [
    'La tarjeta de asistencia es visible sin hacer scroll',
    'La tarjeta usa un color de alerta cuando la asistencia es menor al 80 %',
  ],
  severidad: 'media',
  prioridad: 'media',
  recomendacion: 'Subir la tarjeta de asistencia y aumentar su jerarquía visual.',
}

const ANALISIS_EJEMPLO_1: AnalisisIA = {
  origen: 'gemini',
  historiaUsuario:
    'Como estudiante, quiero un menú con un nombre claro, para encontrar mis calificaciones.',
  criteriosAceptacion: ['El menú describe su contenido', 'Los usuarios lo encuentran al primer intento'],
  severidad: 'media',
  prioridad: 'media',
  recomendacion: 'Renombrar el menú ambiguo.',
}

const ANALISIS_EJEMPLO_3: AnalisisIA = {
  origen: 'mock',
  historiaUsuario:
    'Como usuario, quiero encontrar el botón de descarga del reporte fácilmente, para obtener mi información sin ayuda.',
  criteriosAceptacion: [
    'El botón de descarga es visible sin hacer scroll',
    'El botón usa un contraste de color suficiente frente al fondo',
  ],
  severidad: 'alta',
  prioridad: 'alta',
  recomendacion: 'Aumentar la jerarquía visual del botón de descarga y ubicarlo en una zona predecible.',
}

export function estadoDemo(nombre: string): Estado | null {
  const base: Estado = { fase: 'ejecucion', paso: 3, sesion: crearEjemplo(), seleccionId: null }
  const [o1, o2, o3] = base.sesion.observaciones
  switch (nombre) {
    case 'config':
      return { ...base, fase: 'configuracion', paso: 1 }
    case 'participantes':
      return { ...base, fase: 'configuracion', paso: 2 }
    case 'obs':
      return { ...base, seleccionId: null }
    case 'ia':
      return {
        ...base,
        seleccionId: o2.id,
        sesion: {
          ...base.sesion,
          observaciones: [
            o1,
            {
              ...o2,
              estado: 'sugerida',
              analisis: ANALISIS_EJEMPLO_2,
              analisisEditado: copiarEditable(ANALISIS_EJEMPLO_2),
            },
            o3,
          ],
        },
      }
    case 'cargando':
      return {
        ...base,
        seleccionId: o2.id,
        sesion: { ...base.sesion, observaciones: [o1, { ...o2, estado: 'cargando' }, o3] },
      }
    case 'editada': {
      const editado: AnalisisEditable = {
        historiaUsuario:
          'Como estudiante, quiero un menú llamado "Notas", para encontrar mis calificaciones al primer intento.',
        criteriosAceptacion: [
          'El menú se llama "Notas"',
          'El 90 % de los usuarios lo encuentra al primer intento',
        ],
        severidad: 'alta',
        prioridad: 'alta',
        recomendacion: 'Renombrar el menú "Rendimiento" a "Notas".',
      }
      return {
        ...base,
        seleccionId: o1.id,
        sesion: {
          ...base.sesion,
          observaciones: [
            {
              ...o1,
              estado: 'editada',
              analisis: ANALISIS_EJEMPLO_1,
              analisisEditado: editado,
              modificado: true,
            },
            {
              ...o2,
              estado: 'sugerida',
              analisis: ANALISIS_EJEMPLO_2,
              analisisEditado: copiarEditable(ANALISIS_EJEMPLO_2),
            },
            o3,
          ],
        },
      }
    }
    case 'refinadas': {
      const editado1: AnalisisEditable = {
        historiaUsuario:
          'Como estudiante, quiero un menú llamado "Notas", para encontrar mis calificaciones al primer intento.',
        criteriosAceptacion: [
          'El menú se llama "Notas"',
          'El 90 % de los usuarios lo encuentra al primer intento',
        ],
        severidad: 'alta',
        prioridad: 'alta',
        recomendacion: 'Renombrar el menú "Rendimiento" a "Notas".',
      }
      return {
        ...base,
        seleccionId: o1.id,
        sesion: {
          ...base.sesion,
          observaciones: [
            { ...o1, estado: 'editada', analisis: ANALISIS_EJEMPLO_1, analisisEditado: editado1, modificado: true },
            {
              ...o2,
              estado: 'editada',
              analisis: ANALISIS_EJEMPLO_2,
              analisisEditado: copiarEditable(ANALISIS_EJEMPLO_2),
              modificado: false,
            },
            {
              ...o3,
              estado: 'editada',
              analisis: ANALISIS_EJEMPLO_3,
              analisisEditado: copiarEditable(ANALISIS_EJEMPLO_3),
              modificado: false,
            },
          ],
        },
      }
    }
    default:
      return null
  }
}

export function cargarGuardado(): Estado | null {
  try {
    const crudo = localStorage.getItem(CLAVE_ALMACENAMIENTO)
    if (!crudo) return null
    const valor = JSON.parse(crudo) as Partial<Estado>
    const valido =
      (valor.fase === 'configuracion' || valor.fase === 'ejecucion') &&
      [1, 2, 3].includes(valor.paso as number) &&
      Array.isArray(valor.sesion?.observaciones) &&
      Array.isArray(valor.sesion?.participantes) &&
      Array.isArray(valor.sesion?.tareas) &&
      typeof valor.sesion?.proyecto?.nombre === 'string'
    return valido ? (valor as Estado) : null
  } catch {
    return null
  }
}

export function guardarEstado(estado: Estado): void {
  try {
    localStorage.setItem(CLAVE_ALMACENAMIENTO, JSON.stringify(estado))
  } catch {
    // almacenamiento no disponible: la sesión sigue funcionando en memoria
  }
}

export function estadoInicial(busqueda: string): { estado: Estado; demo: boolean } {
  const demo = new URLSearchParams(busqueda).get('demo')
  if (demo) {
    const estadoDemoCargado = estadoDemo(demo)
    if (estadoDemoCargado) return { estado: estadoDemoCargado, demo: true }
  }
  return { estado: cargarGuardado() ?? estadoVacio(), demo: false }
}
```

**Archivo `frontend/src/state/contexto.ts`**

```ts
import { createContext } from 'react'
import type { Dispatch } from 'react'
import type { Accion, Estado } from './sesion'

export interface ValorSesion {
  estado: Estado
  dispatch: Dispatch<Accion>
}

export const Contexto = createContext<ValorSesion | null>(null)
```

**Archivo `frontend/src/state/SesionContext.tsx`**

```tsx
import { useEffect, useReducer } from 'react'
import type { ReactNode } from 'react'
import { guardarEstado, reducer } from './sesion'
import type { Estado } from './sesion'
import { Contexto } from './contexto'

interface Props {
  inicial: Estado
  persistir?: boolean
  children: ReactNode
}

export function SesionProvider({ inicial, persistir = true, children }: Props) {
  const [estado, dispatch] = useReducer(reducer, inicial)

  useEffect(() => {
    if (persistir) guardarEstado(estado)
  }, [estado, persistir])

  return <Contexto.Provider value={{ estado, dispatch }}>{children}</Contexto.Provider>
}
```

**Archivo `frontend/src/state/useSesion.ts`**

```ts
import { useContext } from 'react'
import { Contexto } from './contexto'
import type { ValorSesion } from './contexto'

export function useSesion(): ValorSesion {
  const valor = useContext(Contexto)
  if (!valor) throw new Error('useSesion debe usarse dentro de SesionProvider')
  return valor
}
```

**Archivo `frontend/src/services/api.ts`**

```ts
import type {
  AnalisisIA,
  AnalizarObservacionRequest,
  Observacion,
  Participante,
  Tarea,
} from '../types/contrato'

const URL_BASE = (import.meta.env.VITE_API_URL as string | undefined) ?? 'http://localhost:3000'

export class ErrorApi extends Error {}

export function construirRequest(
  obs: Observacion,
  participantes: Participante[],
  tareas: Tarea[],
): AnalizarObservacionRequest {
  const participante = participantes.find((p) => p.id === obs.participanteId)
  const tarea = tareas.find((t) => t.id === obs.tareaId)
  return {
    participanteId: obs.participanteId,
    perfilParticipante: participante?.perfil || undefined,
    tareaId: obs.tareaId,
    tareaDescripcion: tarea?.descripcion || undefined,
    resultado: obs.resultado,
    tiempoSegundos: obs.tiempoSegundos,
    numeroErrores: obs.numeroErrores,
    comentario: obs.comentario,
    problemaDetectado: obs.problemaDetectado || undefined,
  }
}

export async function analizarObservacion(req: AnalizarObservacionRequest): Promise<AnalisisIA> {
  let respuesta: Response
  try {
    respuesta = await fetch(`${URL_BASE}/ai/analizar-observacion`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(req),
    })
  } catch {
    throw new ErrorApi(
      'No se pudo conectar con el asistente. Revisa que el backend esté encendido e inténtalo de nuevo.',
    )
  }
  if (!respuesta.ok) {
    throw new ErrorApi(
      respuesta.status === 400
        ? 'La observación tiene datos inválidos. Revisa los campos e inténtalo de nuevo.'
        : `El asistente respondió con un error (${respuesta.status}). Inténtalo de nuevo.`,
    )
  }
  return (await respuesta.json()) as AnalisisIA
}
```

**Archivo `frontend/src/components/ui.tsx`**

```tsx
import type { ButtonHTMLAttributes, ReactNode } from 'react'
import type { Nivel } from '../types/contrato'
import { ETIQUETA_NIVEL } from '../lib/etiquetas'

type Variante = 'primario' | 'secundario' | 'ia'

interface PropsBoton extends ButtonHTMLAttributes<HTMLButtonElement> {
  variante?: Variante
}

export function Boton({ variante = 'secundario', className = '', ...resto }: PropsBoton) {
  return <button type="button" className={`btn btn--${variante} ${className}`.trim()} {...resto} />
}

interface PropsCampo {
  id: string
  etiqueta: string
  error?: string
  ayuda?: string
  children: ReactNode
}

export function Campo({ id, etiqueta, error, ayuda, children }: PropsCampo) {
  return (
    <div className={`campo${error ? ' campo--error' : ''}`}>
      <label htmlFor={id} className="campo__etiqueta">
        {etiqueta}
      </label>
      {children}
      {ayuda && !error ? <p className="campo__ayuda">{ayuda}</p> : null}
      {error ? (
        <p className="campo__error" id={`${id}-error`} role="alert">
          {error}
        </p>
      ) : null}
    </div>
  )
}

export function ChipNivel({ nivel, prefijo }: { nivel: Nivel; prefijo?: string }) {
  return (
    <span className={`chip chip--${nivel}`}>
      {prefijo ? `${prefijo}: ` : ''}
      {ETIQUETA_NIVEL[nivel]}
    </span>
  )
}

export function Spinner() {
  return <span className="spinner" aria-hidden="true" />
}
```

**Archivo `frontend/src/styles/tokens.css`**

```css
:root {
  --bg: #f5f6f8;
  --surface: #ffffff;
  --surface-2: #eef0f4;
  --text: #1b2130;
  --muted: #586174;
  --border: #d5dae3;

  --primary: #2b3a55;
  --primary-contrast: #ffffff;

  --ai: #5b3fd6;
  --ai-soft: #efebff;
  --ai-border: #8f7af0;

  --human: #0e7466;
  --human-soft: #e1f3f0;

  --danger: #b3261e;
  --danger-soft: #fbe9e7;
  --warning: #8a5a00;
  --warning-soft: #fff1d6;
  --success: #1b6e43;
  --success-soft: #e2f4ea;

  --focus: #1a56db;
  --radius: 8px;
  --sombra: 0 1px 2px rgba(27, 33, 48, 0.06), 0 2px 8px rgba(27, 33, 48, 0.05);

  --font: 'Inter', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
}

html.midfi {
  --bg: #f2f2f2;
  --surface: #ffffff;
  --surface-2: #e6e6e6;
  --text: #222222;
  --muted: #555555;
  --border: #b3b3b3;

  --primary: #333333;
  --ai: #333333;
  --ai-soft: #f4f4f4;
  --ai-border: #666666;
  --human: #333333;
  --human-soft: #ffffff;

  --danger: #444444;
  --danger-soft: #eeeeee;
  --warning: #444444;
  --warning-soft: #eeeeee;
  --success: #444444;
  --success-soft: #eeeeee;

  --sombra: none;
  --font: Arial, Helvetica, sans-serif;
}
```

**Archivo `frontend/src/styles/global.css`**

```css
*,
*::before,
*::after {
  box-sizing: border-box;
}

body {
  margin: 0;
  background: var(--bg);
  color: var(--text);
  font-family: var(--font);
  font-size: 15px;
  line-height: 1.5;
}

h1,
h2,
h3,
h4 {
  margin: 0;
  line-height: 1.25;
  text-wrap: balance;
}

h2 {
  font-size: 1.15rem;
}

p {
  margin: 0;
}

:focus-visible {
  outline: 3px solid var(--focus);
  outline-offset: 2px;
}

.app {
  max-width: 1120px;
  margin-inline: auto;
  padding: 24px 16px 64px;
  display: flex;
  flex-direction: column;
  gap: 24px;
}

/* Cabecera */
.cabecera {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.cabecera__marca h1 {
  font-size: 1.4rem;
  color: var(--primary);
}

.cabecera__marca p {
  color: var(--muted);
  font-size: 0.9rem;
}

.cabecera__acciones {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
}

.fases {
  display: flex;
  gap: 4px;
  padding: 4px;
  background: var(--surface-2);
  border-radius: 999px;
}

.fases__item {
  padding: 6px 14px;
  border-radius: 999px;
  font-size: 0.85rem;
  font-weight: 500;
  color: var(--muted);
}

.fases__item--activa {
  background: var(--primary);
  color: var(--primary-contrast);
}

/* Botones */
.btn {
  font: inherit;
  font-weight: 500;
  font-size: 0.9rem;
  padding: 8px 14px;
  border-radius: var(--radius);
  border: 1px solid var(--border);
  background: var(--surface);
  color: var(--text);
  cursor: pointer;
}

.btn:hover:not(:disabled) {
  border-color: var(--primary);
}

.btn:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

.btn--primario {
  background: var(--primary);
  border-color: var(--primary);
  color: var(--primary-contrast);
}

.btn--ia {
  background: var(--ai);
  border-color: var(--ai);
  color: #ffffff;
}

/* Tarjetas y rejillas */
.tarjeta {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius);
  box-shadow: var(--sombra);
  padding: 20px;
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.rejilla {
  display: grid;
  gap: 16px;
}

.rejilla--2 {
  grid-template-columns: 1fr;
}

@media (min-width: 640px) {
  .rejilla--2 {
    grid-template-columns: 1fr 1fr;
  }
}

.texto-suave {
  color: var(--muted);
  font-size: 0.9rem;
}

/* Campos */
.campo {
  display: flex;
  flex-direction: column;
  gap: 4px;
  min-width: 0;
}

.campo__etiqueta,
.grupo-radio legend,
.grupo-criterios legend {
  font-size: 0.85rem;
  font-weight: 600;
  color: var(--text);
}

input,
select,
textarea {
  font: inherit;
  width: 100%;
  padding: 8px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface);
  color: var(--text);
}

.campo--error input,
.campo--error select,
.campo--error textarea {
  border-color: var(--danger);
}

.campo__error {
  color: var(--danger);
  font-size: 0.85rem;
}

.campo__ayuda {
  color: var(--muted);
  font-size: 0.85rem;
}

fieldset {
  border: 0;
  padding: 0;
  margin: 0;
  min-width: 0;
}

.grupo-radio__opciones {
  display: flex;
  gap: 20px;
  margin-top: 6px;
  flex-wrap: wrap;
}

.radio {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 0.9rem;
}

.radio input {
  width: auto;
}

/* Wizard */
.wizard__cuerpo {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.wizard__pie {
  display: flex;
  justify-content: space-between;
  border-top: 1px solid var(--border);
  padding-top: 16px;
}

.pasos {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-wrap: wrap;
  gap: 8px 24px;
}

.pasos__item {
  display: flex;
  align-items: center;
  gap: 8px;
  color: var(--muted);
  font-size: 0.9rem;
}

.pasos__numero {
  width: 24px;
  height: 24px;
  border-radius: 50%;
  border: 1.5px solid var(--border);
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-size: 0.8rem;
  font-weight: 600;
}

.pasos__item--activo {
  color: var(--text);
  font-weight: 600;
}

.pasos__item--activo .pasos__numero {
  background: var(--primary);
  border-color: var(--primary);
  color: var(--primary-contrast);
}

.pasos__item--hecho .pasos__numero {
  border-color: var(--success);
  color: var(--success);
}

.lista-editable {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.fila-editable {
  display: flex;
  align-items: flex-end;
  gap: 10px;
}

.fila-editable > .campo,
.fila-editable > input {
  flex: 1;
}

.fila-editable__id {
  font-weight: 700;
  color: var(--primary);
  padding-bottom: 9px;
  min-width: 28px;
}

/* Ejecución */
.ejecucion {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.ejecucion__barra {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
}

.ejecucion__acciones {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
}

.ejecucion__rejilla {
  display: grid;
  gap: 16px;
  grid-template-columns: 1fr;
  align-items: start;
}

@media (min-width: 900px) {
  .ejecucion__rejilla {
    grid-template-columns: 340px 1fr;
  }
}

.lista-obs {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.obs {
  width: 100%;
  display: flex;
  align-items: center;
  gap: 10px;
  text-align: left;
  font: inherit;
  padding: 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface);
  cursor: pointer;
}

.obs--activa {
  border-color: var(--primary);
  background: var(--surface-2);
}

.obs__icono {
  width: 24px;
  height: 24px;
  border-radius: 50%;
  border: 1.5px solid var(--text);
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-size: 0.75rem;
  font-weight: 700;
  flex: none;
}

.obs__icono--si {
  color: var(--success);
  border-color: var(--success);
}

.obs__icono--con_ayuda {
  color: var(--warning);
  border-color: var(--warning);
}

.obs__icono--no {
  color: var(--danger);
  border-color: var(--danger);
}

.obs__cuerpo {
  display: flex;
  flex-direction: column;
  min-width: 0;
  flex: 1;
}

.obs__titulo {
  font-weight: 600;
  font-size: 0.9rem;
}

.obs__comentario {
  color: var(--muted);
  font-size: 0.8rem;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.obs__estado {
  font-size: 0.72rem;
  font-weight: 600;
  padding: 2px 8px;
  border-radius: 999px;
  background: var(--surface-2);
  color: var(--muted);
  flex: none;
}

.obs__estado--sugerida {
  background: var(--ai-soft);
  color: var(--ai);
}

.obs__estado--editada {
  background: var(--human-soft);
  color: var(--human);
}

.obs__estado--error {
  background: var(--danger-soft);
  color: var(--danger);
}

.resumen {
  margin: 0;
  display: grid;
  gap: 8px;
}

.resumen div {
  display: grid;
  grid-template-columns: 140px 1fr;
  gap: 12px;
}

.resumen dt {
  color: var(--muted);
  font-size: 0.85rem;
}

.resumen dd {
  margin: 0;
}

@media (max-width: 520px) {
  .resumen div {
    grid-template-columns: 1fr;
    gap: 0;
  }
}

.cargando {
  display: flex;
  align-items: center;
  gap: 10px;
  color: var(--ai);
  font-weight: 500;
}

.spinner {
  width: 18px;
  height: 18px;
  border-radius: 50%;
  border: 2px solid var(--ai-soft);
  border-top-color: var(--ai);
  animation: girar 0.9s linear infinite;
}

@keyframes girar {
  to {
    transform: rotate(360deg);
  }
}

@media (prefers-reduced-motion: reduce) {
  .spinner {
    animation: none;
  }
}

.alerta {
  background: var(--danger-soft);
  border: 1px solid var(--danger);
  color: var(--danger);
  border-radius: var(--radius);
  padding: 12px 14px;
  display: flex;
  flex-direction: column;
  gap: 10px;
  align-items: flex-start;
}

/* Bloques IA / humano */
.bloque {
  border-radius: var(--radius);
  padding: 16px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.bloque--ia {
  background: var(--ai-soft);
  border: 2px dashed var(--ai-border);
}

.bloque--humano,
.bloque--editor {
  background: var(--human-soft);
  border: 2px solid var(--human);
}

.bloque__cabecera {
  display: flex;
  align-items: center;
  gap: 8px;
}

.bloque__etiqueta {
  font-size: 0.72rem;
  font-weight: 700;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.bloque--ia .bloque__etiqueta {
  color: var(--ai);
}

.bloque--humano .bloque__etiqueta,
.bloque--editor .bloque__etiqueta {
  color: var(--human);
}

.bloque__historia {
  font-size: 1rem;
  font-weight: 500;
}

.bloque__subtitulo {
  font-size: 0.8rem;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.04em;
}

.bloque__criterios {
  margin: 0;
  padding-left: 20px;
}

.bloque__chips,
.bloque__acciones {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
}

.bloque__acciones {
  justify-content: flex-end;
}

.grupo-criterios {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

/* Chips */
.chip {
  display: inline-block;
  font-size: 0.75rem;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
  border: 1px solid var(--border);
  background: var(--surface);
}

.chip--alta {
  color: var(--danger);
  border-color: var(--danger);
  background: var(--danger-soft);
}

.chip--media {
  color: var(--warning);
  border-color: var(--warning);
  background: var(--warning-soft);
}

.chip--baja {
  color: var(--success);
  border-color: var(--success);
  background: var(--success-soft);
}

.chip--neutro {
  color: var(--muted);
}

/* Modal (usado por la exportación) */
.modal {
  position: fixed;
  inset: 0;
  background: rgba(27, 33, 48, 0.55);
  display: flex;
  align-items: flex-start;
  justify-content: center;
  padding: 24px 16px;
  overflow-y: auto;
  z-index: 10;
}

.modal__caja {
  background: var(--surface);
  border-radius: var(--radius);
  padding: 20px;
  width: min(960px, 100%);
  display: flex;
  flex-direction: column;
  gap: 16px;
}
```

Notas de diseño de estos archivos (para que la IA no "mejore" nada):

- `contrato.ts` es el contrato de tipos compartido con el Sprint 4. **No cambies nombres ni campos.**
- `sesion.ts` contiene el estado completo, los datos de ejemplo (botón "Cargar ejemplo") y los estados de demostración usados por las capturas y por las pruebas (`?demo=config`, `participantes`, `obs`, `ia`, `cargando`, `editada`, `refinadas`).
- `tokens.css` define la paleta semántica: neutros azul-grisáceos para la gestión, **violeta** para todo lo generado por IA, **verde azulado** para lo revisado por el investigador. Con `?fidelidad=media` la clase `midfi` la convierte en escala de grises.

Comprobación: `npm run build` termina sin errores. Haz los commits de esta tarea según la sección 4.1.

### [F3] Pantallas: wizard de configuración y módulo de ejecución

Commits: al terminar esta tarea haz los que le corresponden en la sección 4.1.

Primero elimina lo que trae Vite por defecto y ya no se usa:

```bash
cd frontend
rm -rf src/assets src/App.css src/index.css public/icons.svg
```

Crea o reemplaza estos 11 archivos con el contenido exacto:


**Archivo `frontend/src/main.tsx`**

```tsx
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './styles/tokens.css'
import './styles/global.css'
import App from './App'
import { SesionProvider } from './state/SesionContext'
import { estadoInicial } from './state/sesion'

const parametros = new URLSearchParams(window.location.search)
if (parametros.get('fidelidad') === 'media') {
  document.documentElement.classList.add('midfi')
}

const { estado, demo } = estadoInicial(window.location.search)

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <SesionProvider inicial={estado} persistir={!demo}>
      <App />
    </SesionProvider>
  </StrictMode>,
)
```

**Archivo `frontend/src/App.tsx`**

```tsx
import { useSesion } from './state/useSesion'
import { Boton } from './components/ui'
import { WizardConfiguracion } from './features/configuracion/WizardConfiguracion'
import { Ejecucion } from './features/ejecucion/Ejecucion'

export default function App() {
  const { estado, dispatch } = useSesion()

  return (
    <div className="app">
      <header className="cabecera">
        <div className="cabecera__marca">
          <h1>Asistente IA para Pruebas de Usabilidad</h1>
          <p>Convierte observaciones en historias de usuario listas para tu backlog</p>
        </div>
        <nav className="fases" aria-label="Fase del proyecto">
          <span className={`fases__item${estado.fase === 'configuracion' ? ' fases__item--activa' : ''}`}>
            1 Configuración
          </span>
          <span className={`fases__item${estado.fase === 'ejecucion' ? ' fases__item--activa' : ''}`}>
            2 Ejecución
          </span>
        </nav>
        <div className="cabecera__acciones">
          <Boton onClick={() => dispatch({ tipo: 'CARGAR_EJEMPLO' })}>Cargar ejemplo</Boton>
          <Boton
            onClick={() => {
              if (window.confirm('¿Seguro que quieres reiniciar la sesión? Se perderán los datos.')) {
                dispatch({ tipo: 'REINICIAR' })
              }
            }}
          >
            Reiniciar sesión
          </Boton>
        </div>
      </header>
      <main>{estado.fase === 'configuracion' ? <WizardConfiguracion /> : <Ejecucion />}</main>
    </div>
  )
}
```

**Archivo `frontend/src/features/configuracion/WizardConfiguracion.tsx`**

```tsx
import { useState } from 'react'
import { useSesion } from '../../state/useSesion'
import type { Paso } from '../../state/sesion'
import { Boton, Campo } from '../../components/ui'
import { propsCampo } from '../../lib/campo'
import {
  hayErrores,
  validarParticipantes,
  validarProyecto,
  validarTareas,
} from '../../lib/validacion'

const PASOS = ['Proyecto', 'Participantes', 'Guion de tareas']

export function WizardConfiguracion() {
  const { estado, dispatch } = useSesion()
  const { paso, sesion } = estado
  const [intento, setIntento] = useState(false)

  const errProyecto = validarProyecto(sesion.proyecto)
  const errParticipantes = validarParticipantes(sesion.participantes)
  const errTareas = validarTareas(sesion.tareas)

  const pasoValido =
    paso === 1
      ? !hayErrores(errProyecto)
      : paso === 2
        ? !errParticipantes.general && !hayErrores(errParticipantes.porId)
        : !errTareas.general && !hayErrores(errTareas.porId)

  function avanzar() {
    if (!pasoValido) {
      setIntento(true)
      return
    }
    setIntento(false)
    if (paso < 3) dispatch({ tipo: 'IR_A_PASO', paso: (paso + 1) as Paso })
    else dispatch({ tipo: 'IR_A_FASE', fase: 'ejecucion' })
  }

  function retroceder() {
    setIntento(false)
    if (paso > 1) dispatch({ tipo: 'IR_A_PASO', paso: (paso - 1) as Paso })
  }

  const p = sesion.proyecto
  const e = intento ? errProyecto : {}

  return (
    <section className="tarjeta wizard" aria-labelledby="titulo-wizard">
      <ol className="pasos" aria-label="Pasos de la configuración">
        {PASOS.map((nombre, i) => (
          <li
            key={nombre}
            className={`pasos__item${paso === i + 1 ? ' pasos__item--activo' : ''}${paso > i + 1 ? ' pasos__item--hecho' : ''}`}
            aria-current={paso === i + 1 ? 'step' : undefined}
          >
            <span className="pasos__numero">{i + 1}</span>
            {nombre}
          </li>
        ))}
      </ol>

      {paso === 1 && (
        <div className="wizard__cuerpo">
          <h2 id="titulo-wizard">Datos del proyecto</h2>
          <div className="rejilla rejilla--2">
            <Campo id="nombre" etiqueta="Nombre del proyecto" error={e.nombre}>
              <input
                {...propsCampo('nombre', e.nombre)}
                value={p.nombre}
                onChange={(ev) =>
                  dispatch({ tipo: 'ACTUALIZAR_PROYECTO', cambios: { nombre: ev.target.value } })
                }
              />
            </Campo>
            <Campo id="fecha" etiqueta="Fecha de inicio" error={e.fechaInicio}>
              <input
                {...propsCampo('fecha', e.fechaInicio)}
                type="date"
                value={p.fechaInicio}
                onChange={(ev) =>
                  dispatch({ tipo: 'ACTUALIZAR_PROYECTO', cambios: { fechaInicio: ev.target.value } })
                }
              />
            </Campo>
            <Campo id="po" etiqueta="Product Owner" error={e.productOwner}>
              <input
                {...propsCampo('po', e.productOwner)}
                value={p.productOwner}
                onChange={(ev) =>
                  dispatch({ tipo: 'ACTUALIZAR_PROYECTO', cambios: { productOwner: ev.target.value } })
                }
              />
            </Campo>
            <Campo id="sm" etiqueta="Scrum Master" error={e.scrumMaster}>
              <input
                {...propsCampo('sm', e.scrumMaster)}
                value={p.scrumMaster}
                onChange={(ev) =>
                  dispatch({ tipo: 'ACTUALIZAR_PROYECTO', cambios: { scrumMaster: ev.target.value } })
                }
              />
            </Campo>
          </div>
        </div>
      )}

      {paso === 2 && (
        <div className="wizard__cuerpo">
          <h2 id="titulo-wizard">Participantes</h2>
          {intento && errParticipantes.general ? (
            <p className="campo__error" role="alert">
              {errParticipantes.general}
            </p>
          ) : null}
          <ul className="lista-editable">
            {sesion.participantes.map((part) => {
              const error = intento ? errParticipantes.porId[part.id] : undefined
              return (
                <li key={part.id} className="fila-editable">
                  <span className="fila-editable__id">{part.id}</span>
                  <Campo id={`perfil-${part.id}`} etiqueta={`Perfil de ${part.id}`} error={error}>
                    <input
                      {...propsCampo(`perfil-${part.id}`, error)}
                      value={part.perfil}
                      placeholder="Ej. Estudiante de 3er nivel"
                      onChange={(ev) =>
                        dispatch({
                          tipo: 'ACTUALIZAR_PARTICIPANTE',
                          id: part.id,
                          perfil: ev.target.value,
                        })
                      }
                    />
                  </Campo>
                  <Boton
                    onClick={() => dispatch({ tipo: 'ELIMINAR_PARTICIPANTE', id: part.id })}
                    aria-label={`Eliminar ${part.id}`}
                  >
                    Eliminar
                  </Boton>
                </li>
              )
            })}
          </ul>
          <Boton onClick={() => dispatch({ tipo: 'AGREGAR_PARTICIPANTE' })}>+ Agregar participante</Boton>
        </div>
      )}

      {paso === 3 && (
        <div className="wizard__cuerpo">
          <h2 id="titulo-wizard">Guion de tareas</h2>
          {intento && errTareas.general ? (
            <p className="campo__error" role="alert">
              {errTareas.general}
            </p>
          ) : null}
          <ul className="lista-editable">
            {sesion.tareas.map((tarea) => {
              const error = intento ? errTareas.porId[tarea.id] : undefined
              return (
                <li key={tarea.id} className="fila-editable">
                  <span className="fila-editable__id">{tarea.id}</span>
                  <Campo id={`tarea-${tarea.id}`} etiqueta={`Descripción de ${tarea.id}`} error={error}>
                    <input
                      {...propsCampo(`tarea-${tarea.id}`, error)}
                      value={tarea.descripcion}
                      placeholder="Ej. Encontrar el porcentaje de asistencia"
                      onChange={(ev) =>
                        dispatch({
                          tipo: 'ACTUALIZAR_TAREA',
                          id: tarea.id,
                          descripcion: ev.target.value,
                        })
                      }
                    />
                  </Campo>
                  <Boton
                    onClick={() => dispatch({ tipo: 'ELIMINAR_TAREA', id: tarea.id })}
                    aria-label={`Eliminar ${tarea.id}`}
                  >
                    Eliminar
                  </Boton>
                </li>
              )
            })}
          </ul>
          <Boton onClick={() => dispatch({ tipo: 'AGREGAR_TAREA' })}>+ Agregar tarea</Boton>
        </div>
      )}

      <footer className="wizard__pie">
        <Boton onClick={retroceder} disabled={paso === 1}>
          Atrás
        </Boton>
        <Boton variante="primario" onClick={avanzar}>
          {paso === 3 ? 'Comenzar ejecución' : 'Siguiente'}
        </Boton>
      </footer>
    </section>
  )
}
```

**Archivo `frontend/src/features/ejecucion/Ejecucion.tsx`**

```tsx
import { useState } from 'react'
import { useSesion } from '../../state/useSesion'
import { Boton } from '../../components/ui'
import { ExportPanel } from '../export/ExportPanel'
import { DetalleObservacion } from './DetalleObservacion'
import { FormularioObservacion } from './FormularioObservacion'
import { ListaObservaciones } from './ListaObservaciones'

export function Ejecucion() {
  const { estado, dispatch } = useSesion()
  const [exportAbierto, setExportAbierto] = useState(
    () => new URLSearchParams(window.location.search).get('export') === '1',
  )
  const { sesion, seleccionId } = estado
  const seleccionada = sesion.observaciones.find((o) => o.id === seleccionId)
  const refinadas = sesion.observaciones.filter((o) => o.estado === 'editada').length

  return (
    <div className="ejecucion">
      <div className="ejecucion__barra">
        <div>
          <h2 className="ejecucion__proyecto">{sesion.proyecto.nombre}</h2>
          <p className="texto-suave">
            {sesion.observaciones.length} observaciones · {refinadas} refinadas
          </p>
        </div>
        <div className="ejecucion__acciones">
          <Boton onClick={() => dispatch({ tipo: 'IR_A_FASE', fase: 'configuracion' })}>
            Volver a configuración
          </Boton>
          <Boton variante="primario" onClick={() => setExportAbierto(true)}>
            Exportar hallazgos
          </Boton>
        </div>
      </div>

      <div className="ejecucion__rejilla">
        <ListaObservaciones />
        {seleccionada ? (
          <DetalleObservacion key={seleccionada.id} observacion={seleccionada} />
        ) : (
          <FormularioObservacion />
        )}
      </div>

      {exportAbierto && <ExportPanel sesion={sesion} onCerrar={() => setExportAbierto(false)} />}
    </div>
  )
}
```

**Archivo `frontend/src/features/ejecucion/ListaObservaciones.tsx`**

```tsx
import { useSesion } from '../../state/useSesion'
import { Boton } from '../../components/ui'
import { ICONO_RESULTADO, ETIQUETA_RESULTADO } from '../../lib/etiquetas'
import type { Observacion } from '../../types/contrato'

function textoEstado(o: Observacion): string {
  switch (o.estado) {
    case 'capturada':
      return 'Sin analizar'
    case 'cargando':
      return 'Analizando…'
    case 'sugerida':
      return 'Sugerida por IA'
    case 'editada':
      return o.modificado ? 'Editada' : 'Aceptada'
    case 'error':
      return 'Error'
  }
}

export function ListaObservaciones() {
  const { estado, dispatch } = useSesion()
  const { observaciones } = estado.sesion

  return (
    <section className="tarjeta" aria-labelledby="titulo-lista">
      <h2 id="titulo-lista">Observaciones ({observaciones.length})</h2>
      {observaciones.length === 0 ? (
        <p className="texto-suave">Aún no hay observaciones. Registra la primera con el formulario.</p>
      ) : (
        <ul className="lista-obs">
          {observaciones.map((o) => (
            <li key={o.id}>
              <button
                type="button"
                className={`obs${estado.seleccionId === o.id ? ' obs--activa' : ''}`}
                aria-pressed={estado.seleccionId === o.id}
                onClick={() => dispatch({ tipo: 'SELECCIONAR', id: o.id })}
              >
                <span
                  className={`obs__icono obs__icono--${o.resultado}`}
                  role="img"
                  aria-label={`Resultado: ${ETIQUETA_RESULTADO[o.resultado]}`}
                >
                  {ICONO_RESULTADO[o.resultado]}
                </span>
                <span className="obs__cuerpo">
                  <span className="obs__titulo">
                    {o.participanteId} · {o.tareaId}
                  </span>
                  <span className="obs__comentario">{o.comentario}</span>
                </span>
                <span className={`obs__estado obs__estado--${o.estado}`}>{textoEstado(o)}</span>
              </button>
            </li>
          ))}
        </ul>
      )}
      <Boton onClick={() => dispatch({ tipo: 'SELECCIONAR', id: null })}>+ Nueva observación</Boton>
    </section>
  )
}
```

**Archivo `frontend/src/features/ejecucion/FormularioObservacion.tsx`**

```tsx
import { useState } from 'react'
import { useSesion } from '../../state/useSesion'
import { Boton, Campo } from '../../components/ui'
import { propsCampo } from '../../lib/campo'
import { ETIQUETA_RESULTADO } from '../../lib/etiquetas'
import { hayErrores, validarObservacion } from '../../lib/validacion'
import type { FormularioObservacion as Formulario } from '../../lib/validacion'
import type { Observacion, Resultado } from '../../types/contrato'

const VACIO: Formulario = {
  participanteId: '',
  tareaId: '',
  resultado: '',
  tiempoSegundos: '',
  numeroErrores: '',
  comentario: '',
  problemaDetectado: '',
}

export function FormularioObservacion() {
  const { estado, dispatch } = useSesion()
  const { participantes, tareas } = estado.sesion
  const [form, setForm] = useState<Formulario>(VACIO)
  const [intento, setIntento] = useState(false)

  const errores = intento ? validarObservacion(form) : {}

  function cambiar<K extends keyof Formulario>(campo: K, valor: Formulario[K]) {
    setForm((actual) => ({ ...actual, [campo]: valor }))
  }

  function guardar() {
    setIntento(true)
    if (hayErrores(validarObservacion(form))) return
    const observacion: Observacion = {
      id: crypto.randomUUID(),
      participanteId: form.participanteId,
      tareaId: form.tareaId,
      resultado: form.resultado as Resultado,
      tiempoSegundos: Number(form.tiempoSegundos),
      numeroErrores: Number(form.numeroErrores),
      comentario: form.comentario.trim(),
      problemaDetectado: form.problemaDetectado.trim() || undefined,
      estado: 'capturada',
      modificado: false,
      creadaEn: new Date().toISOString(),
    }
    dispatch({ tipo: 'AGREGAR_OBSERVACION', observacion })
    setForm(VACIO)
    setIntento(false)
  }

  return (
    <section className="tarjeta" aria-labelledby="titulo-form">
      <h2 id="titulo-form">Nueva observación</h2>
      <div className="rejilla rejilla--2">
        <Campo id="obs-participante" etiqueta="Participante" error={errores.participanteId}>
          <select
            {...propsCampo('obs-participante', errores.participanteId)}
            value={form.participanteId}
            onChange={(e) => cambiar('participanteId', e.target.value)}
          >
            <option value="">Selecciona…</option>
            {participantes.map((p) => (
              <option key={p.id} value={p.id}>
                {p.id} — {p.perfil}
              </option>
            ))}
          </select>
        </Campo>
        <Campo id="obs-tarea" etiqueta="Tarea" error={errores.tareaId}>
          <select
            {...propsCampo('obs-tarea', errores.tareaId)}
            value={form.tareaId}
            onChange={(e) => cambiar('tareaId', e.target.value)}
          >
            <option value="">Selecciona…</option>
            {tareas.map((t) => (
              <option key={t.id} value={t.id}>
                {t.id} — {t.descripcion}
              </option>
            ))}
          </select>
        </Campo>
      </div>

      <fieldset className="grupo-radio">
        <legend>Resultado de la tarea</legend>
        <div className="grupo-radio__opciones">
          {(Object.keys(ETIQUETA_RESULTADO) as Resultado[]).map((valor) => (
            <label key={valor} className="radio">
              <input
                type="radio"
                name="resultado"
                value={valor}
                checked={form.resultado === valor}
                onChange={() => cambiar('resultado', valor)}
              />
              {ETIQUETA_RESULTADO[valor]}
            </label>
          ))}
        </div>
        {errores.resultado ? (
          <p className="campo__error" role="alert">
            {errores.resultado}
          </p>
        ) : null}
      </fieldset>

      <div className="rejilla rejilla--2">
        <Campo id="obs-tiempo" etiqueta="Tiempo (segundos)" error={errores.tiempoSegundos}>
          <input
            {...propsCampo('obs-tiempo', errores.tiempoSegundos)}
            inputMode="numeric"
            value={form.tiempoSegundos}
            onChange={(e) => cambiar('tiempoSegundos', e.target.value)}
          />
        </Campo>
        <Campo id="obs-errores" etiqueta="Errores" error={errores.numeroErrores}>
          <input
            {...propsCampo('obs-errores', errores.numeroErrores)}
            inputMode="numeric"
            value={form.numeroErrores}
            onChange={(e) => cambiar('numeroErrores', e.target.value)}
          />
        </Campo>
      </div>

      <Campo id="obs-comentario" etiqueta="Comentario clave" error={errores.comentario}>
        <textarea
          {...propsCampo('obs-comentario', errores.comentario)}
          rows={3}
          value={form.comentario}
          onChange={(e) => cambiar('comentario', e.target.value)}
        />
      </Campo>
      <Campo id="obs-problema" etiqueta="Problema detectado (opcional)">
        <input
          id="obs-problema"
          value={form.problemaDetectado}
          onChange={(e) => cambiar('problemaDetectado', e.target.value)}
        />
      </Campo>

      <Boton variante="primario" onClick={guardar}>
        Guardar observación
      </Boton>
    </section>
  )
}
```

**Archivo `frontend/src/features/ejecucion/DetalleObservacion.tsx`**

```tsx
import { useState } from 'react'
import { useSesion } from '../../state/useSesion'
import { Boton, Spinner } from '../../components/ui'
import { ETIQUETA_RESULTADO } from '../../lib/etiquetas'
import { analizarObservacion, construirRequest, ErrorApi } from '../../services/api'
import { copiarEditable } from '../../state/sesion'
import { BloqueAnalisis } from './BloqueAnalisis'
import { EditorAnalisis } from './EditorAnalisis'
import type { Observacion } from '../../types/contrato'

export function DetalleObservacion({ observacion }: { observacion: Observacion }) {
  const { estado, dispatch } = useSesion()
  const { participantes, tareas } = estado.sesion
  const [editando, setEditando] = useState(false)

  const participante = participantes.find((p) => p.id === observacion.participanteId)
  const tarea = tareas.find((t) => t.id === observacion.tareaId)

  async function analizar() {
    dispatch({ tipo: 'ANALISIS_INICIO', id: observacion.id })
    try {
      const analisis = await analizarObservacion(construirRequest(observacion, participantes, tareas))
      dispatch({ tipo: 'ANALISIS_OK', id: observacion.id, analisis })
    } catch (error) {
      const mensaje =
        error instanceof ErrorApi ? error.message : 'Ocurrió un error inesperado. Inténtalo de nuevo.'
      dispatch({ tipo: 'ANALISIS_ERROR', id: observacion.id, mensaje })
    }
  }

  const contenido =
    observacion.analisisEditado ?? (observacion.analisis ? copiarEditable(observacion.analisis) : null)

  return (
    <section className="tarjeta" aria-labelledby="titulo-detalle">
      <h2 id="titulo-detalle">
        Observación {observacion.participanteId} · {observacion.tareaId}
      </h2>
      <dl className="resumen">
        <div>
          <dt>Participante</dt>
          <dd>{participante ? `${participante.id} — ${participante.perfil}` : observacion.participanteId}</dd>
        </div>
        <div>
          <dt>Tarea</dt>
          <dd>{tarea ? `${tarea.id} — ${tarea.descripcion}` : observacion.tareaId}</dd>
        </div>
        <div>
          <dt>Resultado</dt>
          <dd>
            {ETIQUETA_RESULTADO[observacion.resultado]} · {observacion.tiempoSegundos} s ·{' '}
            {observacion.numeroErrores} {observacion.numeroErrores === 1 ? 'error' : 'errores'}
          </dd>
        </div>
        <div>
          <dt>Comentario</dt>
          <dd>“{observacion.comentario}”</dd>
        </div>
        {observacion.problemaDetectado ? (
          <div>
            <dt>Problema detectado</dt>
            <dd>{observacion.problemaDetectado}</dd>
          </div>
        ) : null}
      </dl>

      {observacion.estado === 'capturada' && (
        <Boton variante="ia" onClick={analizar}>
          Analizar con IA
        </Boton>
      )}

      {observacion.estado === 'cargando' && (
        <p className="cargando" role="status" aria-live="polite">
          <Spinner /> Generando sugerencia…
        </p>
      )}

      {observacion.estado === 'error' && (
        <div className="alerta" role="alert">
          <p>{observacion.errorMensaje}</p>
          <Boton onClick={analizar}>Reintentar</Boton>
        </div>
      )}

      {observacion.estado === 'sugerida' &&
        contenido &&
        (editando ? (
          <EditorAnalisis
            inicial={contenido}
            onCancelar={() => setEditando(false)}
            onGuardar={(edicion) => {
              dispatch({ tipo: 'GUARDAR_EDICION', id: observacion.id, edicion })
              setEditando(false)
            }}
          />
        ) : (
          <BloqueAnalisis
            variante="ia"
            etiqueta="Sugerido por IA"
            origen={observacion.analisis?.origen}
            contenido={contenido}
            acciones={
              <>
                <Boton onClick={() => setEditando(true)}>Editar</Boton>
                <Boton variante="primario" onClick={() => dispatch({ tipo: 'ACEPTAR', id: observacion.id })}>
                  Aceptar
                </Boton>
              </>
            }
          />
        ))}

      {observacion.estado === 'editada' &&
        contenido &&
        (editando ? (
          <EditorAnalisis
            inicial={contenido}
            onCancelar={() => setEditando(false)}
            onGuardar={(edicion) => {
              dispatch({ tipo: 'GUARDAR_EDICION', id: observacion.id, edicion })
              setEditando(false)
            }}
          />
        ) : (
          <BloqueAnalisis
            variante="humano"
            etiqueta={observacion.modificado ? 'Editado por ti' : 'Aceptado por ti'}
            contenido={contenido}
            acciones={<Boton onClick={() => setEditando(true)}>Editar</Boton>}
          />
        ))}
    </section>
  )
}
```

**Archivo `frontend/src/features/ejecucion/BloqueAnalisis.tsx`**

```tsx
import type { ReactNode } from 'react'
import { ChipNivel } from '../../components/ui'
import type { AnalisisEditable, Origen } from '../../types/contrato'

interface Props {
  variante: 'ia' | 'humano'
  etiqueta: string
  origen?: Origen
  contenido: AnalisisEditable
  acciones: ReactNode
}

export function BloqueAnalisis({ variante, etiqueta, origen, contenido, acciones }: Props) {
  return (
    <section className={`bloque bloque--${variante}`} aria-label={etiqueta}>
      <header className="bloque__cabecera">
        <span className="bloque__etiqueta">{etiqueta}</span>
        {origen ? (
          <span className="chip chip--neutro">{origen === 'gemini' ? 'Gemini' : 'Simulado'}</span>
        ) : null}
      </header>
      <p className="bloque__historia">{contenido.historiaUsuario}</p>
      <h4 className="bloque__subtitulo">Criterios de aceptación</h4>
      <ul className="bloque__criterios">
        {contenido.criteriosAceptacion.map((c, i) => (
          <li key={`${i}-${c}`}>{c}</li>
        ))}
      </ul>
      <div className="bloque__chips">
        <ChipNivel nivel={contenido.severidad} prefijo="Severidad" />
        <ChipNivel nivel={contenido.prioridad} prefijo="Prioridad" />
      </div>
      <h4 className="bloque__subtitulo">Recomendación</h4>
      <p>{contenido.recomendacion}</p>
      <div className="bloque__acciones">{acciones}</div>
    </section>
  )
}
```

**Archivo `frontend/src/features/ejecucion/EditorAnalisis.tsx`**

```tsx
import { useState } from 'react'
import { Boton, Campo } from '../../components/ui'
import { propsCampo } from '../../lib/campo'
import { ETIQUETA_NIVEL } from '../../lib/etiquetas'
import { copiarEditable } from '../../state/sesion'
import type { AnalisisEditable, Nivel } from '../../types/contrato'

interface Props {
  inicial: AnalisisEditable
  onGuardar: (edicion: AnalisisEditable) => void
  onCancelar: () => void
}

interface ErroresEditor {
  historia?: string
  criterios?: string
  recomendacion?: string
}

export function EditorAnalisis({ inicial, onGuardar, onCancelar }: Props) {
  const [borrador, setBorrador] = useState<AnalisisEditable>(() => copiarEditable(inicial))
  const [errores, setErrores] = useState<ErroresEditor>({})

  function guardar() {
    const limpio: AnalisisEditable = {
      ...borrador,
      historiaUsuario: borrador.historiaUsuario.trim(),
      criteriosAceptacion: borrador.criteriosAceptacion.map((c) => c.trim()).filter(Boolean),
      recomendacion: borrador.recomendacion.trim(),
    }
    const nuevos: ErroresEditor = {}
    if (!limpio.historiaUsuario) nuevos.historia = 'Escribe la historia de usuario.'
    if (limpio.criteriosAceptacion.length === 0) {
      nuevos.criterios = 'Agrega al menos un criterio de aceptación.'
    }
    if (!limpio.recomendacion) nuevos.recomendacion = 'Escribe la recomendación.'
    setErrores(nuevos)
    if (Object.keys(nuevos).length === 0) onGuardar(limpio)
  }

  function cambiarCriterio(indice: number, valor: string) {
    setBorrador((b) => ({
      ...b,
      criteriosAceptacion: b.criteriosAceptacion.map((c, i) => (i === indice ? valor : c)),
    }))
  }

  return (
    <section className="bloque bloque--editor" aria-label="Editando análisis">
      <header className="bloque__cabecera">
        <span className="bloque__etiqueta">Editando</span>
      </header>

      <Campo id="ed-historia" etiqueta="Historia de usuario" error={errores.historia}>
        <textarea
          {...propsCampo('ed-historia', errores.historia)}
          rows={3}
          value={borrador.historiaUsuario}
          onChange={(e) => setBorrador({ ...borrador, historiaUsuario: e.target.value })}
        />
      </Campo>

      <fieldset className="grupo-criterios">
        <legend>Criterios de aceptación</legend>
        {borrador.criteriosAceptacion.map((criterio, i) => (
          <div key={i} className="fila-editable">
            <input
              aria-label={`Criterio ${i + 1}`}
              value={criterio}
              onChange={(e) => cambiarCriterio(i, e.target.value)}
            />
            <Boton
              aria-label={`Quitar criterio ${i + 1}`}
              onClick={() =>
                setBorrador({
                  ...borrador,
                  criteriosAceptacion: borrador.criteriosAceptacion.filter((_, j) => j !== i),
                })
              }
            >
              Quitar
            </Boton>
          </div>
        ))}
        {errores.criterios ? (
          <p className="campo__error" role="alert">
            {errores.criterios}
          </p>
        ) : null}
        <Boton
          onClick={() =>
            setBorrador({ ...borrador, criteriosAceptacion: [...borrador.criteriosAceptacion, ''] })
          }
        >
          + Agregar criterio
        </Boton>
      </fieldset>

      <div className="rejilla rejilla--2">
        <Campo id="ed-severidad" etiqueta="Severidad">
          <select
            id="ed-severidad"
            value={borrador.severidad}
            onChange={(e) => setBorrador({ ...borrador, severidad: e.target.value as Nivel })}
          >
            {(Object.keys(ETIQUETA_NIVEL) as Nivel[]).map((n) => (
              <option key={n} value={n}>
                {ETIQUETA_NIVEL[n]}
              </option>
            ))}
          </select>
        </Campo>
        <Campo id="ed-prioridad" etiqueta="Prioridad">
          <select
            id="ed-prioridad"
            value={borrador.prioridad}
            onChange={(e) => setBorrador({ ...borrador, prioridad: e.target.value as Nivel })}
          >
            {(Object.keys(ETIQUETA_NIVEL) as Nivel[]).map((n) => (
              <option key={n} value={n}>
                {ETIQUETA_NIVEL[n]}
              </option>
            ))}
          </select>
        </Campo>
      </div>

      <Campo id="ed-recomendacion" etiqueta="Recomendación" error={errores.recomendacion}>
        <textarea
          {...propsCampo('ed-recomendacion', errores.recomendacion)}
          rows={2}
          value={borrador.recomendacion}
          onChange={(e) => setBorrador({ ...borrador, recomendacion: e.target.value })}
        />
      </Campo>

      <div className="bloque__acciones">
        <Boton onClick={onCancelar}>Cancelar</Boton>
        <Boton variante="primario" onClick={guardar}>
          Guardar cambios
        </Boton>
      </div>
    </section>
  )
}
```

Y este archivo **provisional** (lo reemplaza el Sprint 4; tú no lo tocas después):


**Archivo `frontend/src/features/export/ExportPanel.tsx`**

```tsx
import type { Sesion } from '../../types/contrato'

interface Props {
  sesion: Sesion
  onCerrar: () => void
}

export function ExportPanel({ sesion, onCerrar }: Props) {
  return (
    <div className="modal" role="dialog" aria-modal="true" aria-labelledby="titulo-export">
      <div className="modal__caja">
        <h2 id="titulo-export">Exportar hallazgos</h2>
        <p>La exportación estará disponible pronto ({sesion.observaciones.length} observaciones).</p>
        <button type="button" className="btn btn--secundario" onClick={onCerrar}>
          Cerrar
        </button>
      </div>
    </div>
  )
}
```

Comprobación: `npm run lint` sin advertencias, `npm run build` sin errores y `npm run dev` levanta en http://localhost:5173. Abre la app: aparece el wizard; el botón "Cargar ejemplo" lleva a la ejecución con 3 observaciones. Haz los commits de esta tarea según la sección 4.1.

### [F4] Pruebas automáticas

Commits: al terminar esta tarea haz los que le corresponden en la sección 4.1.

Crea estos 3 archivos con el contenido exacto (37 pruebas en total, ya verificadas):


**Archivo `frontend/src/lib/validacion.test.ts`**

```ts
import { hayErrores, validarObservacion, validarParticipantes, validarProyecto, validarTareas } from './validacion'
import type { FormularioObservacion } from './validacion'

const formValido: FormularioObservacion = {
  participanteId: 'P1',
  tareaId: 'T1',
  resultado: 'si',
  tiempoSegundos: '12',
  numeroErrores: '0',
  comentario: 'Todo bien',
  problemaDetectado: '',
}

describe('validación del proyecto', () => {
  it('reporta los 4 campos cuando está vacío', () => {
    const e = validarProyecto({ nombre: '', productOwner: '', scrumMaster: '', fechaInicio: '' })
    expect(Object.keys(e).sort()).toEqual(['fechaInicio', 'nombre', 'productOwner', 'scrumMaster'])
  })

  it('acepta un proyecto completo', () => {
    const e = validarProyecto({ nombre: 'Mi proyecto', productOwner: 'Ana', scrumMaster: 'Luis', fechaInicio: '2026-09-26' })
    expect(hayErrores(e)).toBe(false)
  })

  it('rechaza un nombre demasiado corto', () => {
    const e = validarProyecto({ nombre: 'ab', productOwner: 'Ana', scrumMaster: 'Luis', fechaInicio: '2026-09-26' })
    expect(e.nombre).toBe('Escribe el nombre del proyecto (entre 3 y 80 caracteres).')
  })
})

describe('validación de participantes y tareas', () => {
  it('exige al menos un participante', () => {
    expect(validarParticipantes([]).general).toBe('Agrega al menos un participante.')
  })

  it('marca al participante sin perfil', () => {
    const r = validarParticipantes([{ id: 'P1', perfil: '  ' }])
    expect(r.porId.P1).toBe('Describe el perfil del participante.')
  })

  it('exige al menos una tarea', () => {
    expect(validarTareas([]).general).toBe('Agrega al menos una tarea.')
  })

  it('marca la tarea con descripción corta', () => {
    expect(validarTareas([{ id: 'T1', descripcion: 'abc' }]).porId.T1).toBe(
      'Describe la tarea (entre 5 y 200 caracteres).',
    )
  })

  it('acepta tareas válidas', () => {
    const r = validarTareas([{ id: 'T1', descripcion: 'Encontrar la asistencia' }])
    expect(r.general).toBeUndefined()
    expect(hayErrores(r.porId)).toBe(false)
  })
})

describe('validación de la observación', () => {
  it('reporta los 6 campos obligatorios vacíos', () => {
    const e = validarObservacion({
      participanteId: '',
      tareaId: '',
      resultado: '',
      tiempoSegundos: '',
      numeroErrores: '',
      comentario: '',
      problemaDetectado: '',
    })
    expect(Object.keys(e).sort()).toEqual([
      'comentario',
      'numeroErrores',
      'participanteId',
      'resultado',
      'tareaId',
      'tiempoSegundos',
    ])
  })

  it('acepta una observación válida', () => {
    expect(hayErrores(validarObservacion(formValido))).toBe(false)
  })

  it('rechaza tiempos fuera de rango o con decimales', () => {
    expect(validarObservacion({ ...formValido, tiempoSegundos: '3601' }).tiempoSegundos).toBeDefined()
    expect(validarObservacion({ ...formValido, tiempoSegundos: '1.5' }).tiempoSegundos).toBeDefined()
    expect(validarObservacion({ ...formValido, numeroErrores: '101' }).numeroErrores).toBeDefined()
  })

  it('rechaza un comentario demasiado corto', () => {
    expect(validarObservacion({ ...formValido, comentario: 'ab' }).comentario).toBe(
      'Escribe un comentario de al menos 3 caracteres.',
    )
  })
})
```

**Archivo `frontend/src/state/sesion.test.ts`**

```ts
import { estadoInicial, estadoVacio, reducer, siguienteId, CLAVE_ALMACENAMIENTO } from './sesion'
import type { Estado } from './sesion'
import type { AnalisisIA } from '../types/contrato'

const analisis: AnalisisIA = {
  origen: 'gemini',
  historiaUsuario: 'Como usuario, quiero X, para Y.',
  criteriosAceptacion: ['Criterio 1', 'Criterio 2'],
  severidad: 'media',
  prioridad: 'media',
  recomendacion: 'Mejorar X.',
}

function conEjemplo(): Estado {
  return reducer(estadoVacio(), { tipo: 'CARGAR_EJEMPLO' })
}

describe('reducer de la sesión', () => {
  it('agrega participantes con ids P1, P2', () => {
    let e = reducer(estadoVacio(), { tipo: 'AGREGAR_PARTICIPANTE' })
    e = reducer(e, { tipo: 'AGREGAR_PARTICIPANTE' })
    expect(e.sesion.participantes.map((p) => p.id)).toEqual(['P1', 'P2'])
  })

  it('siguienteId respeta los huecos', () => {
    expect(siguienteId('P', ['P1', 'P3'])).toBe('P4')
    expect(siguienteId('T', [])).toBe('T1')
  })

  it('agrega, actualiza y elimina tareas', () => {
    let e = reducer(estadoVacio(), { tipo: 'AGREGAR_TAREA' })
    e = reducer(e, { tipo: 'ACTUALIZAR_TAREA', id: 'T1', descripcion: 'Buscar la asistencia' })
    expect(e.sesion.tareas[0]).toEqual({ id: 'T1', descripcion: 'Buscar la asistencia' })
    e = reducer(e, { tipo: 'ELIMINAR_TAREA', id: 'T1' })
    expect(e.sesion.tareas).toHaveLength(0)
  })

  it('elimina participantes', () => {
    let e = reducer(estadoVacio(), { tipo: 'AGREGAR_PARTICIPANTE' })
    e = reducer(e, { tipo: 'ELIMINAR_PARTICIPANTE', id: 'P1' })
    expect(e.sesion.participantes).toHaveLength(0)
  })

  it('CARGAR_EJEMPLO pasa a ejecución con 3 observaciones', () => {
    const e = conEjemplo()
    expect(e.fase).toBe('ejecucion')
    expect(e.sesion.observaciones).toHaveLength(3)
  })

  it('ANALISIS_INICIO marca la observación como cargando', () => {
    const e = reducer(conEjemplo(), { tipo: 'ANALISIS_INICIO', id: 'obs-ejemplo-1' })
    expect(e.sesion.observaciones[0].estado).toBe('cargando')
  })

  it('ANALISIS_OK guarda el análisis y una copia editable', () => {
    const e = reducer(conEjemplo(), { tipo: 'ANALISIS_OK', id: 'obs-ejemplo-1', analisis })
    const o = e.sesion.observaciones[0]
    expect(o.estado).toBe('sugerida')
    expect(o.analisis).toEqual(analisis)
    expect(o.analisisEditado?.historiaUsuario).toBe(analisis.historiaUsuario)
    expect(o.modificado).toBe(false)
  })

  it('ANALISIS_ERROR guarda el mensaje', () => {
    const e = reducer(conEjemplo(), { tipo: 'ANALISIS_ERROR', id: 'obs-ejemplo-1', mensaje: 'Falló' })
    expect(e.sesion.observaciones[0].estado).toBe('error')
    expect(e.sesion.observaciones[0].errorMensaje).toBe('Falló')
  })

  it('ACEPTAR deja la observación editada sin marcarla como modificada', () => {
    let e = reducer(conEjemplo(), { tipo: 'ANALISIS_OK', id: 'obs-ejemplo-1', analisis })
    e = reducer(e, { tipo: 'ACEPTAR', id: 'obs-ejemplo-1' })
    expect(e.sesion.observaciones[0].estado).toBe('editada')
    expect(e.sesion.observaciones[0].modificado).toBe(false)
  })

  it('GUARDAR_EDICION con cambios marca modificado', () => {
    let e = reducer(conEjemplo(), { tipo: 'ANALISIS_OK', id: 'obs-ejemplo-1', analisis })
    e = reducer(e, {
      tipo: 'GUARDAR_EDICION',
      id: 'obs-ejemplo-1',
      edicion: { ...analisis, historiaUsuario: 'Como usuario, quiero Z, para W.' },
    })
    expect(e.sesion.observaciones[0].estado).toBe('editada')
    expect(e.sesion.observaciones[0].modificado).toBe(true)
  })

  it('GUARDAR_EDICION sin cambios no marca modificado', () => {
    let e = reducer(conEjemplo(), { tipo: 'ANALISIS_OK', id: 'obs-ejemplo-1', analisis })
    e = reducer(e, { tipo: 'GUARDAR_EDICION', id: 'obs-ejemplo-1', edicion: { ...analisis } })
    expect(e.sesion.observaciones[0].modificado).toBe(false)
  })

  it('REINICIAR vuelve al estado vacío', () => {
    expect(reducer(conEjemplo(), { tipo: 'REINICIAR' })).toEqual(estadoVacio())
  })
})

describe('estado inicial', () => {
  beforeEach(() => localStorage.clear())

  it('demo=ia carga una observación sugerida y seleccionada', () => {
    const { estado, demo } = estadoInicial('?demo=ia')
    expect(demo).toBe(true)
    const seleccionada = estado.sesion.observaciones.find((o) => o.id === estado.seleccionId)
    expect(seleccionada?.estado).toBe('sugerida')
  })

  it('sin demo ni datos guardados devuelve el estado vacío', () => {
    const { estado, demo } = estadoInicial('')
    expect(demo).toBe(false)
    expect(estado).toEqual(estadoVacio())
  })

  it('recupera la sesión guardada en localStorage', () => {
    localStorage.setItem(CLAVE_ALMACENAMIENTO, JSON.stringify(conEjemplo()))
    expect(estadoInicial('').estado.sesion.proyecto.nombre).toBe('Dashboard Estudiantil UTA')
  })

  it('ignora datos guardados corruptos', () => {
    localStorage.setItem(CLAVE_ALMACENAMIENTO, '{no es json')
    expect(estadoInicial('').estado).toEqual(estadoVacio())
  })
})
```

**Archivo `frontend/src/test/flujo.test.tsx`**

```tsx
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import App from '../App'
import { SesionProvider } from '../state/SesionContext'
import { estadoDemo, estadoVacio } from '../state/sesion'
import type { Estado } from '../state/sesion'

const respuestaIA = {
  origen: 'gemini',
  historiaUsuario: 'Como estudiante, quiero ver mi asistencia, para consultarla rápido.',
  criteriosAceptacion: ['La asistencia es visible', 'La asistencia usa color de alerta'],
  severidad: 'media',
  prioridad: 'media',
  recomendacion: 'Subir la tarjeta de asistencia.',
}

function montar(estado: Estado) {
  return render(
    <SesionProvider inicial={estado} persistir={false}>
      <App />
    </SesionProvider>,
  )
}

afterEach(() => {
  vi.restoreAllMocks()
})

describe('configuración', () => {
  it('no avanza con campos vacíos y muestra los errores', async () => {
    const user = userEvent.setup()
    montar(estadoVacio())
    await user.click(screen.getByRole('button', { name: 'Siguiente' }))
    expect(screen.getByText('Escribe el nombre del Product Owner.')).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: 'Datos del proyecto' })).toBeInTheDocument()
  })

  it('permite completar los 3 pasos y llegar a la ejecución', async () => {
    const user = userEvent.setup()
    montar(estadoVacio())

    await user.type(screen.getByLabelText('Nombre del proyecto'), 'Proyecto de prueba')
    await user.type(screen.getByLabelText('Fecha de inicio'), '2026-09-26')
    await user.type(screen.getByLabelText('Product Owner'), 'Ana')
    await user.type(screen.getByLabelText('Scrum Master'), 'Luis')
    await user.click(screen.getByRole('button', { name: 'Siguiente' }))

    await user.click(screen.getByRole('button', { name: '+ Agregar participante' }))
    await user.type(screen.getByLabelText('Perfil de P1'), 'Estudiante')
    await user.click(screen.getByRole('button', { name: 'Siguiente' }))

    await user.click(screen.getByRole('button', { name: '+ Agregar tarea' }))
    await user.type(screen.getByLabelText('Descripción de T1'), 'Buscar la asistencia')
    await user.click(screen.getByRole('button', { name: 'Comenzar ejecución' }))

    expect(screen.getByRole('heading', { name: 'Nueva observación' })).toBeInTheDocument()
  })
})

describe('ejecución y análisis con IA', () => {
  it('registra una observación nueva y la agrega a la lista', async () => {
    const user = userEvent.setup()
    montar(estadoDemo('obs')!)

    await user.selectOptions(screen.getByLabelText('Participante'), 'P3')
    await user.selectOptions(screen.getByLabelText('Tarea'), 'T3')
    await user.click(screen.getByLabelText('Sí'))
    await user.type(screen.getByLabelText('Tiempo (segundos)'), '20')
    await user.type(screen.getByLabelText('Errores'), '0')
    await user.type(screen.getByLabelText('Comentario clave'), 'Lo encontró de inmediato')
    await user.click(screen.getByRole('button', { name: 'Guardar observación' }))

    expect(screen.getByRole('heading', { name: 'Observaciones (4)' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { name: 'Observación P3 · T3' })).toBeInTheDocument()
  })

  it('analiza, acepta y muestra el bloque humano', async () => {
    const user = userEvent.setup()
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      status: 200,
      json: async () => respuestaIA,
    } as unknown as Response)
    montar(estadoDemo('obs')!)

    await user.click(screen.getByRole('button', { name: /P1 · T2/ }))
    await user.click(screen.getByRole('button', { name: 'Analizar con IA' }))

    expect(await screen.findByText('Sugerido por IA')).toBeInTheDocument()
    expect(screen.getByText(respuestaIA.historiaUsuario)).toBeInTheDocument()

    await user.click(screen.getByRole('button', { name: 'Aceptar' }))
    expect(screen.getByRole('region', { name: 'Aceptado por ti' })).toBeInTheDocument()
  })

  it('permite editar la sugerencia antes de aceptarla', async () => {
    const user = userEvent.setup()
    montar(estadoDemo('ia')!)

    await user.click(screen.getByRole('button', { name: 'Editar' }))
    const historia = screen.getByLabelText('Historia de usuario')
    await user.clear(historia)
    await user.type(historia, 'Como estudiante, quiero mi asistencia arriba, para verla rápido.')
    await user.click(screen.getByRole('button', { name: 'Guardar cambios' }))

    expect(screen.getByRole('region', { name: 'Editado por ti' })).toBeInTheDocument()
    expect(screen.getByText('Como estudiante, quiero mi asistencia arriba, para verla rápido.')).toBeInTheDocument()
  })

  it('valida la edición: no guarda una historia vacía', async () => {
    const user = userEvent.setup()
    montar(estadoDemo('ia')!)

    await user.click(screen.getByRole('button', { name: 'Editar' }))
    await user.clear(screen.getByLabelText('Historia de usuario'))
    await user.click(screen.getByRole('button', { name: 'Guardar cambios' }))
    expect(screen.getByText('Escribe la historia de usuario.')).toBeInTheDocument()
  })

  it('muestra el error de red y permite reintentar', async () => {
    const user = userEvent.setup()
    const espia = vi.spyOn(globalThis, 'fetch').mockRejectedValueOnce(new Error('network'))
    montar(estadoDemo('obs')!)

    await user.click(screen.getByRole('button', { name: /P1 · T1/ }))
    await user.click(screen.getByRole('button', { name: 'Analizar con IA' }))
    expect(await screen.findByText(/No se pudo conectar con el asistente/)).toBeInTheDocument()

    espia.mockResolvedValueOnce({ ok: true, status: 200, json: async () => respuestaIA } as unknown as Response)
    await user.click(screen.getByRole('button', { name: 'Reintentar' }))
    await waitFor(() => expect(screen.getByText('Sugerido por IA')).toBeInTheDocument())
  })

  it('llama al endpoint correcto con el contrato de la API', async () => {
    const user = userEvent.setup()
    const espia = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      status: 200,
      json: async () => respuestaIA,
    } as unknown as Response)
    montar(estadoDemo('obs')!)

    await user.click(screen.getByRole('button', { name: /P1 · T2/ }))
    await user.click(screen.getByRole('button', { name: 'Analizar con IA' }))
    await screen.findByText('Sugerido por IA')

    const [url, opciones] = espia.mock.calls[0]
    expect(String(url)).toMatch(/\/ai\/analizar-observacion$/)
    expect((opciones as RequestInit).method).toBe('POST')
    expect(JSON.parse((opciones as RequestInit).body as string)).toEqual({
      participanteId: 'P1',
      perfilParticipante: 'Estudiante 3er nivel',
      tareaId: 'T2',
      tareaDescripcion: 'Consultar el porcentaje de asistencia',
      resultado: 'con_ayuda',
      tiempoSegundos: 35,
      numeroErrores: 2,
      comentario: 'No encontró la asistencia a primera vista.',
      problemaDetectado: 'Jerarquía visual débil',
    })
  })

  it('el botón Exportar hallazgos abre el panel de exportación', async () => {
    const user = userEvent.setup()
    montar(estadoDemo('obs')!)
    await user.click(screen.getByRole('button', { name: 'Exportar hallazgos' }))
    expect(screen.getByRole('dialog')).toBeInTheDocument()
  })
})
```

Comprobación: `npm test` muestra `Test Files 3 passed` y `Tests 37 passed`; además `npm run lint` y `npm run build` siguen limpios. Haz los commits de esta tarea según la sección 4.1.

### [F5] Prototipos Mid-Fi y Hi-Fi (imágenes y documento de diseño)

Commits: al terminar esta tarea haz los que le corresponden en la sección 4.1.

Los prototipos se generan **desde la propia aplicación**, en dos fidelidades:

- **Mid-Fi:** la app con `?fidelidad=media` (escala de grises, tipografía del sistema, sin color semántico: la diferencia IA/humano se ve solo por borde punteado vs. sólido).
- **Hi-Fi:** la app normal (paleta semántica completa, tipografía Inter, estados de carga, éxito y error).

Genera las 8 capturas (Linux con Chromium/Chrome instalado):

```bash
cd frontend
npm run build
npx vite preview --port 4173 --strictPort &
PREVIEW_PID=$!
sleep 4
CHROME=$(command -v chromium || command -v chromium-browser || command -v google-chrome || command -v google-chrome-stable)
mkdir -p ../docs/img
captura() {
  "$CHROME" --headless=new --disable-gpu --no-sandbox --hide-scrollbars \
    --window-size=1280,900 --virtual-time-budget=4000 \
    --screenshot="../docs/img/$1.png" "http://localhost:4173/?$2"
}
captura midfi-configuracion  "demo=config&fidelidad=media"
captura midfi-observaciones  "demo=obs&fidelidad=media"
captura midfi-flujo-ia       "demo=ia&fidelidad=media"
captura hifi-configuracion   "demo=config"
captura hifi-observaciones   "demo=obs"
captura hifi-flujo-ia        "demo=ia"
captura hifi-flujo-cargando  "demo=cargando"
captura hifi-flujo-editado   "demo=editada"
kill $PREVIEW_PID 2>/dev/null; true
ls -la ../docs/img
```

Si estás en Windows o Mac (o el comando anterior no funciona): ejecuta `npm run dev`, abre cada URL en el navegador con una ventana de aproximadamente 1280 × 900 px, toma la captura y guárdala en `docs/img/` con el nombre exacto de la lista. Las 8 URLs (base `http://localhost:5173/`) son las de la lista anterior con el sufijo `?...` indicado.

Revisa que las 8 imágenes existan y no estén en blanco (ábrelas). Luego crea este archivo (copia exacta):

**Archivo `docs/diseno-fidelidades.md`**

```markdown
# Prototipos Mid-Fi y Hi-Fi

Diseño centrado en el usuario con prototipado evolutivo: Lo-Fi (`docs/wireframes-lofi.md`) → Mid-Fi → Hi-Fi. Los prototipos Mid-Fi y Hi-Fi son capturas de la propia aplicación en dos fidelidades.

## Mid-Fi: estructura, navegación y estados

Escala de grises y tipografía del sistema. Valida la jerarquía, el flujo del wizard y los estados de la IA (reposo, cargando, resuelto) sin depender del color: la sugerencia de la IA se distingue del contenido humano por el borde punteado frente al borde sólido.

![Mid-Fi: configuración](img/midfi-configuracion.png)

![Mid-Fi: observaciones](img/midfi-observaciones.png)

![Mid-Fi: sugerencia de la IA](img/midfi-flujo-ia.png)

## Hi-Fi: sistema visual

Paleta semántica: tonos neutros para la gestión y acentos para diferenciar el origen del contenido.

| Rol | Color | Uso |
|---|---|---|
| Primario | `#2B3A55` | Navegación, botones principales, títulos |
| IA | `#5B3FD6` sobre `#EFEBFF` | Todo lo sugerido por la IA (borde punteado `#8F7AF0`) |
| Humano | `#0E7466` sobre `#E1F3F0` | Todo lo editado o aceptado por el investigador (borde sólido) |
| Severidad alta | `#B3261E` | Chips y alertas críticas |
| Severidad media | `#8A5A00` | Chips de advertencia |
| Severidad baja / éxito | `#1B6E43` | Chips y confirmaciones |
| Fondo | `#F5F6F8` | Lienzo; tarjetas en `#FFFFFF` |

Tipografía: Inter (400, 500, 600, 700). Radio de esquinas: 8 px. Foco visible de 3 px en `#1A56DB`. Contraste de texto AA sobre todos los fondos. Animación de carga desactivada con `prefers-reduced-motion`.

![Hi-Fi: configuración](img/hifi-configuracion.png)

![Hi-Fi: observaciones](img/hifi-observaciones.png)

![Hi-Fi: estado cargando](img/hifi-flujo-cargando.png)

![Hi-Fi: sugerencia de la IA](img/hifi-flujo-ia.png)

![Hi-Fi: contenido editado por el investigador](img/hifi-flujo-editado.png)

## Estados de la IA

| Estado | Qué ve el investigador |
|---|---|
| Capturada | Botón "Analizar con IA" |
| Cargando | Indicador "Generando sugerencia…" (anunciado a lectores de pantalla) |
| Sugerida | Bloque violeta punteado "Sugerido por IA" con origen (Gemini o Simulado); botones Editar y Aceptar |
| Editada / Aceptada | Bloque verde azulado sólido "Editado por ti" o "Aceptado por ti" |
| Error | Mensaje claro y botón "Reintentar" |
```

Comprobación: existen `docs/img/midfi-*.png` (3), `docs/img/hifi-*.png` (5) y `docs/diseno-fidelidades.md`. Haz los commits de esta tarea según la sección 4.1.

### [F6] Verificación final con el backend real

Commits: al terminar esta tarea haz los que le corresponden en la sección 4.1.

1. Asegúrate de que el Sprint 2 esté en `develop` (`git pull origin develop`). Levanta el backend (`cd backend && npm install && npm run start:dev`) y el frontend (`cd frontend && npm install && npm run dev`).
2. Sigue esta lista con la app abierta en http://localhost:5173 y anota ✅ o ❌ en cada punto:

| # | Paso | Resultado esperado |
|---|---|---|
| 1 | Pulsa "Siguiente" con todo vacío | Aparecen mensajes de error rojos y no avanza |
| 2 | Completa proyecto, 1 participante y 1 tarea y llega a "Comenzar ejecución" | Se abre el módulo de observaciones |
| 3 | Registra una observación con comentario "No encontró el filtro" | Aparece en la lista con estado "Sin analizar" |
| 4 | Pulsa "Analizar con IA" | Se ve "Generando sugerencia…" y luego el bloque violeta "Sugerido por IA" |
| 5 | Pulsa "Editar", cambia la historia y "Guardar cambios" | Bloque verde azulado "Editado por ti" |
| 6 | Analiza otra observación y pulsa "Aceptar" | Bloque verde azulado "Aceptado por ti" |
| 7 | Apaga el backend y pulsa "Analizar con IA" en otra observación | Mensaje "No se pudo conectar con el asistente…" y botón "Reintentar" |
| 8 | Recarga la página (F5) | La sesión sigue ahí (se guarda en el navegador) |
| 9 | Pulsa "Reiniciar sesión" y confirma | Vuelve el wizard vacío |
| 10 | Reduce la ventana a ~400 px de ancho | Todo se ve en una columna sin scroll horizontal |

3. Crea el archivo `docs/sprints-finales/evidencias-sprint-3.md` con la tabla anterior completada (✅/❌) y una línea con los resultados de `npm run lint`, `npm test` (37 pruebas) y `npm run build`.
4. Corrige cualquier ❌ antes del Pull Request.

## 7. Estructura final esperada de `frontend/`

```
frontend/
├─ .env.example                 (NO subir .env)
├─ index.html
├─ package.json  package-lock.json  tsconfig*.json  vite.config.ts  (los generados/ajustados)
└─ src/
   ├─ main.tsx  App.tsx
   ├─ types/contrato.ts
   ├─ lib/           etiquetas.ts  validacion.ts  campo.ts  validacion.test.ts
   ├─ state/         sesion.ts  contexto.ts  SesionContext.tsx  useSesion.ts  sesion.test.ts
   ├─ services/api.ts
   ├─ components/ui.tsx
   ├─ styles/        tokens.css  global.css
   ├─ test/          setup.ts  flujo.test.tsx
   └─ features/
      ├─ configuracion/WizardConfiguracion.tsx
      ├─ ejecucion/  Ejecucion.tsx  ListaObservaciones.tsx  FormularioObservacion.tsx
      │              DetalleObservacion.tsx  BloqueAnalisis.tsx  EditorAnalisis.tsx
      └─ export/ExportPanel.tsx   (provisional; lo reemplaza el Sprint 4)
docs/
├─ diseno-fidelidades.md
├─ img/   midfi-*.png (3)   hifi-*.png (5)
└─ sprints-finales/evidencias-sprint-3.md
```

## 8. Lo que NO debes hacer

- No cambiar el código, los textos ni los nombres de los archivos entregados en este documento.
- No cambiar el contrato de la sección 5 ni los tipos de `contrato.ts`.
- No agregar librerías (router, UI, estado, Tailwind, etc.).
- No tocar `backend/` ni modificar `features/export/` después de F3.
- No subir `frontend/.env`, `node_modules` ni `dist`.
- No crear `README.md`.

## 9. Definition of Done (marca cada uno)

- [ ] `npm run lint` sin advertencias ni errores
- [ ] `npm test` en verde con **37 pruebas** (3 archivos)
- [ ] `npm run build` sin errores
- [ ] `npm run dev` levanta y el wizard funciona (F6, puntos 1 y 2)
- [ ] Con el backend encendido, "Analizar con IA" muestra el bloque violeta "Sugerido por IA"
- [ ] Editar y Aceptar dejan el bloque verde azulado "Editado por ti" / "Aceptado por ti"
- [ ] Con el backend apagado se ve el mensaje de error y el botón "Reintentar"
- [ ] La sesión sobrevive a recargar la página
- [ ] Existen las 8 imágenes en `docs/img/` y `docs/diseno-fidelidades.md`
- [ ] Las 6 tareas `[F1]`–`[F6]` están hechas y sus Issues quedan enlazadas con `Closes #n` en el Pull Request
- [ ] Todo está en la rama `feature/sprint-3-frontend-diseno`, subida a GitHub, con los 12 commits del plan (sección 4.1) y `git status` limpio
- [ ] Hay UN solo Pull Request hacia `develop` con una línea `Closes #n` por cada Issue `[F1]`–`[F6]` (no lo fusiones: lo hace Adrián)
- [ ] No hay `frontend/.env` ni claves en el repositorio
