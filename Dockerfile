# Indico pro Railway
FROM getindico/indico:latest

# Proměnné pro Railway
ENV INDICO_VIRTUALENV="/opt/indico/.venv"
ENV PATH="/opt/indico/.venv/bin:$PATH"

# Kopírujeme vlastní konfiguraci
COPY indico.conf.template /opt/indico/etc/indico.conf.template
COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

# Railway používá PORT proměnnou
EXPOSE ${PORT:-8000}

ENTRYPOINT ["/entrypoint.sh"]
