#!/bin/bash
set -euo pipefail
# The Elastic IP attaches after instance creation.
export DEBIAN_FRONTEND=noninteractive
apt-get -o Acquire::Retries=8 -o APT::Update::Error-Mode=any update
apt-get -o Acquire::Retries=5 install -y iproute2 docker.io docker-compose-v2
cat > /usr/local/sbin/cookustom-egress <<'SCRIPT'
#!/bin/bash
set -euo pipefail
device=$(ip -4 route show default | awk 'NR == 1 {print $5}')
tc qdisc replace dev "${device:?No default interface}" root tbf rate 1mbit burst 128kb latency 500ms
SCRIPT
chmod 755 /usr/local/sbin/cookustom-egress
cat > /etc/systemd/system/cookustom-egress.service <<'UNIT'
[Unit]
Description=Limit shared outbound bandwidth for the Cookustom host
Wants=network-online.target
After=network-online.target
Before=docker.service

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/cookustom-egress
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
UNIT
mkdir -p /etc/systemd/system/docker.service.d
cat > /etc/systemd/system/docker.service.d/egress.conf <<'UNIT'
[Unit]
Requires=cookustom-egress.service
After=cookustom-egress.service
UNIT
systemctl daemon-reload
systemctl enable --now cookustom-egress.service
snap install aws-cli --classic
systemctl enable --now docker
install -d -m 700 /opt/cookustom
docker compose version
/snap/bin/aws --version
