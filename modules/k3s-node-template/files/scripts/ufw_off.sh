#!/bin/sh
set -eu

# K3s recommends to turn off ufw:
# https://docs.k3s.io/installation/requirements
# The network firewall controls the access to the nodes.
# "ufw disable" writes ENABLED=no to /etc/ufw/ufw.conf, so ufw stays off after
# a restart.
if ! command -v ufw >/dev/null 2>&1; then
  echo 'ufw is not installed'
  exit 0
fi

ufw disable

if ! ufw status | grep -qx 'Status: inactive'; then
  echo 'ufw must be inactive'
  exit 1
fi
if ! grep -qx 'ENABLED=no' /etc/ufw/ufw.conf; then
  echo '/etc/ufw/ufw.conf must have ENABLED=no'
  exit 1
fi
echo 'ufw is off'
