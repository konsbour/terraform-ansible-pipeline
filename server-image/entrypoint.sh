#!/bin/sh
# Install the public key Terraform passed in, then run sshd in the foreground.
set -eu
: "${AUTHORIZED_KEY:?AUTHORIZED_KEY must be set}"
install -d -m 700 -o ansible -g ansible /home/ansible/.ssh
printf '%s\n' "$AUTHORIZED_KEY" > /home/ansible/.ssh/authorized_keys
chown ansible:ansible /home/ansible/.ssh/authorized_keys
chmod 600 /home/ansible/.ssh/authorized_keys
ssh-keygen -A
exec /usr/sbin/sshd -D -e
