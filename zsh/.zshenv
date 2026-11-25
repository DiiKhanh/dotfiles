# Stop idle Chrome DevTools AXI bridges after 30 minutes.
export CHROME_DEVTOOLS_AXI_IDLE_TIMEOUT_MS="${CHROME_DEVTOOLS_AXI_IDLE_TIMEOUT_MS-1800000}"

# Non-interactive SSH commands (e.g. mosh starting mosh-server) read only
# .zshenv, so Homebrew must be on PATH here, not just in .zprofile/.zshrc.
typeset -U path
path=(/opt/homebrew/bin /opt/homebrew/sbin $path)
