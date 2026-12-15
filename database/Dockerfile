# UCM database image: official MySQL 8.0 with the app schema built in.
# The root password is NOT stored in the image. Pass MYSQL_ROOT_PASSWORD at runtime
# (compose reads it from .env, Jenkins from the ucm-mysql-root-password credential).
FROM mysql:8.0

ENV MYSQL_DATABASE=club_management

# Scripts in this folder run once, when the container starts with an empty data volume
COPY init/ /docker-entrypoint-initdb.d/

EXPOSE 3306
