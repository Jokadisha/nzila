include fastcgi_params;
fastcgi_param SCRIPT_FILENAME /srv/public/index.php;
fastcgi_pass nzila-app:9000;
fastcgi_read_timeout 12s;
add_header Cache-Control no-store always;
