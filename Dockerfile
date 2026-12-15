# Sitio estático servido con nginx. Sin compilación: se copian los archivos de la app tal cual.
FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html panel.html verificar.html manifest.webmanifest sw.js /usr/share/nginx/html/
COPY assets /usr/share/nginx/html/assets
COPY css /usr/share/nginx/html/css
COPY fonts /usr/share/nginx/html/fonts
COPY icons /usr/share/nginx/html/icons
COPY js /usr/share/nginx/html/js
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1/index.html >/dev/null || exit 1
