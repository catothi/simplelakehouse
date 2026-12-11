# Remarks
This is a simple lakehouse for education purposes during the lecture "Big Data Concepts" – no production use.
It contains a Spark cluster (1 master + 5 workers), Delta Lake, two S3-compatible object stores (MinIO and RustFS) and Jupyter.

# Versions

| Component | Version | Note |
|-----------|---------|------|
| Apache Spark / PySpark | 4.2.0 | Scala 2.13, Java 21 |
| Delta Lake (delta-spark) | 4.4.1 | newest Delta release; supports Spark ≤ 4.2 (Spark 4.3 is not supported yet) |
| Hadoop (in Spark) / hadoop-aws | 3.5.0 | S3A connector for `s3a://` |
| AWS SDK v2 bundle | 2.35.4 | + `analyticsaccelerator-s3` 1.3.1 (required by hadoop-aws 3.5) |
| Python | 3.13 | same minor version in Jupyter (driver) and on the workers (executors) |
| Jupyter | `quay.io/jupyter/base-notebook:python-3.13` | the `jupyter/*` images on Docker Hub are no longer updated |
| MinIO | `RELEASE.2025-09-07T16-13-09Z` | last community Docker image published by MinIO |
| RustFS | 1.0.7 | S3-compatible object store written in Rust (Apache-2.0) |

All versions are defined as `ARG` at the top of `Dockerfile` (Spark) and `Dockerfile2` (Jupyter) and in `compose.yaml`.

# Installation

1. Step: `docker compose build`
2. Step: `docker compose up -d`
3. Step (stop): `docker compose down`

**Update an existing installation** (after `git pull` or a version change): the images must be rebuilt,
otherwise the old Spark/Python versions keep running:

```bash
docker compose down
docker compose build --pull
docker compose up -d
```

Your data in `hdfs/`, `minio-data/` and `rustfs-data/` is kept (bind mounts).

Place your notebooks and data in the `hdfs/` folder – it is mounted to `/hdfs` in all containers.

On **Linux** hosts the RustFS container runs as user 10001 – give it write access to its data folder once:
`sudo chown -R 10001:10001 rustfs-data`

# Services

| Service        | URL (host)                            | Inside the Docker network      | Login                         |
|----------------|---------------------------------------|--------------------------------|-------------------------------|
| Jupyter Lab    | http://localhost:8888                 | –                              | Token: `admin123admin`        |
| Spark Master   | http://localhost:8080                 | `spark://spark-master:7077`    | –                             |
| Spark App UI   | http://localhost:4040                 | –                              | (while a session runs)        |
| MinIO API      | http://localhost:9000                 | `http://minio-container:9000`  | `minioadmin` / `minioadmin`   |
| MinIO Console  | http://localhost:9001                 | –                              | `minioadmin` / `minioadmin`   |
| RustFS API     | http://localhost:9100                 | `http://rustfs-container:9000` | `rustfsadmin` / `rustfsadmin` |
| RustFS Console | http://localhost:9101/rustfs/console/ | –                              | `rustfsadmin` / `rustfsadmin` |

# Spark with Delta Lake and S3 (MinIO / RustFS)

The S3A and Delta jars are already part of both images – no `--packages` or `extraClassPath` is needed.
Example (MinIO as default store; buckets configured under `fs.s3a.bucket.<name>.*` live on RustFS):

```python
from pyspark.sql import SparkSession
from delta import configure_spark_with_delta_pip

builder = (
    SparkSession.builder.appName("demo")
    .master("spark://spark-master:7077")
    .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension")
    .config("spark.sql.catalog.spark_catalog", "org.apache.spark.sql.delta.catalog.DeltaCatalog")
    .config("spark.hadoop.fs.s3a.path.style.access", "true")
    .config("spark.hadoop.fs.s3a.connection.ssl.enabled", "false")
    # default: MinIO
    .config("spark.hadoop.fs.s3a.endpoint", "http://minio-container:9000")
    .config("spark.hadoop.fs.s3a.access.key", "minioadmin")
    .config("spark.hadoop.fs.s3a.secret.key", "minioadmin")
    # bucket "mybucket" on RustFS
    .config("spark.hadoop.fs.s3a.bucket.mybucket.endpoint", "http://rustfs-container:9000")
    .config("spark.hadoop.fs.s3a.bucket.mybucket.access.key", "rustfsadmin")
    .config("spark.hadoop.fs.s3a.bucket.mybucket.secret.key", "rustfsadmin")
)
spark = configure_spark_with_delta_pip(builder).getOrCreate()
```

Notes:
- Only one Spark session at a time gets cores on the cluster – call `spark.stop()` at the end of a notebook.
- S3 Select works on both stores, but the name of an unnamed aggregate differs (MinIO: `_1`, RustFS: `count(*)`) – use an alias (`COUNT(*) AS n`).
