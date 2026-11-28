FROM @@BASE_UBUNTU_IMAGE@@

LABEL org.opencontainers.image.authors="batleforc"
LABEL org.opencontainers.image.url="https://github.com/batleforc/WeeboDevImage/che-kubedock"
LABEL org.opencontainers.image.source="https://github.com/batleforc/WeeboDevImage"
LABEL org.opencontainers.image.title="Che-KubedockImage"

ENV KUBEDOCK_VERSION="@@BASE_TOOLS_KUBEDOCK@@"

RUN DEBIAN_FRONTEND=noninteractive apt-get update && \
    apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    tini && \
    rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://github.com/joyrex2001/kubedock/releases/download/${KUBEDOCK_VERSION}/kubedock_linux_x86_64.tar.gz | \
    tar -C /usr/local/bin/ -xzf - kubedock && \
    chmod +x /usr/local/bin/kubedock

COPY --chown=0:0 entrypoint.sh /entrypoint.sh
COPY --chown=0:0 sidecar-app /usr/local/bin/sidecar-app
COPY --chown=0:0 --chmod=644 pod-template.yaml /etc/kubedock/pod-template.yaml

# COPY --chmod=644 also gave the /etc/kubedock it created mode 644: without x
# the user cannot reach the template (kubedock: "permission denied").
RUN chmod +x /entrypoint.sh /usr/local/bin/sidecar-app && \
    chmod 755 /etc/kubedock && \
    useradd -u 1234 -G root -d /home/user --shell /bin/bash -m user && \
    chown -R 1234:0 /home/user && chmod -R g=u /home/user

ENV HOME=/home/user
ENV KUBEDOCK_LISTEN_ADDR=:2475
ENV KUBEDOCK_POD_TEMPLATE=/etc/kubedock/pod-template.yaml
# NO_START=true parks kubedock at boot; launch it on demand with
# `sidecar-app start` inside the container
ENV NO_START=false

USER 1234
WORKDIR /home/user

# 2475: Docker API backed by Kubernetes pods (DOCKER_HOST=tcp://localhost:2475)
EXPOSE 2475

ENTRYPOINT ["tini", "--", "/entrypoint.sh"]
