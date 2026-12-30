#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SYS_DIR="$REPO_ROOT/system"

usage() {
	cat <<'EOF'
Usage: scripts/install-impasto-system.sh [--all|--sddm|--plymouth|--desktop]

Copies impasto's opt-in system-level files from ./system/ into /etc and /usr.
Requires sudo.

Options:
  --sddm      Install SDDM login theme matching the lockscreen
  --plymouth  Install Plymouth boot splash (also sets theme & prints rebuild reminder)
  --desktop   Install uinput (OSK), logind HandlePowerKey=ignore, and polkit avatar helper
  --all       Install all of the above
  -h, --help  Show this help message
EOF
}

install_sddm() {
	sudo mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d /var/lib/impasto/faces
	sudo cp -a "$SYS_DIR/usr/share/sddm/themes/impasto" /usr/share/sddm/themes/
	sudo cp -a "$SYS_DIR/etc/sddm.conf.d/10-impasto.conf" /etc/sddm.conf.d/10-impasto.conf
	echo "Installed SDDM theme (impasto)."
}

install_plymouth() {
	sudo mkdir -p /usr/share/plymouth/themes /etc/default/grub.d /etc/mkinitcpio.conf.d
	sudo cp -a "$SYS_DIR/usr/share/plymouth/themes/impasto" /usr/share/plymouth/themes/
	sudo cp -a "$SYS_DIR/etc/default/grub.d/impasto.cfg" /etc/default/grub.d/impasto.cfg
	sudo cp -a "$SYS_DIR/etc/mkinitcpio.conf.d/impasto.conf" /etc/mkinitcpio.conf.d/impasto.conf
	sudo plymouth-set-default-theme impasto
	echo "Installed Plymouth theme. Run 'sudo mkinitcpio -P' and regenerate your bootloader config to activate it."
}

install_desktop() {
	sudo mkdir -p /etc/modules-load.d /etc/udev/rules.d /etc/systemd/logind.conf.d \
		/usr/lib/impasto /usr/share/polkit-1/actions
	sudo cp -a "$SYS_DIR/etc/modules-load.d/impasto-uinput.conf" /etc/modules-load.d/
	sudo cp -a "$SYS_DIR/etc/udev/rules.d/70-impasto-uinput.rules" /etc/udev/rules.d/
	sudo cp -a "$SYS_DIR/etc/systemd/logind.conf.d/10-impasto.conf" /etc/systemd/logind.conf.d/
	sudo cp -a "$SYS_DIR/usr/lib/impasto/." /usr/lib/impasto/
	sudo cp -a "$SYS_DIR/usr/share/polkit-1/actions/." /usr/share/polkit-1/actions/
	sudo udevadm control --reload-rules
	echo "Installed uinput rule, logind power-key override, and polkit helpers."
}

if [[ $# -eq 0 ]]; then
	usage
	exit 1
fi

for arg in "$@"; do
	case "$arg" in
		--sddm) install_sddm ;;
		--plymouth) install_plymouth ;;
		--desktop) install_desktop ;;
		--all)
			install_sddm
			install_desktop
			install_plymouth
			;;
		-h | --help)
			usage
			exit 0
			;;
		*)
			echo "Unknown option: $arg" >&2
			usage >&2
			exit 1
			;;
	esac
done
