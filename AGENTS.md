# AGENTS.md · Reglas de colaboración multiagente

**Proyecto:** Centro LIBRE Marquelia (PWA sin compilación, ES Modules nativos, IndexedDB + Supabase + GitHub Pages).
**Estado:** borrador inicial — **pendiente de aprobación del propietario**.
**Aplica a:** Claude, Codex CLI, Gemini y cualquier otro agente de IA o persona que contribuya.
**Documentos relacionados:** `README.md`, `docs/reglas-de-diseno.md` y `docs/auditorias/`.

**Jerarquía:** `AGENTS.md` y las decisiones aprobadas por el propietario mandan sobre `docs/reglas-de-diseno.md` y `README.md`. Ante cualquier contradicción entre documentos, se detiene el trabajo afectado, se avisa al propietario y se corrige primero el de mayor jerarquía.

## 1. Roles (Modo Estándar)

| Rol | Quién | Responsabilidades | No puede |
| --- | --- | --- | --- |
| **Propietario** | Dueño del proyecto | Aprueba documentos, decisiones, PRs y despliegues; fusiona a `main`; ejecuta scripts SQL en Supabase y administra cuentas/secretos | — |
| **Coordinador operativo** | Antigravity | Planifica bloques, clasifica tareas con el selector, gestiona *worktrees*, ejecuta validaciones y organiza auditorías independientes | Auto-aprobarse ni fusionar a `main` |
| **Arquitecto y programador principal** | Claude (`opusplan` / Sonnet 5.5 / Opus 5.5) | Propone arquitectura, mantiene coherencia documental, programa lógica core, sincronización, cifrado, permisos, SQL de Supabase y prepara PRs (`claude/<tema>`) | Fusionar, tocar producción, auto-aprobarse, editar ramas `codex/...` o `gemini/...` |
| **Programador de apoyo y Auditor de código** | Codex CLI | **Programador (`workspace-write`, sin red):** tareas acotadas con alcance aprobado, módulos puros, debugging difícil, pruebas de borde y refactors acotados (`codex/<tema>`). **Auditor (`read-only`):** revisa PRs de Claude o Gemini buscando bugs, concurrencia, seguridad, cifrado y edge cases | Cambiar arquitectura, SQL de Supabase, cifrado, auth, sync, CSP, `sw.js`, CI o reglas sin autorización; usar `danger-full-access` o saltar sandbox; editar durante una auditoría |
| **Especialista UI/Contexto y Auditor independiente** | Gemini | **Auditor (solo lectura):** revisa PRs de Claude o Codex contra `docs/reglas-de-diseno.md`, arquitectura y contexto global del repo. **Programador (con alcance aprobado):** UI/UX, pantallas en `js/modulos/` y `css/`, accesibilidad y documentación (`gemini/<tema>`) | Editar código o ejecutar comandos durante una auditoría; auditar su propia rama `gemini/...`; tocar superficie crítica sin autorización; aprobar por el propietario |

Ningún agente se audita ni se aprueba a sí mismo. Una revisión de otro agente es información, no aprobación: solo el propietario aprueba.

## 2. Qué pueden hacer los agentes (Modo Estándar)

| Acción | Claude | Codex CLI | Gemini |
| --- | --- | --- | --- |
| Leer el repositorio | Sí | Sí (sin secretos) | Sí (sin secretos) |
| Crear ramas con su prefijo | Sí (`claude/...`) | Sí (`codex/...`) | Sí (`gemini/...` con alcance aprobado) o informes (`docs/auditorias/`) |
| Auditar PRs ajenos (solo lectura) | Sí (ramas `codex/...` o `gemini/...`) | Sí (`--sandbox read-only` en `claude/...` o `gemini/...`) | Sí (modo solo lectura en `claude/...` o `codex/...`) |
| Abrir PR contra `main` | Con autorización | Con autorización | Con autorización |
| Fusionar a `main` | No | No | No |
| Agregar bibliotecas en `js/vendor/` | Con justificación en PR | No (salvo autorización explícita) | No |
| Cambiar `supabase/*.sql`, cifrado, auth, sync o CSP | Sí, con auditoría | No | No |
| Acceder a producción, Supabase real o secretos | No | No | No |

## 3. Git, Pull Requests y puerta de pruebas

- **Rama principal:** `main`, protegida. Solo el propietario fusiona.
- **Ramas de trabajo:** `claude/<tema>`, `codex/<tema>`, `gemini/<tema>`.
- **Nunca:** `push --force` a ramas ajenas, reescribir `main`, borrar ramas ajenas sin autorización del propietario, ni saltarse validaciones.
- **Commits:** en español, en imperativo, con el qué y el porqué. Un commit no mezcla temas sin relación.
- **Tamaño de PR:** un tema por PR, meta de **400 líneas** y máximo de **800 líneas**. Cambios de `supabase/*.sql`, cifrado, autenticación, sincronización o CSP nunca van mezclados con cambios de pantallas o refactorizaciones.
- **Puerta de pruebas obligatoria (sin paso de compilación):**
  1. Verificación de sintaxis ES Modules con `node --check` sobre `sw.js` y todos los archivos modificados en `js/` (excluyendo `js/vendor/`).
  2. Coherencia PWA: todo archivo nuevo o renombrado de la app debe estar listado en `ARCHIVOS` de `sw.js`, y `VERSION_APP` (`js/core/config.js`) debe coincidir con `VERSION` (`sw.js`, prefijo `clm-v`).
  3. Para carriles `codex/...`: ejecutar `.codex/verificar-carril.ps1 -Repo <worktree> -Base <sha>` con salida `0`.
  4. Para PRs de interfaz: cumplir la lista de `docs/reglas-de-diseno.md` §4 (incluidas capturas a 390 px, 820 px y 1100 px, sin desplazamiento horizontal y funcionamiento sin conexión).
  Si algo no se pudo correr, se declara el motivo explícitamente.
- **Sin commits tras anunciar:** un PR anunciado no recibe commits nuevos; lo que siga va en un PR nuevo.
- **Bibliotecas externas (`js/vendor/`):** el proyecto funciona 100 % sin internet ni bundler. No agregar dependencias externas ni CDNs; cualquier biblioteca en `js/vendor/` requiere justificación (qué resuelve, licencia, tamaño e impacto en `sw.js`).
- **Etiqueta `requiere-auditoria`:** obligatoria en todo PR que toque `supabase/`, `js/core/auth.js`, `js/core/cifrado.js`, `js/core/expedientes.js`, `js/core/permisos.js`, `js/core/kiosko.js`, `js/core/sync.js`, `js/core/db.js`, `sw.js`, CSP en HTML, coordinación (`AGENTS.md`) o `.codex/`.
- **Atribución:** todo PR lleva al final la atribución del agente autor y del auditor independiente.

## 4. Restricciones absolutas y formato de auditoría

- No tocar producción, instancias reales de Supabase ni servidores.
- No pedir, guardar ni escribir contraseñas, tokens, `service_role` ni llaves privadas en chat, código, registros o PRs. (El repositorio es público para GitHub Pages; solo `SUPABASE_ANON` y la huella PBKDF2 `CLAVE_DESARROLLO` son públicas por diseño).
- No incluir datos reales de usuarias (nombres reales, CURP, teléfonos ni firmas); usar exclusivamente datos ficticios.
- Comunicación separando **hechos comprobados**, **inferencias** y **propuestas**; juntar preguntas con recomendación.
- Cada hallazgo de auditoría lleva: **dónde** (archivo y línea), **qué está mal**, **por qué importa**, **severidad** (crítico, alto, medio, bajo), **tipo** (hecho comprobado o sospecha) y **propuesta**, cerrando con **veredicto** (*aprobable sin cambios*, *aprobable con ajustes* o *no aprobable*). Si falta el SHA base o la lista de archivos tocados, el auditor se detiene y no audita a ciegas; si hubo hallazgos críticos, altos o medios, exige una **segunda auditoría limpia** tras las correcciones.

## 5. Coordinación entre agentes

1. **Alcance escrito y aprobado** antes de lanzar tareas; instrucciones y salidas guardadas fuera del repositorio en UTF-8.
2. **Autorización para subir:** todo `git push` y apertura de PR requiere autorización del propietario.
3. **Worktrees aislados:** cada agente trabaja en su propia carpeta creada desde la base aprobada (`origin/main` en GitHub o `gitea/main` si se usa Gitea local) con `git worktree add` y se elimina (`git worktree remove`) al fusionar o descartar el PR.
4. **Codex CLI con sandbox nativo:** Codex trabaja exclusivamente con `--sandbox workspace-write` sin red (para programar, con `.codex/prompts/codex-apoyo.md`) o `--sandbox read-only` (para auditar, con `.codex/prompts/codex-auditor.md`). Prohibidos `--sandbox danger-full-access` y `--dangerously-bypass-approvals-and-sandbox`. El diff de cualquier agente se revisa antes de ejecutar pruebas fuera del sandbox. Cada rama (`claude/...`, `codex/...`, `gemini/...`) pertenece a su autor y nadie más agrega commits en ella.
5. **Auditoría verificable:** `git rev-parse HEAD` y `git status --porcelain` se comparan antes y después; la salida se archiva sin cambios en `docs/auditorias/` con su SHA-256, nota de archivo e instrucción enviada. Nunca usar `--dangerously-skip-permissions`.
6. **Grafo de código (`codebase-memory-mcp`):** usar `search_graph`, `trace_path`, `get_code_snippet`, `get_architecture` y `check_index_coverage` antes de recurrir a grep/glob para descubrimiento estructural.
7. **Modo Relevo Dual por límite de cuota (PROPUESTA — pendiente de aprobación del propietario):** solo rige si el propietario lo aprueba y lo activa al agotarse la cuota de Claude, volviendo al Modo Estándar al renovarse:
   - **Carril A:** Codex (`--sandbox workspace-write`) en `codex/<tema>` → Gemini (modo auditor, solo lectura) audita → Codex corrige → segunda auditoría limpia obligatoria si hubo hallazgos críticos, altos o medios → archivado por el propietario o agente distinto del autor → propietario aprueba y fusiona.
   - **Carril B:** Gemini (modo programador) en `gemini/<tema>` → Codex (`--sandbox read-only`) audita con instrucción fija aprobada por el propietario → Gemini corrige → segunda auditoría limpia obligatoria si hubo hallazgos críticos, altos o medios → archivado por el propietario o agente distinto del autor → propietario aprueba y fusiona.
   - **Auditoría limpia:** veredicto *aprobable sin cambios*, o únicamente hallazgos bajos aceptados por el propietario.
   - **Superficie crítica congelada sin Claude:** `supabase/*.sql`, `js/core/auth.js`, `js/core/cifrado.js`, `js/core/expedientes.js`, `js/core/permisos.js`, `js/core/kiosko.js`, `js/core/sync.js`, `js/core/db.js`, `js/core/config.js`, `sw.js`, CSP en HTML, `js/vendor/`, `AGENTS.md`, `.github/`, `.gitea/`, `.claude/` y `.codex/`.
   - **Revisión de regreso:** al volver Claude, revisa coherencia arquitectónica de lo fusionado en relevo; si detecta superficie congelada tocada, se detiene y reporta.
