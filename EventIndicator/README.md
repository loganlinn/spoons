# EventIndicator.spoon

A lightweight, fire-and-forget visual event notification system for Hammerspoon. Shows transient colored indicators in your menubar for events like terminal bells, build completions, or custom notifications.

## Features

- **Minimal distraction**: Visual indicator only, no system notifications
- **Fire-and-forget**: Send events via simple Unix socket IPC
- **Two event modes**:
  - **Flash** (ping): Shows indicator briefly (default 750ms)
  - **Toggle** (sticky): Indicator stays on until explicitly turned off
- **Color-coded events**: Predefined colors for common events, auto-generated colors for custom events
- **Zero maintenance**: Set it and forget it

## Installation

### 1. Install dependencies with mise

```bash
cd spoons  # Repo root
mise install
```

### 2. Build and install the Spoon

```bash
mise run install
```

### 3. Configure Hammerspoon

Add to your `~/.hammerspoon/init.lua`:

```lua
hs.loadSpoon("EventIndicator"):start()
```

Reload Hammerspoon config (`⌘+⌃+R` or from menubar).

## Usage

### Command line

Use the included `client.sh` script to send events:

```bash
cd spoons/EventIndicator

# Flash events (default 750ms)
./client.sh bell
./client.sh error
./client.sh success

# Custom duration (milliseconds)
./client.sh bell:1500

# Sticky toggle events
./client.sh alert:on    # Turn on
./client.sh alert:off   # Turn off

# Custom event types (auto-colored)
./client.sh build
./client.sh deploy
```

### Terminal bell integration

#### Option 1: Manual trigger (recommended)
Add to `~/.bashrc` or `~/.zshrc`:

```bash
# Function to notify on command completion
notify() {
  "$@"
  local exit_code=$?
  if [[ $exit_code -eq 0 ]]; then
    /path/to/client.sh success
  else
    /path/to/client.sh error
  fi
  return $exit_code
}

# Or simpler bell notification
bell() { /path/to/client.sh bell; }
```

Then use: `notify long-running-command`

#### Option 2: Automatic terminal bell capture

Configure your terminal to execute the script when bell character (`\a`) is received. This is terminal-dependent:

**iTerm2**:
1. Preferences → Profiles → Terminal
2. Silence bell: ✓
3. Enable "Send Growl/Notification Center alerts" but disable system notifications
4. Add custom bell command trigger

**Alacritty** (`~/.config/alacritty/alacritty.yml`):
```yaml
bell:
  command:
    program: /path/to/client.sh
    args: ["bell"]
```

#### Option 3: Shell trap (very noisy)
```bash
trap '/path/to/client.sh bell' DEBUG
```

### From other scripts

```bash
#!/usr/bin/env bash
# Build script example

./client.sh build:on

if make build; then
  ./client.sh success
else
  ./client.sh error
fi

./client.sh build:off
```

## Predefined Events & Colors

| Event     | Color  | Use case                    |
|-----------|--------|-----------------------------|
| `bell`    | Yellow | Terminal bell               |
| `error`   | Red    | Failed operations           |
| `success` | Green  | Successful operations       |
| `alert`   | Orange | Important notifications     |
| `info`    | Blue   | Informational messages      |

Custom event names will automatically get a consistent color based on their name hash.

## Message Protocol

Simple text-based protocol over Unix socket (`$TMPDIR/hammerspoon-event-indicator.sock`):

```
event_type[:duration|:on|:off]
```

Examples:
- `bell` → Flash with default duration (750ms)
- `error:1500` → Flash for 1500ms
- `alert:on` → Turn on and stay on
- `alert:off` → Turn off

## Development

All commands run from repo root (`spoons/`):

```bash
# Build (compile Fennel → Lua)
mise run build

# Watch and rebuild on changes
mise run watch

# Test events
mise run test-bell
mise run test-error
mise run test-toggle
```

## Architecture

- **IPC**: Unix domain socket (datagram mode) for fire-and-forget messaging
- **Language**: Fennel (compiles to Lua)
- **Dependencies**: Managed by mise
- **Hammerspoon APIs used**:
  - `hs.menubar` - Menu bar display
  - `hs.socket` - Unix socket server
  - `hs.canvas` - Dynamic icon generation
  - `hs.timer` - Flash duration management

## Why Unix Socket?

Unix sockets provide the best balance for this use case:

- **Fire-and-forget**: Clients don't block waiting for response
- **Efficient**: No TCP overhead, kernel-buffered
- **Standard**: Works with any tool that can write to a socket (`nc`, Python, etc.)
- **Reliable**: Handles bursts of rapid events gracefully
- **Secure**: Filesystem permissions control access

Alternative approaches considered:
- HTTP: Too heavy, requires connection management
- UDP: Requires port management, less portable
- Named pipe: Requires reader to be ready, blocking
- File watching: Polling overhead, race conditions

## License

MIT

## Author

Logan Linn
