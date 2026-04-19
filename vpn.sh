#!/bin/bash
set -e

USAGE="Usage: $(basename "$0") {connect|disconnect}"

SESSION_FILE="${XDG_RUNTIME_DIR:-/run/user/$UID}/openvpn3-wrapper.session"

# notify_desktop <summary> <body> <urgency: low|normal|critical>
notify_desktop() {
    notify-send --icon network-vpn --category network --app-name="$1" --urgency="$3" "$2"
}

if [ -z "$VPN_CONFIG" ]; then
    # Load configuration file only if VPN_CONFIG is not set in the environment
    CONFIG_FILE="$HOME/.config/openvpn3/wrapper.conf"
    [ -f "$CONFIG_FILE" ] && source "$CONFIG_FILE"
fi

if [ -z "$VPN_CONFIG" ]; then
    notify_desktop "VPN Error" \
        "No profile found. Please set VPN_CONFIG in the environment or in ~/.config/openvpn3/wrapper.conf." \
        critical
    exit 1
fi

do_disconnect() {
    local session_path="$1"
    openvpn3 session-manage --disconnect --session-path "$session_path"
    local exit_code=$?
    rm -f "$SESSION_FILE"
    return "$exit_code"
}

case "$1" in
    connect)
        # Disconnect existing session if a session file is present
        if [ -f "$SESSION_FILE" ]; then
            EXISTING_PATH=$(cat "$SESSION_FILE")
            echo "Active session found ($EXISTING_PATH), disconnecting first…"
            notify_desktop "VPN" "Disconnecting existing session before reconnecting…" low
            do_disconnect "$EXISTING_PATH"
        fi

        notify_desktop "VPN" "Connecting to »$VPN_CONFIG«…" low

        # Start session – with SAML, openvpn3 opens the browser automatically
        START_OUTPUT=$(openvpn3 session-start --config "$VPN_CONFIG" 2>&1)
        echo "$START_OUTPUT"
        SESSION_PATH=$(echo "$START_OUTPUT" | grep -i "^Session path:" | awk '{print $NF}')

        if [ -z "$SESSION_PATH" ]; then
            notify_desktop "VPN Error" "Failed to obtain session path." critical
            echo "Error: could not obtain session path." >&2
            exit 1
        fi

        echo "$SESSION_PATH" > "$SESSION_FILE"

        # Wait for "Client connected" (max. 120 s).
        # SAML/web auth: the browser is opened automatically by session-start
        # and the session waits for completion — no explicit session-auth needed.
        TIMEOUT=120
        INTERVAL=3
        ELAPSED=0

        echo "Waiting for connection…"
        while [ "$ELAPSED" -lt "$TIMEOUT" ]; do
            STATUS=$(openvpn3 sessions-list 2>/dev/null \
                | grep -A6 "$SESSION_PATH" | grep -i "status" || true)
            if echo "$STATUS" | grep -qi "Client connected"; then
                notify_desktop "VPN connected" "»$VPN_CONFIG« is active." normal
                echo "Connected."
                exit 0
            fi
            sleep "$INTERVAL"
            ELAPSED=$(( ELAPSED + INTERVAL ))
        done

        notify_desktop "VPN Error" "Timeout – »$VPN_CONFIG« not connected." critical
        echo "Timeout: connection not established." >&2
        exit 1
        ;;

    disconnect)
        if [ ! -f "$SESSION_FILE" ]; then
            notify_desktop "VPN Error" "No active session found (session file missing)." critical
            echo "Error: session file not found: $SESSION_FILE" >&2
            exit 1
        fi

        SESSION_PATH=$(cat "$SESSION_FILE")
        notify_desktop "VPN" "Disconnecting »$VPN_CONFIG«…" low

        do_disconnect "$SESSION_PATH"
        EXIT_CODE=$?

        if [ "$EXIT_CODE" -eq 0 ]; then
            notify_desktop "VPN disconnected" "»$VPN_CONFIG« has been terminated." normal
            echo "Disconnected."
        else
            notify_desktop "VPN Error" "Disconnect failed (exit $EXIT_CODE)." critical
            echo "Error while disconnecting." >&2
            exit "$EXIT_CODE"
        fi
        ;;

    *)
        echo "$USAGE" >&2
        exit 1
        ;;
esac
