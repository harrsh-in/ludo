# The image of the database, as pg_dump must not be older than the server. Set in docker-compose.yml.
ARG POSTGRES_IMAGE
FROM $POSTGRES_IMAGE
RUN apk add --no-cache restic
COPY backup.sh /usr/local/bin/backup
USER postgres
ENTRYPOINT []
CMD ["sh", "-c", "while true; do if backup; then sleep 86400; else sleep 600; fi; done"]
