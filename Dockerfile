FROM debian:stable-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      openrc \
      openssh-server \
      ca-certificates \
 && rm -rf /var/lib/apt/lists/* /etc/ssh/ssh_host_* \
 && mkdir -p /run/openrc /run/sshd /root/.ssh /app \
 && chmod 700 /root/.ssh \
 && touch /run/openrc/softlevel \
 && printf '%s\n' \
      'rc_sys="docker"' \
      'rc_provide="loopback net"' \
      >> /etc/rc.conf \
 && sed -i -E '/^[1-6]:/d' /etc/inittab 2>/dev/null || true \
 && rc-update add ssh default

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

WORKDIR /app
EXPOSE 22

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/sbin/init"]
