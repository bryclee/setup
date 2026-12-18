#!/usr/bin/env bash
set -euo pipefail

# Configure custom macOS keyboard shortcuts for Google Chrome.
# Modifier legend: @ = Cmd, ~ = Option, $ = Shift, ^ = Ctrl
# Note: Values must be single-quoted so the shell does not expand `$`.

DOMAIN="com.google.Chrome"

defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Pin Tab" '@~p'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Unpin Tab" '@~p'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Group Tab" '@~g'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Close Tabs Below" '@$k'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Close Tabs to the Right" '@$k'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Close Other Tabs" '@$^k'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "Move Tab to New Window" '@^n'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "New Tab Below" '@~t'
defaults write "$DOMAIN" NSUserKeyEquivalents -dict-add "New Tab to the Right" '@~t'

echo "Configured Google Chrome shortcuts:"
defaults read "$DOMAIN" NSUserKeyEquivalents
echo ""
echo "Restart Google Chrome for the new shortcuts to take effect."
