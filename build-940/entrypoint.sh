#!/bin/bash
# Production entrypoint. ttyd + DXWeb Admin share WEB_PASS.
# DXWeb Admin "Linux terminal" runs: ssh -l sysop localhost  (needs openssh + loopback sshd).
# WEB_PASS comes from the host compose env_file (prod.env). Do not embed the live
# password in this script. See prod.sample.env.
WEB_PASS="${WEB_PASS:-????????}"
if [ -z "$WEB_PASS" ] || [ "$WEB_PASS" = "????????" ]; then
  echo "WARNING: WEB_PASS is unset or still the placeholder. Set WEB_PASS in prod.env (copy from prod.sample.env)." >&2
fi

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
  ssh-keyscan -T 3 127.0.0.1 localhost 2>/dev/null | sort -u >/home/sysop/.ssh/known_hosts || true
  chown -R sysop:sysop /home/sysop/.ssh
  chmod 700 /home/sysop/.ssh
  chmod 600 /home/sysop/.ssh/known_hosts 2>/dev/null || true
  echo "Loopback sshd ready for DXWeb Admin Linux terminal (sysop@127.0.0.1)."
}

if [ "$(id -u)" -eq 0 ]; then
  bootstrap_local_sshd
  # Re-invoke via bash: Windows bind-mounts / copied scripts stay portable without relying on +x alone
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
  echo "DXSpider port 7300 detected! Starting ttyd on port 8080..."
  exec ttyd -p 8080 -W -c "sysop:${WEB_PASS}" perl -I/spider/local -I/spider/perl /spider/perl/console.pl W3LPL-9
) &

(
  echo "Waiting for internal cluster port 27754 for DXWeb Admin..."
  while ! (echo > /dev/tcp/127.0.0.1/27754) 2>/dev/null; do sleep 1; done
  echo "Port 27754 up. Starting DXWeb Admin on 127.0.0.1:7381..."
  cd /spider/dxweb-admin || exit 1
  export DXSPIDER_ROOT=/spider
  export DXS_HOST=127.0.0.1
  export DXS_PORT=27754
  export DXWEB_HOST=127.0.0.1
  export DXWEB_PORT=7381
  export DXWEB_CLIENT_PORT=7380
  export DXWEB_CLIENT_SCHEME=http
  export DXWEB_CLIENT_HOST=127.0.0.1
  export DXWEB_SCHEME=http
  export MOJO_REVERSE_PROXY=0
  exec perl /spider/dxweb-admin/admin.pl
) &

(
  echo "Waiting for DXWeb Admin on 127.0.0.1:7381..."
  while ! (echo > /dev/tcp/127.0.0.1/7381) 2>/dev/null; do sleep 1; done
  echo "Starting Admin loopback relay on 17381..."
  exec perl -e 'use IO::Socket::INET; use IO::Select; my $listen = IO::Socket::INET->new(LocalAddr => "0.0.0.0", LocalPort => 17381, Listen => 64, Reuse => 1, Proto => "tcp") or die $!; $SIG{CHLD} = "IGNORE"; while (my $client = $listen->accept) { defined(my $pid = fork()) or next; if ($pid) { close $client; next } my $up = IO::Socket::INET->new(PeerAddr => "127.0.0.1", PeerPort => 7381, Proto => "tcp"); exit 0 unless $up; $client->autoflush(1); $up->autoflush(1); my $sel = IO::Select->new($client, $up); while (my @ready = $sel->can_read) { for my $fh (@ready) { my $other = $fh == $client ? $up : $client; my $n = sysread($fh, my $buf, 16384); exit 0 if !defined $n || $n == 0; my $off = 0; while ($off < $n) { my $w = syswrite($other, $buf, $n - $off, $off); exit 0 unless $w; $off += $w } } } exit 0 }'
) &

echo "Starting DXSpider Cluster Daemon..."
exec perl -I/spider/local -I/spider/perl /spider/perl/cluster.pl
