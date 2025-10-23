# Hammerspoon Spoons

A collection of custom [Hammerspoon](https://www.hammerspoon.org/) Spoons written in [Fennel](https://fennel-lang.org/).

## Spoons

### [EventIndicator](./EventIndicator/)

A lightweight, fire-and-forget visual event notification system. Shows transient colored indicators in your menubar for events like terminal bells, build completions, or custom notifications.

**Features:**
- Fire-and-forget Unix socket IPC
- Flash and toggle event modes
- Auto-generated colors for custom events
- Zero maintenance design

**Quick start:**
```bash
mise install
mise run install
```

## Development

This repository uses [mise](https://mise.jdx.dev/) for dependency management and task automation (no Makefiles).

### Project Structure

```
spoons/
├── README.md              # This file
├── mise.toml              # Build tasks (repo-wide)
├── EventIndicator/        # EventIndicator.spoon
│   ├── client.sh         # CLI client
│   ├── src/init.fnl      # Fennel source
│   └── README.md         # Documentation
└── [future spoons...]
```

### Common Tasks

From the repository root:

```bash
# Build a spoon
mise run build

# Install to Hammerspoon
mise run install

# Run tests
mise run test-bell
mise run test-error
```

## Requirements

- [Hammerspoon](https://www.hammerspoon.org/) 0.9.93+
- [mise](https://mise.jdx.dev/) for dependency management
- [Fennel](https://fennel-lang.org/) (installed via mise)

## License

MIT

## Author

Logan Linn
