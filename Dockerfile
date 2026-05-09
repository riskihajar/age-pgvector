ARG AGE_IMAGE=apache/age:release_PG18_1.7.0
ARG PG_MAJOR=18

FROM ${AGE_IMAGE} AS builder

ARG PG_MAJOR
ARG PGVECTOR_VERSION=v0.8.1

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        git \
        postgresql-server-dev-${PG_MAJOR} \
    && git clone --branch ${PGVECTOR_VERSION} --depth 1 https://github.com/pgvector/pgvector.git /tmp/pgvector \
    && make -C /tmp/pgvector OPTFLAGS="" \
    && make -C /tmp/pgvector install OPTFLAGS="" \
    && rm -rf /tmp/pgvector /var/lib/apt/lists/*

FROM ${AGE_IMAGE}

ARG PG_MAJOR

USER root

COPY --from=builder /usr/lib/postgresql/${PG_MAJOR}/lib/vector.so /usr/lib/postgresql/${PG_MAJOR}/lib/vector.so
COPY --from=builder /usr/lib/postgresql/${PG_MAJOR}/lib/bitcode/vector /usr/lib/postgresql/${PG_MAJOR}/lib/bitcode/vector
COPY --from=builder /usr/lib/postgresql/${PG_MAJOR}/lib/bitcode/vector.index.bc /usr/lib/postgresql/${PG_MAJOR}/lib/bitcode/vector.index.bc
COPY --from=builder /usr/share/postgresql/${PG_MAJOR}/extension/vector* /usr/share/postgresql/${PG_MAJOR}/extension/
COPY docker/initdb/10-age-vector.sql /docker-entrypoint-initdb.d/10-age-vector.sql

USER postgres
