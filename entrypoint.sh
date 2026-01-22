#!/bin/bash
set -e

# Railway poskytuje PORT proměnnou
PORT=${PORT:-8000}

# Zpracování konfiguračního souboru - nahrazení proměnných
echo "Configuring Indico..."

# Vytvoření konfigurace z template
envsubst < /opt/indico/etc/indico.conf.template > /opt/indico/etc/indico.conf

# Zajistíme, že adresáře existují
mkdir -p /opt/indico/archive
mkdir -p /opt/indico/log

# Kontrola, zda je databáze připravena
echo "Waiting for database..."
python3 -c "
import time
import psycopg2
import os

db_url = os.environ.get('DATABASE_URL', '')
max_retries = 30
retry_count = 0

while retry_count < max_retries:
    try:
        conn = psycopg2.connect(db_url)
        conn.close()
        print('Database is ready!')
        break
    except Exception as e:
        retry_count += 1
        print(f'Waiting for database... ({retry_count}/{max_retries})')
        time.sleep(2)
else:
    print('Could not connect to database!')
    exit(1)
"

# Inicializace DB pokud je potřeba (první spuštění)
if [ "$INDICO_INIT_DB" = "true" ]; then
    echo "Initializing database..."
    indico db prepare

    # Vytvoření admin uživatele pokud jsou zadané credentials
    if [ -n "$INDICO_ADMIN_EMAIL" ] && [ -n "$INDICO_ADMIN_PASSWORD" ]; then
        echo "Creating admin user..."
        indico admin create-user admin "$INDICO_ADMIN_EMAIL" --password "$INDICO_ADMIN_PASSWORD" || true
    fi
fi

# Spuštění migrace (pokud jsou nějaké pending)
echo "Running database migrations..."
indico db upgrade || true

echo "Starting Indico on port $PORT..."

# Spuštění uWSGI serveru
exec uwsgi --http 0.0.0.0:$PORT \
    --wsgi-file /opt/indico/web/indico.wsgi \
    --master \
    --processes 2 \
    --threads 2 \
    --buffer-size 32768 \
    --enable-threads \
    --vacuum \
    --single-interpreter \
    --die-on-term