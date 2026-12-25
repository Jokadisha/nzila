include fastcgi_params;
fastcgi_param SCRIPT_FILENAME /srv/public/index.php;
fastcgi_pass nzila-app:9000;
fastcgi_read_timeout 12s;
add_header Cache-Control no-store always;
# Transmettre le port réellement écouté sans utiliser le Host fourni.
fastcgi_param NZILA_LISTENER $server_port;
# Utiliser exclusivement la valeur écrasée par Caddy sur la passerelle locale.
fastcgi_param NZILA_CERT $http_x_nzila_certificate;
