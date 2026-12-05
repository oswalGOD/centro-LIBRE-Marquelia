<!--
Plantilla de PR multiagente · Centro LIBRE Marquelia.
Un tema por PR, meta de 400 líneas y máximo de 800.
Lo que no aplique, márquelo "No aplica" con el motivo.
-->

## Qué cambia

## Por qué

## Cómo se probó

<!-- Resultado de node --check, coherencia sw.js/config.js, verificar-carril.ps1 y pruebas manuales sin conexión. -->

## Riesgos

## Capturas

<!-- Obligatorias si cambia pantallas: 390 px, 820 px y 1100 px (docs/reglas-de-diseno.md §4). -->

## Reglas que toca

## ¿Cambia el diseño documental?

## Documentos afectados

## Bibliotecas nuevas (`js/vendor/`)

<!-- Por cada una: qué resuelve, licencia, tamaño e inclusión en sw.js. -->

## Auditoría

- [ ] Cambia `supabase/`, cifrado, auth, permisos, kiosko, sync, `db.js`, `sw.js`, CSP, `AGENTS.md` o `.codex/`: lleva etiqueta `requiere-auditoria` y revisión independiente antes de fusionarse.
- Informe archivado / SHA-256 (si aplica):

## Comprobaciones

- [ ] Un solo tema; meta de 400 líneas y máximo de 800.
- [ ] Sin secretos, `.env`, respaldos, datos reales de usuarias ni binarios no autorizados.
- [ ] Cambios en SQL, seguridad o sincronización no van mezclados con pantallas o refactorizaciones.
- [ ] Si se agregaron/renombraron archivos de la app, están en `ARCHIVOS` de `sw.js` y coincide `VERSION_APP` (`js/core/config.js`) con `VERSION` (`sw.js`).
- [ ] Funciona sin conexión y cumple `docs/reglas-de-diseno.md` (si toca UI).
- [ ] No se agregan commits nuevos tras anunciar el PR salvo indicación del propietario.

## Fusión

Solo la hace el propietario.

<!-- Atribución del agente autor y del auditor independiente. -->
