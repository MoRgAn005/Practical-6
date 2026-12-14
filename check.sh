#!/usr/bin/env bash
set -euo pipefail
cd /work
export LC_ALL=C
export ANSIBLE_NOCOLOR=1

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

python3 - "$tmp" <<'PY'
import sys
from pathlib import Path
import yaml

out = Path(sys.argv[1])
users = yaml.safe_load(Path('users.yml').read_text())[0]['vars']['users']
initial = [dict(user) for user in users[:3]]
initial[0]['email'] = 'jaime.old@example.com'
(out / 'initial.yml').write_text(yaml.safe_dump({'users': initial}))
(out / 'updated.yml').write_text(yaml.safe_dump({'users': users[:3]}))
PY

play() {
    ansible-playbook -i inventory.ini users.yml "$@"
}
remote() {
    ssh -i /keys/id_ed25519 -o BatchMode=yes -o StrictHostKeyChecking=accept-new \
        -o UserKnownHostsFile=/tmp/ansible-known-hosts ansible@web1 "$@"
}
check_email() {
    local actual
    actual=$(remote "sudo git config --file /home/jaime/.gitconfig user.email")
    printf 'jaime: %s\n' "$actual"
    test "$actual" = "$1"
}
check_unchanged() {
    play "$@" | tee "$tmp/recap.txt"
    grep -Eq '^web1[[:space:]]*:.*changed=0[[:space:]]' "$tmp/recap.txt"
}

echo '=== Three users ==='
play -e "@$tmp/initial.yml"
check_email jaime.old@example.com

echo '=== Repeat without changes ==='
check_unchanged -e "@$tmp/initial.yml"

echo '=== Change email ==='
play -e "@$tmp/updated.yml"
check_email jaime@example.com

echo '=== Add fourth user ==='
play

echo '=== Check accounts and Git configuration ==='
for name in jaime sansa robert arya; do
    remote "test -d /home/$name && getent passwd $name && sudo git config --file /home/$name/.gitconfig --list && sudo stat -c '%U %a %n' /home/$name/.gitconfig"
    test "$(remote "sudo git config --file /home/$name/.gitconfig user.name")" = "$name"
    test "$(remote "sudo git config --file /home/$name/.gitconfig user.email")" = "$name@example.com"
    test "$(remote "sudo stat -c '%U %a' /home/$name/.gitconfig")" = "$name 644"
    for alias in co ci st br; do
        case "$alias" in co) expected=checkout;; ci) expected=commit;; st) expected=status;; br) expected=branch;; esac
        test "$(remote "sudo git config --file /home/$name/.gitconfig alias.$alias")" = "$expected"
    done
done

echo '=== Final repeat ==='
check_unchanged
