#!/bin/sh
# Testing only: lets Matt's PC log in to this laptop over the home network
# (SSH), so Claude can run checks without a USB stick. Published on the
# update site as ssh.sh. On the laptop, in each test account:
#   curl -fsSL ironraspberry.github.io/xmas-updates-chkqbq/ssh.sh | sh
# Before handover, in each account that ran it (the admin one last):
#   curl -fsSL ironraspberry.github.io/xmas-updates-chkqbq/ssh.sh | sh -s off

KEY='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExHc7tLvX+uFLcxyeNB85ycshNqkDuFI581NwRPpqba xmas-laptop-test'
AK="$HOME/.ssh/authorized_keys"

sshd_on() { systemctl is-active --quiet sshd 2>/dev/null || systemctl is-active --quiet ssh 2>/dev/null; }

if [ "$1" = off ]; then
  if [ -f "$AK" ]; then
    grep -vF "xmas-laptop-test" "$AK" > "$AK.tmp"; cat "$AK.tmp" > "$AK"; rm -f "$AK.tmp"
  fi
  echo "Key removed for this account."
  if sudo -n true 2>/dev/null || groups | grep -qw -e sudo -e wheel; then
    sudo systemctl disable --now sshd 2>/dev/null || sudo systemctl disable --now ssh 2>/dev/null
  fi
  if sshd_on; then echo "Remote login: STILL ON (run this in the admin account)"; else echo "Remote login: off"; fi
  exit 0
fi

mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
touch "$AK" && chmod 600 "$AK"
grep -qF "$KEY" "$AK" || printf '%s\n' "$KEY" >> "$AK"
echo "Key added for this account."

if sshd_on; then
  echo "Remote login: on"
elif groups | grep -qw -e sudo -e wheel; then
  echo "Turning on remote login: type this account's password if asked."
  sudo systemctl enable --now sshd 2>/dev/null || sudo systemctl enable --now ssh
  if sshd_on; then echo "Remote login: on"; else echo "Remote login: FAILED (send Claude a photo of this screen)"; fi
else
  echo "Remote login: off. This account can't turn it on: run the same line once in the admin account, then come back here and run it again."
fi

IP=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p')
[ -n "$IP" ] || IP=$(hostname -I 2>/dev/null | awk '{print $1}')
echo
echo "Tell Claude:  $(id -un)@${IP:-no-network-address}"
