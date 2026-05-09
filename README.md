# AGE PostgreSQL 18 with pgvector

Docker image based on `apache/age:release_PG18_1.7.0` with `pgvector v0.8.1` installed.

Published image:

```text
ghcr.io/riskihajar/age-pgvector:latest
ghcr.io/riskihajar/age-pgvector:release_PG18_1.7.0
ghcr.io/riskihajar/age-pgvector:pg18-age1.7.0-vector0.8.1
```

## Usage

```bash
docker run --name age-pgvector \
  -e POSTGRES_PASSWORD=postgres \
  -p 5432:5432 \
  ghcr.io/riskihajar/age-pgvector:release_PG18_1.7.0
```

Connect with `psql`:

```bash
docker exec -it age-pgvector psql -U postgres
```

Check extensions:

```sql
SELECT extname, extversion
FROM pg_extension
WHERE extname IN ('age', 'vector');

SELECT vector_dims('[1,2,3]'::vector);
```

## Fresh Database Initialization

This image includes `docker/initdb/10-age-vector.sql`, which runs during first database initialization and creates both extensions:

```sql
CREATE EXTENSION IF NOT EXISTS age;
CREATE EXTENSION IF NOT EXISTS vector;

LOAD 'age';
SET search_path = ag_catalog, "$user", public;
```

The init script only runs when PostgreSQL creates a new data directory. If you mount an existing volume, create the extensions manually in the target database.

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

## GHCR Auto Build

GitHub Actions builds the image and publishes it to GitHub Container Registry on:

- Push to `main`
- Push tags matching `v*`
- Manual `workflow_dispatch`

Pull requests build the image without pushing it.

If the package is private by default, open the package settings in GitHub and change the visibility to public if needed.
