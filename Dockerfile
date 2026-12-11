# Dockerfile – Spark master and workers
# Versions must fit together:
#   Spark 4.2.0  <->  Delta Lake 4.4.1 (delta-spark 4.4.1 supports pyspark <= 4.2.0)
#   Spark 4.2.0 ships Hadoop 3.5.0  ->  hadoop-aws 3.5.0  ->  AWS SDK v2 bundle 2.35.4
#                                       + analyticsaccelerator-s3 1.3.1 (new compile dependency of hadoop-aws 3.5)
#   Python on the executors must have the same minor version as in Jupyter (3.13)
FROM apache/spark:4.2.0-scala2.13-java21-python3-ubuntu
USER root

ARG PYTHON_VERSION=3.13
ARG DELTA_VERSION=4.4.1
ARG HADOOP_AWS_VERSION=3.5.0
ARG AWS_SDK_VERSION=2.35.4
ARG S3_ANALYTICS_ACCELERATOR_VERSION=1.3.1

RUN apt-get update && apt-get install -y --no-install-recommends curl software-properties-common gpg-agent && \
    add-apt-repository -y ppa:deadsnakes/ppa && \
    apt-get update && apt-get install -y --no-install-recommends python${PYTHON_VERSION} python${PYTHON_VERSION}-venv && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Python packages for the executors (e.g. pandas UDFs, boto3 inside tasks)
RUN python${PYTHON_VERSION} -m ensurepip --upgrade && \
    python${PYTHON_VERSION} -m pip install --no-cache-dir pandas pyarrow numpy boto3 minio
ENV PYSPARK_PYTHON=python${PYTHON_VERSION}

# Jars for Delta Lake and S3A (MinIO / RustFS) – on the classpath of every executor
RUN cd /opt/spark/jars && \
    curl -fsSLO https://repo1.maven.org/maven2/io/delta/delta-spark_2.13/${DELTA_VERSION}/delta-spark_2.13-${DELTA_VERSION}.jar && \
    curl -fsSLO https://repo1.maven.org/maven2/io/delta/delta-storage/${DELTA_VERSION}/delta-storage-${DELTA_VERSION}.jar && \
    curl -fsSLO https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/${HADOOP_AWS_VERSION}/hadoop-aws-${HADOOP_AWS_VERSION}.jar && \
    curl -fsSLO https://repo1.maven.org/maven2/software/amazon/awssdk/bundle/${AWS_SDK_VERSION}/bundle-${AWS_SDK_VERSION}.jar && \
    curl -fsSLO https://repo1.maven.org/maven2/software/amazon/s3/analyticsaccelerator/analyticsaccelerator-s3/${S3_ANALYTICS_ACCELERATOR_VERSION}/analyticsaccelerator-s3-${S3_ANALYTICS_ACCELERATOR_VERSION}.jar

USER spark
WORKDIR /opt/spark/work-dir
