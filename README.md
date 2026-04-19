# openvpn3-wrapper

Bash wrapper scripts for [OpenVPN 3](https://github.com/OpenVPN/openvpn3-linux) with browser-based SAML authentication (e.g. Microsoft Entra ID / Azure AD) on Linux with KDE Plasma.

## Background

NetworkManager's OpenVPN plugin does not support SAML authentication. OpenVPN 3 does — it opens the system browser for the identity provider login and connects automatically after successful authentication.

## Requirements

- [`openvpn3`](https://openvpn.net/cloud-docs/owner/connectors/connector-user-guides/openvpn-3-client-for-linux.html) package from the official OpenVPN repository
- `notify-send` (from `libnotify-bin`)
- KDE Plasma or any desktop environment that supports `notify-send`


## Installation

1. Place your `.ovpn` profile in `~/.config/openvpn3/`.

2. Clone this repository and run the installer:

```bash
git clone https://github.com/your-username/openvpn3-wrapper.git
cd openvpn3-wrapper
bash install.sh
```

The installer:
- Checks that `openvpn3` and `notify-send` are available
- Copies `vpn.sh` to `~/.local/bin/`
- Installs `vpn-connect.desktop` and `vpn-disconnect.desktop` to `~/.local/share/applications/`
- Creates `~/.config/openvpn3/wrapper.conf` and auto-detects the first `.ovpn` profile (skipped if the file already exists)
- Refreshes the KDE application menu

## Configuration

`~/.config/openvpn3/wrapper.conf`:

```bash
# Full path to the .ovpn profile file
VPN_CONFIG="/home/user/.config/openvpn3/myvpn.ovpn"
```

The profile path can also be passed as an environment variable, in which case the config file is ignored entirely:

```bash
VPN_CONFIG="/path/to/other.ovpn" vpn.sh connect
```

## Usage

```bash
vpn.sh connect     # Start VPN session (opens browser for SAML login)
vpn.sh disconnect  # Terminate active session
```

The scripts also appear as **VPN Connect** and **VPN Disconnect** in the KDE application menu and KRunner.

### How connect works

1. If a previous session file exists, the old session is disconnected first.
2. `openvpn3 session-start` is called — for SAML profiles the system browser opens automatically.
3. The session path returned by openvpn3 is stored in `$XDG_RUNTIME_DIR/openvpn3-wrapper.session`.
4. The script polls `openvpn3 sessions-list` every 3 seconds (up to 120 s) until the status reaches **Client connected**.
5. A desktop notification confirms the result.
