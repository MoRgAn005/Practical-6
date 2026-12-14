FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server python3 sudo ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -m -s /bin/bash ansible \
    && echo 'ansible ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ansible \
    && chmod 0440 /etc/sudoers.d/ansible \
    && mkdir -p /run/sshd \
    && rm -f /etc/ssh/ssh_host_*
COPY start-sshd.sh /usr/local/bin/start-sshd
RUN chmod +x /usr/local/bin/start-sshd
CMD ["/usr/local/bin/start-sshd"]
