# Dockerfile
FROM apache/spark:4.0.0-scala2.13-java21-python3-r-ubuntu
USER root 

RUN apt-get update && apt-get install -y curl

# Python 3.11 für die Executors, passend zur Python-Version im Jupyter-Container
RUN apt-get install -y software-properties-common && \
    add-apt-repository -y ppa:deadsnakes/ppa && \
    apt-get update && apt-get install -y python3.11 && \
    apt-get clean

# Python-Pakete für Spark 4.0
RUN pip3 install delta-spark==4.0.0
RUN pip3 install pyspark==4.0.0
RUN pip3 install boto3
RUN pip3 install minio

# JAR-Dateien für Spark 4.0
# hadoop-aws muss zur Hadoop-Version von Spark 4.0.0 passen (3.4.1) und benötigt
# das AWS SDK v2 (software.amazon.awssdk:bundle), nicht das alte SDK v1 (aws-java-sdk-bundle).
RUN mkdir -p /opt/spark/jars && cd /opt/spark/jars && \
    curl -fsSLO https://repo1.maven.org/maven2/io/delta/delta-spark_2.13/4.0.0/delta-spark_2.13-4.0.0.jar \
    && curl -fsSLO https://repo1.maven.org/maven2/io/delta/delta-storage/4.0.0/delta-storage-4.0.0.jar \
    && curl -fsSLO https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/3.4.1/hadoop-aws-3.4.1.jar \
    && curl -fsSLO https://repo1.maven.org/maven2/software/amazon/awssdk/bundle/2.24.6/bundle-2.24.6.jar

USER spark
WORKDIR /opt/spark/work-dir