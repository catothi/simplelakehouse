# Remarks
This is a simple lakehouse including a Spark Cluster (Spark 4.0.0, 1 master + 5 workers), Single Node Minio, Jupyter and relevant Delta Lake jars (Delta 4.0.0) used for education purpose during the lecture "Big Data Concepts". No production use.


# Installation

1. Step: `docker compose build`
2. Step: `docker compose up -d`
3. Step: `docker compose down`

To delete volumes run `docker compose down -v`

Place your notebooks and data in the `hdfs/` folder – it is mounted to `/hdfs` in all containers.


# Services

| Service      | URL                    | Login                      |
|--------------|------------------------|----------------------------|
| Jupyter Lab  | http://localhost:8888  | Token: `admin123admin`     |
| Spark Master | http://localhost:8080  | –                          |
| Spark App UI | http://localhost:4040  | (while a session runs)     |
| MinIO        | http://localhost:9001  | `minioadmin` / `minioadmin`|

Spark master URL from Jupyter: `spark://spark-master:7077`
