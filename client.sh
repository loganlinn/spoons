#!/usr/bin/env bash
# EventIndicator client - send events to Hammerspoon
set -euo pipefail

readonly SOCKET_PATH="${TMPDIR}hammerspoon-event-indicator.sock"

usage() {
  cat <<EOF
Usage: $(basename "$0") EVENT

Send an event to EventIndicator menubar indicator.

Event formats:
  EVENT              - Flash event with default duration (750ms)
  EVENT:DURATION     - Flash event with custom duration in milliseconds
  EVENT:on           - Toggle event on (sticky)
  EVENT:off          - Toggle event off

Predefined events (with colors):
  bell      - Terminal bell (yellow)
  error     - Error indicator (red)
  success   - Success indicator (green)
  alert     - Alert indicator (orange)
  info      - Info indicator (blue)

Custom event types will get a consistent color based on name hash.

Examples:
  $(basename "$0") bell           # Flash yellow indicator
  $(basename "$0") error:1500     # Flash red for 1.5 seconds
  $(basename "$0") alert:on       # Turn on orange indicator
  $(basename "$0") alert:off      # Turn off indicator
  $(basename "$0") build          # Flash custom "build" event

Terminal bell integration:
  Add to ~/.bashrc or ~/.zshrc:
    bell() { $(basename "$0") bell; }
    trap 'bell' DEBUG  # Ring on every command (noisy!)

  Or use with specific commands:
    long-running-command && $(basename "$0") success || $(basename "$0") error
EOF
}

send_event() {
  local event="$1"

  if [[ ! -S "$SOCKET_PATH" ]]; then
    echo >&2 "Error: EventIndicator socket not found at $SOCKET_PATH"
    echo >&2 "Is EventIndicator.spoon running in Hammerspoon?"
    exit 1
  fi

  # Send via Unix socket using nc (netcat)
  if hash nc &>/dev/null; then
    echo "$event" | nc -U -w0 "$SOCKET_PATH" 2>/dev/null || true
  else
    echo >&2 "Error: 'nc' (netcat) not found. Please install it."
    exit 1
  fi
}

main() {
  if [[ $# -eq 0 ]]; then
    usage
    exit 0
  fi

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        usage
        exit 0
        ;;
      -*)
        echo >&2 "Unknown option: $1"
        usage
        exit 1
        ;;
      *)
        send_event "$1"
        exit 0
        ;;
    esac
    shift
  done
}

main "$@"
