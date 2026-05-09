<br>

<p align="center">
  <a href="https://age.apache.org/">
    <img src="https://age.apache.org/age-manual/master/_static/logo.png" width="28%" alt="Apache AGE">
  </a>
</p>

<h1 align="center">AGE PostgreSQL 18 + pgvector</h1>

<h3 align="center">
  Graph database + vector search in one PostgreSQL image
</h3>

<p align="center">
  <a href="https://github.com/apache/age">
    <img src="https://img.shields.io/badge/Apache%20AGE-1.7.0-FFA500?labelColor=gray&style=flat" alt="Apache AGE 1.7.0">
  </a>
  &nbsp;
  <a href="https://www.postgresql.org/docs/18/index.html">
    <img src="https://img.shields.io/badge/PostgreSQL-18-336791?labelColor=gray&style=flat" alt="PostgreSQL 18">
  </a>
  &nbsp;
  <a href="https://github.com/pgvector/pgvector">
    <img src="https://img.shields.io/badge/pgvector-0.8.1-3A7CA5?labelColor=gray&style=flat" alt="pgvector 0.8.1">
  </a>
  &nbsp;
  <a href="https://github.com/riskihajar/age-pgvector/pkgs/container/age-pgvector">
    <img src="https://img.shields.io/badge/GHCR-age--pgvector-24292f?labelColor=gray&style=flat&logo=github" alt="GHCR package">
  </a>
  &nbsp;
  <a href="https://github.com/riskihajar/age-pgvector/actions/workflows/docker-publish.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/riskihajar/age-pgvector/docker-publish.yml?branch=main&label=build" alt="Build status">
  </a>
</p>

<br>

This repository publishes a Docker image based on `apache/age:release_PG18_1.7.0` with `pgvector v0.8.1` installed. It is useful when you want PostgreSQL 18 to handle relational data, graph data, and vector similarity search in the same database.

## What Is Included?

- **Apache AGE 1.7.0** for graph data and openCypher queries on PostgreSQL.
- **PostgreSQL 18** from the official Apache AGE Docker release image.
- **pgvector 0.8.1** compiled from source for vector embeddings and similarity search.
- **Fresh database bootstrap** that enables `age` and `vector` automatically.
- **GHCR auto-publish** using GitHub Actions and Docker Buildx.
- **Multi-platform image** for `linux/amd64` and `linux/arm64`.

## Image Tags

```text
ghcr.io/riskihajar/age-pgvector:latest
ghcr.io/riskihajar/age-pgvector:release_PG18_1.7.0
ghcr.io/riskihajar/age-pgvector:pg18-age1.7.0-vector0.8.1
```

## Quick Start

Pull and run the image:

```bash
docker run --name age-pgvector \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=postgres \
  -p 5432:5432 \
  -d \
  ghcr.io/riskihajar/age-pgvector:release_PG18_1.7.0
```

Enter `psql`:

```bash
docker exec -it age-pgvector psql -U postgres -d postgres
```

Verify the installed extensions:

```sql
SELECT extname, extversion
FROM pg_extension
WHERE extname IN ('age', 'vector')
ORDER BY extname;
```

Expected result:

```text
 extname | extversion
---------+------------
 age     | 1.7.0
 vector  | 0.8.1
```

## Try pgvector

Create a table with an embedding column:

```sql
CREATE TABLE documents (
  id bigserial PRIMARY KEY,
  title text NOT NULL,
  embedding vector(3) NOT NULL
);

INSERT INTO documents (title, embedding) VALUES
  ('Graph databases', '[0.10, 0.20, 0.30]'),
  ('Vector search', '[0.12, 0.19, 0.29]'),
  ('Relational data', '[0.80, 0.10, 0.05]');

SELECT title, embedding <-> '[0.11, 0.20, 0.31]'::vector AS distance
FROM documents
ORDER BY distance
LIMIT 2;
```

Add an HNSW index for approximate nearest neighbor search:

```sql
CREATE INDEX documents_embedding_hnsw_idx
ON documents
USING hnsw (embedding vector_l2_ops);
```

## Try Apache AGE

For every AGE session, load AGE and set the search path:

```sql
LOAD 'age';
SET search_path = ag_catalog, "$user", public;
```

Create a graph:

```sql
SELECT create_graph('knowledge_graph');
```

Create vertices:

```sql
SELECT *
FROM cypher('knowledge_graph', $$
  CREATE (:Topic {name: 'Apache AGE'}),
         (:Topic {name: 'pgvector'}),
         (:Topic {name: 'PostgreSQL 18'})
$$) AS (v agtype);
```

Create relationships:

```sql
SELECT *
FROM cypher('knowledge_graph', $$
  MATCH (age:Topic {name: 'Apache AGE'}),
        (pg:Topic {name: 'PostgreSQL 18'}),
        (vector:Topic {name: 'pgvector'})
  CREATE (age)-[:RUNS_ON]->(pg),
         (vector)-[:EXTENDS]->(pg)
$$) AS (e agtype);
```

Query the graph:

```sql
SELECT *
FROM cypher('knowledge_graph', $$
  MATCH (a)-[r]->(b)
  RETURN a.name, type(r), b.name
$$) AS (source agtype, relation agtype, target agtype);
```

## Fresh Database Initialization

This image includes `docker/initdb/10-age-vector.sql`, which runs when PostgreSQL initializes a new data directory:

```sql
CREATE EXTENSION IF NOT EXISTS age;
CREATE EXTENSION IF NOT EXISTS vector;

LOAD 'age';
SET search_path = ag_catalog, "$user", public;
```

The init script only runs on first startup with an empty PostgreSQL data directory. If you mount an existing volume, create the extensions manually in each target database:

```sql
CREATE EXTENSION IF NOT EXISTS age;
CREATE EXTENSION IF NOT EXISTS vector;
```

## Docker Compose

```yaml
services:
  postgres:
    image: ghcr.io/riskihajar/age-pgvector:release_PG18_1.7.0
    container_name: age-pgvector
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
      POSTGRES_DB: postgres
    ports:
      - "5432:5432"
    volumes:
      - age_pgvector_data:/var/lib/postgresql

volumes:
  age_pgvector_data:
```

## Build Locally

```bash
docker build -t age-pgvector:local .
```

Optional build arguments:

```bash
docker build \
  --build-arg AGE_IMAGE=apache/age:release_PG18_1.7.0 \
  --build-arg PG_MAJOR=18 \
  --build-arg PGVECTOR_VERSION=v0.8.1 \
  -t age-pgvector:local .
```

Run a quick local smoke test:

```bash
docker run --name age-pgvector-test \
  -e POSTGRES_PASSWORD=postgres \
  -d \
  age-pgvector:local

docker exec -it age-pgvector-test psql -U postgres -d postgres \
  -c "SELECT extname, extversion FROM pg_extension WHERE extname IN ('age', 'vector') ORDER BY extname;" \
  -c "SELECT vector_dims('[1,2,3]'::vector);"
```

## GHCR Auto Build

GitHub Actions builds and publishes the image to GitHub Container Registry on:

- Push to `main`
- Push tags matching `v*`
- Manual `workflow_dispatch`

Pull requests build the image without pushing it.

If the package is private by default, open the package settings in GitHub and change the visibility to public if needed.

## Notes for Non-Autocommit Clients

AGE graph creation and graph mutations are transactional PostgreSQL writes. If your client disables autocommit, commit after AGE DDL-like calls such as `create_graph`, `create_vlabel`, `create_elabel`, `drop_graph`, or Cypher writes.

```sql
LOAD 'age';
SET search_path = ag_catalog, "$user", public;
SELECT create_graph('knowledge_graph');
COMMIT;
```

## References

- [Apache AGE](https://github.com/apache/age)
- [Apache AGE documentation](https://age.apache.org/age-manual/master/index.html)
- [pgvector](https://github.com/pgvector/pgvector)
- [PostgreSQL 18 documentation](https://www.postgresql.org/docs/18/index.html)
