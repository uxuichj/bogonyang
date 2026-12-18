#!/bin/bash
# 보고냥 설치 / 업데이트
#   설치:  curl -fsSL https://github.com/__REPO__/releases/latest/download/install.sh | bash
set -e
REPO="__REPO__"
DEST="$HOME/Library/Application Support/ReportReminder"
LABEL="com.user.deskpet"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
MODE="${1:-install}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
[ "$MODE" = "--update" ] || echo "🐈 보고냥을 내려받는 중..."
curl -fsSL "https://github.com/$REPO/releases/latest/download/bogonyang.zip" -o "$TMP/b.zip"
unzip -q "$TMP/b.zip" -d "$TMP"

mkdir -p "$DEST" "$HOME/Library/LaunchAgents"
cp "$TMP/bogonyang/DeskPet" "$DEST/DeskPet.new"
chmod +x "$DEST/DeskPet.new"
mv -f "$DEST/DeskPet.new" "$DEST/DeskPet"
cp "$TMP/bogonyang/"Galmuri* "$DEST/"
# 내 설정은 덮어쓰지 않음
[ -f "$DEST/config.json" ] || cp "$TMP/bogonyang/config.default.json" "$DEST/config.json"
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

# 예전 알림창 방식이 있으면 정리
OLD="$HOME/Library/LaunchAgents/com.user.report-reminder.plist"
if [ -f "$OLD" ]; then launchctl bootout "gui/$(id -u)" "$OLD" 2>/dev/null || true; rm -f "$OLD"; fi

cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$DEST/DeskPet</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>StandardErrorPath</key><string>$DEST/pet-log.txt</string>
</dict>
</plist>
PL

if [ "$MODE" = "--update" ]; then
  launchctl kickstart -k "gui/$(id -u)/$LABEL"
else
  launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$PLIST"
  echo ""
  echo "✅ 설치 완료! 화면 맨 위 메뉴 막대에 고양이 얼굴 아이콘이 생겼어요."
  echo "   - 평소엔 숨어 있다가, 알림 시간이 되면 화면 오른쪽 위로 뛰어 나와요."
  echo "   - 보고 목록·털색 바꾸기: 고양이 아이콘 → [설정…]"
  echo "   - 바로 보고 싶으면: 고양이 아이콘 → [알림 테스트]"
  echo "   새 버전은 자동으로 업데이트돼요."
fi
