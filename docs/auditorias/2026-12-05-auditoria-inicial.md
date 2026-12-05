# Auditoría inicial del código · Centro LIBRE Marquelia

- **Fecha:** 2026-12-05
- **Commit auditado (HEAD base):** `5756710` (`main`, versión `0.49.0`)
- **Alcance:** Arquitectura PWA, `sw.js`, políticas CSP (`index.html`, `panel.html`, `verificar.html`), núcleo (`js/app.js`, `js/panel.js`, `js/verificar.js`, `js/core/auth.js`, `cifrado.js`, `expedientes.js`, `db.js`, `sync.js`, `permisos.js`, `kiosko.js`, `duplicados.js`, `verificacion.js`, `casos.js`, `citas.js`, `canalizaciones.js`, `bitacora.js`), módulos clave (`actividades.js`, `ajustes.js`, `captura.js`, `desarrollo.js`, `perfiles.js`, `casos.js`, `citas.js`) y scripts SQL (`supabase/*.sql`).
- **Índice de grafo (`codebase-memory-mcp`):** proyecto `D-Documentos-GitHub-centro-LIBRE-Marquelia` (1,027 nodos, 4,548 aristas, generación `2026-12-05T07:18:02Z`). Los rangos de parseo parcial en `supabase/*.sql` se verificaron leyendo los archivos SQL completos.

---

## 1. Hechos comprobados

### Fortalezas verificadas
- **CSP estricta y sin CDNs:** `index.html`, `panel.html` y `verificar.html` restringen `script-src 'self'`, `object-src 'none'`, `base-uri 'self'` y `connect-src` limitado al proyecto de Supabase (y `api.github.com` solo en `panel.html`).
- **Escapado sistemático de HTML:** el helper `esc()` en `js/core/ui.js` (93 llamadas) se usa de forma consistente en plantillas; no se detectaron usos de `eval`, `new Function`, `document.write` ni inyecciones XSS evidentes en los archivos inspeccionados.
- **Separación de cuentas y SQL defensivo:** `supabase/blindaje.sql`, `panel-desarrollo.sql`, `evidencias.sql` y `verificacion.sql` usan RLS, `security definer` con `set search_path = ''`, validación de tamaño y prohibición explícita de reutilizar la cuenta del Centro como cuenta de desarrollo.
- **Cobertura completa del Service Worker:** todos los módulos activos de la app en `js/`, `css/`, `assets/`, `fonts/` e `icons/` están listados en `ARCHIVOS` de `sw.js`, y `VERSION_APP` (`0.49.0`) coincide con `VERSION` (`clm-v0.49.0`).

---

### Hallazgos

#### H-01 · `supabase/casos.sql` sobrescribe y desactiva el cifrado obligatorio de `citas` si se ejecuta después de `supabase/citas.sql`
- **Dónde:** `supabase/casos.sql:22-33` y `supabase/citas.sql:11-12`
- **Qué está mal:** `citas.sql` afirma en su comentario que *"puede ejecutarse antes o después de `casos.sql`"*, y `casos.sql` afirma *"Es seguro volver a ejecutarlo"*. Sin embargo, ambos scripts definen `create or replace function public.registros_exige_cifrado()`. Ejecutar `casos.sql` después de `citas.sql` reemplaza la función por la versión que solo valida `('casos', 'notasCaso')`, dejando `'citas'` sin validación en el servidor.
- **Por qué importa:** Si se re-ejecuta `casos.sql` durante mantenimiento, se elimina silenciosamente la barrera del servidor que impide subir motivos/lugares de citas en texto claro.
- **Severidad:** **Alto**
- **Tipo:** Hecho comprobado
- **Propuesta:** Separar la función y el trigger de citas en `public.registros_exige_cifrado_citas()` (siguiendo el patrón independiente de `supabase/canalizaciones.sql`), o actualizar `casos.sql` para que no pise la cobertura de `citas`.

#### H-02 · El modo captura (kiosko) no bloquea las claves de expedientes en memoria ni cierra la sesión activa al activarse
- **Dónde:** `js/modulos/actividades.js:483-486` y `js/core/kiosko.js:15-17`
- **Qué está mal:** Al activar el modo captura (`kiosko.activar(yo, a.id)`), la app navega a `#/captura` sin llamar a `expedientes.bloquear()` ni a `cerrarSesion()`. Las llaves AES/RSA descifradas permanecen en memoria RAM (`llaves` y `par` en `js/core/expedientes.js`) y `localStorage["clm-sesion"]` permanece vigente mientras la tableta está en manos de las usuarias.
- **Por qué importa:** Reduce el aislamiento del modo captura: si alguien logra abrir DevTools o eliminar `clm-kiosko` del almacenamiento local antes de que expire la sesión, la sesión del perfil (incluida la Coordinadora) seguiría viva y sus expedientes desbloqueados en memoria.
- **Severidad:** **Alto**
- **Tipo:** Hecho comprobado
- **Propuesta:** Invocar `expedientes.bloquear()` y `cerrarSesion()` inmediatamente al activar el modo captura (al salir con PIN, `pedirPinSalida` en `js/app.js:114-116` ya vuelve a desbloquear e iniciar sesión).

#### H-03 · Sincronización: paginación por `offset` en `recibir()` y comparación estricta en `enviar()` / `porEnviar()`
- **Dónde:** `js/core/sync.js:210-227`, `js/core/sync.js:279-294` y `js/core/db.js:238-241`
- **Qué está mal:**
  1. `recibir()` pagina con `offset=${pagina * LOTE}` ordenado por `recibido.asc,almacen.asc,id.asc`. Si llegan escrituras concurrentes durante una descarga multi-página (>200 registros, p. ej. descarga inicial o tras restaurar respaldo), el desplazamiento por `offset` puede omitir filas.
  2. `enviar()` fija `inicio = Date.now()` antes de subir y luego guarda `ultimoEnvio = inicio`, mientras `porEnviar()` filtra `r.actualizado > desde` (estricto vía `IDBKeyRange.lowerBound(desde, true)`). Si un registro se guarda en el mismo milisegundo (`actualizado === inicio`) o si el reloj local retrocede ligeramente (ajuste NTP), el cambio queda sin enviarse hasta que se ejecute manualmente «Volver a enviar todo».
- **Por qué importa:** Puede provocar divergencias silenciosas entre tabletas y la nube.
- **Severidad:** **Alto**
- **Tipo:** Hecho comprobado
- **Propuesta:** Sustituir `offset` por paginación *keyset* usando el último `(recibido, almacen, id)` procesado, y en envío usar un marcador explícito de pendiente o `ultimoEnvio` con margen de seguridad (`>=` filtrando `_recibido`).

#### H-04 · `js/modulos/ajustes.js` no captura `codigo === "BLOQUEADOS"` ni aplica bloqueo por intentos fallidos al cambiar el propio PIN
- **Dónde:** `js/modulos/ajustes.js:244-254`
- **Qué está mal:**
  1. Si el usuario recarga la app (sesión vigente en `localStorage`, pero llaves de `expedientes` borradas de RAM) y entra a **Ajustes → Mi PIN**, `cambiarPin(yo, nuevo)` lanza `{ codigo: "BLOQUEADOS" }` sin `try/catch`, fallando en silencio en la UI.
  2. La verificación de `pinActual` con `verificarPin(yo, actual)` no consulta `esperaPin()` ni registra `pinFallido()`, permitiendo intentos ilimitados de fuerza bruta sobre un PIN de 4–6 dígitos desde una sesión abierta.
- **Por qué importa:** Rompe el flujo legítimo de cambio de PIN tras recargar y abre una vía sin límite de intentos para adivinar el PIN actual.
- **Severidad:** **Medio**
- **Tipo:** Hecho comprobado
- **Propuesta:** Aplicar `esperaPin()` / `pinFallido()` / `pinCorrecto()` en el cambio de PIN, desbloquear `expedientes.desbloquear(yo, actual)` tras verificar el PIN actual antes de llamar `cambiarPin(yo, nuevo)`, y capturar errores mostrando aviso claro.

#### H-05 · `js/panel.js` solo muestra 5 de los 10 almacenes sincronizados
- **Dónde:** `js/panel.js:17` frente a `js/core/sync.js:17`
- **Qué está mal:** `NOMBRES` en `panel.js` incluye solo `perfiles`, `usuarias`, `actividades`, `asistencias` y `evidencias`, omitiendo `casos`, `notasCaso`, `instituciones`, `canalizaciones` y `citas`.
- **Por qué importa:** El panel del desarrollador oculta desincronizaciones en los 5 módulos más recientes, mostrando «Todo bien» aunque haya diferencias entre tableta y nube.
- **Severidad:** **Medio**
- **Tipo:** Hecho comprobado
- **Propuesta:** Agregar `casos`, `notasCaso`, `instituciones`, `canalizaciones` y `citas` a `NOMBRES` en `js/panel.js`.

#### H-06 · `js/modulos/desarrollo.js`: bloqueo de intentos solo en RAM y sesión de desarrollo no limpiada al salir
- **Dónde:** `js/modulos/desarrollo.js:14-16` y `js/modulos/desarrollo.js:185-201`
- **Qué está mal:** `fallos` y `bloqueoHasta` se pierden al recargar la página, y `clm-desarrollo-hasta` en `sessionStorage` no se elimina al cerrar sesión (`cerrarSesion()` en `js/core/auth.js:90-92`).
- **Por qué importa:** Cualquier recarga reinicia el límite de 5 intentos y otra Coordinadora en la misma pestaña hereda el acceso abierto durante 15 minutos.
- **Severidad:** **Medio**
- **Tipo:** Hecho comprobado
- **Propuesta:** Persistir el bloqueo de intentos en `localStorage` (igual que `clm-intentos`) y limpiar `clm-desarrollo-hasta` dentro de `cerrarSesion()`.

#### H-07 · `js/core/cifrado.js`: `sobre.iteraciones` sin validación de rango al descifrar respaldos
- **Dónde:** `js/core/cifrado.js:30-36`
- **Qué está mal:** `descifrar()` pasa `sobre.iteraciones` directamente del JSON importado a `crypto.subtle.deriveKey()` sin validar que sea un entero dentro de un rango seguro (p. ej. `100000` a `2000000`).
- **Por qué importa:** Un archivo manipulado con `iteraciones` muy altas puede congelar el navegador (DoS) y uno con valor inválido devuelve un mensaje engañoso de contraseña incorrecta.
- **Severidad:** **Medio**
- **Tipo:** Hecho comprobado
- **Propuesta:** Validar `Number.isInteger(sobre.iteraciones) && sobre.iteraciones >= 100000 && sobre.iteraciones <= 2000000` antes de derivar la clave.

#### H-08 · `sw.js`: fallback de navegación offline sirve `index.html` para `panel.html` y `verificar.html`
- **Dónde:** `sw.js:118`
- **Qué está mal:** Ante un fallo de red en navegación (`e.request.mode === "navigate"`), devuelve `caches.match("index.html")` sin comprobar si la ruta solicitada era `panel.html` o `verificar.html`.
- **Por qué importa:** Produce comportamiento confuso al abrir `panel.html` o `verificar.html` sin conexión (carga la app principal bajo otra URL).
- **Severidad:** **Bajo**
- **Tipo:** Hecho comprobado
- **Propuesta:** Devolver `Response.error()` cuando `new URL(e.request.url).pathname` termine en `/panel.html` o `/verificar.html`.

#### H-09 · Desfases menores en documentación y textos de ayuda
- **Dónde:** `README.md:9`, `README.md:64`, `js/modulos/perfiles.js:44` frente a `js/core/permisos.js:2` y `js/core/auth.js:11`
- **Qué está mal:**
  1. `README.md:9` y `js/modulos/perfiles.js:44` indican que la Coordinadora ve todas las actividades, cuando `js/core/permisos.js:10-11` restringe las actividades a `curso || creadaPor || facilitadoraId` (con Agenda común).
  2. `README.md:64` indica 30 minutos de inactividad predeterminada, pero `js/core/auth.js:11` fija `INACTIVIDAD_PREDETERMINADA = 15`.
- **Por qué importa:** Genera expectativas incorrectas para la Coordinadora y contradice las reglas de consistencia documental.
- **Severidad:** **Bajo**
- **Tipo:** Hecho comprobado
- **Propuesta:** Alinear `README.md` y el texto de ayuda en `js/modulos/perfiles.js` con el comportamiento real vigente.

---

## 2. Inferencias

- **Fortaleza criptográfica del PIN frente a ataques offline:** dado que todos los dispositivos comparten la misma cuenta de Supabase y los hashes PBKDF2 (120,000 iteraciones) de los PIN viajan en la tabla `registros`, un PIN de 4 dígitos (10,000 combinaciones) podría probarse fuera de línea en minutos si alguien extrae un respaldo sin cifrar antiguo o compromete la cuenta del Centro. Conviene recomendar PIN de **6 dígitos** para perfiles que manejen expedientes confidenciales (`Psicóloga`, `Abogada`, `Coordinadora`).
- **Validación visual pendiente:** no se ejecutó una sesión de navegador en vivo ni se tomaron capturas a 390 px, 820 px y 1100 px en esta auditoría estática; cualquier futuro PR de interfaz deberá cumplir `docs/reglas-de-diseno.md` §4.

---

## 3. Propuestas (plan sugerido por PRs acotados)

1. **PR 1 (`requiere-auditoria`, Claude + auditoría Codex):** corregir **H-01** (`supabase/casos.sql` y `supabase/citas.sql`) y **H-02** (bloquear expedientes y cerrar sesión al activar modo captura).
2. **PR 2 (`requiere-auditoria`, Claude + auditoría Codex):** corregir **H-04** (`ajustes.js` cambio de PIN), **H-06** (`desarrollo.js`) y **H-07** (`cifrado.js`).
3. **PR 3 (`requiere-auditoria`, Claude + auditoría Codex):** mejorar **H-03** (paginación *keyset* en `sync.js` y manejo de borde en `ultimoEnvio`).
4. **PR 4 (Codex apoyo + auditoría Gemini):** corregir **H-05** (`panel.js`), **H-08** (`sw.js` con autorización) y **H-09** (`README.md` y texto en `perfiles.js`).

---

## Veredicto

**Aprobable con ajustes** (la base actual es sólida, limpia y bien pensada en seguridad/offline, pero presenta **3 hallazgos altos** y **4 medios** que conviene atender en PRs dedicados antes de escalar el uso con expedientes confidenciales; tras corregir hallazgos altos o medios se exige una **segunda auditoría limpia**).
