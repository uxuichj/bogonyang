#!/bin/bash
# 보고냥 제거:  curl -fsSL https://raw.githubusercontent.com/uxuichj/bogonyang/main/uninstall.sh | bash
PLIST="$HOME/Library/LaunchAgents/com.user.deskpet.plist"
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
rm -f "$PLIST"
rm -f "$HOME/Library/Application Support/ReportReminder/DeskPet" "$HOME/Library/Application Support/ReportReminder/"Galmuri*
echo "👋 보고냥을 제거했어요. (설정 파일은 남겨 뒀어요)"
