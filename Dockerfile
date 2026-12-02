# The image check.sh and simulate.sh run in on another machine (REMOTE): a Java runtime and the local tla2tools.jar.
# Without HEAP, TLC takes half of the container's memory; the states on tmpfs and TLC's off-heap tables need the rest.
FROM eclipse-temurin:25-jre
LABEL nano-tla=1
COPY tla2tools.jar /opt/tla/tla2tools.jar
ENV TLA2TOOLS=/opt/tla/tla2tools.jar
ENV JDK_JAVA_OPTIONS=-XX:MaxRAMPercentage=50
WORKDIR /work
