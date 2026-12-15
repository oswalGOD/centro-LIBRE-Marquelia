# Despliegue en el VPS de Contabo con Dokploy

El repositorio es privado y la app se publica desde el VPS con [Dokploy](https://dokploy.com). Se construye con el `Dockerfile` de la raíz (nginx sirve los archivos estáticos; no hay compilación).

## 1. Dominio (Nubox)
En el DNS del dominio, crear un registro **A** del subdominio elegido (por ejemplo `app`) hacia la IP del VPS. Esperar a que propague.

## 2. Acceso de Dokploy al repositorio privado
Opción recomendada: **llave de despliegue de solo lectura**.
1. En Dokploy, al crear la aplicación con origen **Git**, copiar la llave pública SSH que muestra.
2. En GitHub: repositorio → Settings → Deploy keys → Add deploy key, pegar la llave y **dejar sin marcar** «Allow write access».
3. URL del repositorio en Dokploy: `git@github.com:oswalGOD/centro-LIBRE-Marquelia.git`, rama `main`.

(Alternativa: instalar la GitHub App de Dokploy limitada a este solo repositorio.)

## 3. Aplicación en Dokploy
1. Proyecto → Create Service → **Application**.
2. Provider: Git (SSH). Build Type: **Dockerfile** (ruta `./Dockerfile`, contexto `.`).
3. Domains: el subdominio, puerto contenedor **80**, HTTPS activado (Let's Encrypt).
4. Activar **Auto Deploy** (webhook) para que se actualice al fusionar a `main`. En GitHub: Settings → Webhooks, con la URL que da Dokploy.
5. Límites de recursos (Advanced): por ejemplo 128 MB de memoria y 0.25 CPU; es un sitio estático.
6. Deploy.

## 4. Después de comprobar que funciona
1. Probar la nueva dirección en iPad y celular (instalar la PWA, sincronizar, imprimir, escanear QR de constancia).
2. En Supabase → Authentication → URL Configuration, agregar la nueva dirección si aplica.
3. Los QR de constancias ya impresas apuntan a la dirección de GitHub Pages: mientras existan, dejar GitHub Pages activo o mantener un aviso allí. Las constancias nuevas usarán la dirección nueva (se arman con la dirección desde donde se emiten).
4. Solo entonces: GitHub → Settings → Pages → desactivar, y Settings → General → Change visibility → **Private**. (Lo hace el propietario.)

## Notas
- Las usuarias que tengan la PWA instalada desde la dirección anterior deben instalar la nueva; los datos se recuperan al sincronizar con la cuenta del Centro.
- El panel del desarrollador consulta la API pública de GitHub para mostrar el estado de «Mantener Supabase activo»; con repositorio privado esa consulta mostrará «No fue posible consultar GitHub». El resto del panel funciona igual. La tarea sigue corriendo en GitHub Actions (consultar en la pestaña Actions).
- `sw.js`, los HTML y el manifiesto se sirven con `Cache-Control: no-cache` (ver `nginx.conf`) para que las actualizaciones lleguen a los dispositivos.
