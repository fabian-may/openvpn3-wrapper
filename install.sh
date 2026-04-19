#!/bin/bash
# Installs VPN scripts, .desktop entries, and configuration file.

set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

MISSING=()
for BIN in openvpn3 notify-send; do
    command -v "$BIN" &>/dev/null || MISSING+=("$BIN")
done
if [ "${#MISSING[@]}" -gt 0 ]; then
    echo "Error: missing required binaries: ${MISSING[*]}" >&2
    exit 1
fi

install -Dm755 "$SCRIPT_DIR/vpn.sh" "$HOME/.local/bin/vpn.sh"

DESKTOP_DEST="$HOME/.local/share/applications"
mkdir -p "$DESKTOP_DEST"
sed "s|%h|$HOME|g" "$SCRIPT_DIR/vpn-connect.desktop"    > "$DESKTOP_DEST/vpn-connect.desktop"
sed "s|%h|$HOME|g" "$SCRIPT_DIR/vpn-disconnect.desktop" > "$DESKTOP_DEST/vpn-disconnect.desktop"

# Only create wrapper.conf if it does not exist yet (preserve manual edits)
CONF_DEST="$HOME/.config/openvpn3/wrapper.conf"
if [ ! -f "$CONF_DEST" ]; then
    install -Dm644 "$SCRIPT_DIR/wrapper.conf" "$CONF_DEST"
    echo "Created:     $CONF_DEST"

    # Pre-select: write the first *.ovpn found in ~/.config/openvpn3/
    FIRST_OVPN=$(find "$HOME/.config/openvpn3" -maxdepth 1 -name "*.ovpn" \
        | sort | head -1)
    if [ -n "$FIRST_OVPN" ]; then
        sed -i "s|^VPN_CONFIG=\"\"|VPN_CONFIG=\"$FIRST_OVPN\"|" "$CONF_DEST"
        echo "             -> VPN_CONFIG auto-set to: $FIRST_OVPN"
    else
        echo "             -> No *.ovpn found; please set VPN_CONFIG manually."
    fi
else
    echo "Skipped:     $CONF_DEST (already exists)"
fi

# Refresh KDE application menu
if command -v kbuildsycoca6 &>/dev/null; then
    kbuildsycoca6 --noincremental 2>/dev/null || true
elif command -v kbuildsycoca5 &>/dev/null; then
    kbuildsycoca5 --noincremental 2>/dev/null || true
fi

echo ""
echo "Installed:"
echo "  ~/.local/bin/vpn.sh"
echo "  ~/.local/share/applications/vpn-connect.desktop"
echo "  ~/.local/share/applications/vpn-disconnect.desktop"
echo ""
echo "Configuration: ~/.config/openvpn3/wrapper.conf"
