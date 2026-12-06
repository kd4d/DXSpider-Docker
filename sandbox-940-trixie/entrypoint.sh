#!/bin/bash
# Sandbox entrypoint. ttyd + DXWeb Admin use the production sysop web password.
# DXWeb Admin "Linux terminal" runs: ssh -l sysop localhost  (needs openssh + loopback sshd).
WEB_PASS='????????'

bootstrap_local_sshd() {
  [ -x /usr/sbin/sshd ] || return 0
  mkdir -p /run/sshd /etc/ssh/sshd_config.d
  ssh-keygen -A >/dev/null 2>&1 || true
  cat >/etc/ssh/sshd_config.d/dxspider-local.conf <<'EOF'
ListenAddress 127.0.0.1
PasswordAuthentication yes
KbdInteractiveAuthentication yes
PermitRootLogin no
PubkeyAuthentication yes
UsePAM yes
EOF
  echo "sysop:${WEB_PASS}" | chpasswd
  /usr/sbin/sshd
  mkdir -p /home/sysop/.ssh
  # Pre-seed host keys so StrictHostKeyChecking=ask does not block the web terminal.
  ssh-keyscan -T 3 127.0.0.1 localhost 2>/dev/null | sort -u >/home/sysop/.ssh/known_hosts || true
  chown -R sysop:sysop /home/sysop/.ssh
  chmod 700 /home/sysop/.ssh
  chmod 600 /home/sysop/.ssh/known_hosts 2>/dev/null || true
  echo "Loopback sshd ready for DXWeb Admin Linux terminal (sysop@127.0.0.1)."
}

if [ "$(id -u)" -eq 0 ]; then
  bootstrap_local_sshd
  # Re-invoke via bash: Windows bind-mounts often lack +x on entrypoint.sh
  exec runuser -u sysop -g sysop -- bash "${BASH_SOURCE[0]}" --as-sysop "$@"
fi

rm -f /spider/local_data/cluster.lck
if [ ! -f /spider/local_data/dxusers.db ]; then
  echo "Initializing DXSpider user DB..."
  echo "" | perl -I/spider/local -I/spider/perl /spider/perl/create_sysop.pl
fi

(
  echo "Waiting for DXSpider daemon on port 7300..."
  while ! (echo > /dev/tcp/127.0.0.1/7300) 2>/dev/null; do sleep 1; done
  echo "Port 7300 up. Starting ttyd on 8080..."
  exec ttyd -p 8080 -W -c "sysop:${WEB_PASS}" perl -I/spider/local -I/spider/perl /spider/perl/console.pl W3LPL-9
) &

(
  echo "Waiting for internal cluster port 27754 for DXWeb Admin..."
  while ! (echo > /dev/tcp/127.0.0.1/27754) 2>/dev/null; do sleep 1; done
  echo "Port 27754 up. Starting DXWeb Admin on 7381..."
  cd /spider/dxweb-admin || exit 1
  export DXSPIDER_ROOT=/spider
  export DXS_HOST=127.0.0.1
  export DXS_PORT=27754
  export DXWEB_HOST=0.0.0.0
  export DXWEB_PORT=7381
  export DXWEB_CLIENT_PORT=7380
  export DXWEB_CLIENT_SCHEME=http
  export DXWEB_CLIENT_HOST=127.0.0.1
  export DXWEB_SCHEME=http
  export MOJO_REVERSE_PROXY=0
  exec perl /spider/dxweb-admin/admin.pl
) &

echo "Starting DXSpider Cluster Daemon (sandbox)..."
exec perl -I/spider/local -I/spider/perl /spider/perl/cluster.pl
