#!/bin/bash
# Show Codex usage / quota in Telegram-friendly Russian format.
# Triggered by K asking про лимит / квоту / сколько осталось / Codex.

raw=$(openclaw models status 2>&1)

usage_line=$(echo "$raw" | grep -E 'openai-codex usage:' | head -1)
account_line=$(echo "$raw" | grep -E 'openai-codex:.*expires' | head -1)

if [ -z "$usage_line" ]; then
  echo 'Не смог прочитать статус Codex. На сервере проверь: openclaw models status'
  exit 1
fi

five_h=$(echo "$usage_line" | sed -nE 's/.*5h ([0-9]+)% left.*/\1/p')
five_reset=$(echo "$usage_line" | sed -nE 's/.*5h [0-9]+% left ⏱([^·]+) ·.*/\1/p' | xargs)
week=$(echo "$usage_line" | sed -nE 's/.*Week ([0-9]+)% left.*/\1/p')
week_reset=$(echo "$usage_line" | sed -nE 's/.*Week [0-9]+% left ⏱(.+)/\1/p' | xargs)
account=$(echo "$account_line" | sed -nE 's/.*\(([^)]+)\).*/\1/p')

# Cooldown / blocked detection
cooldown=$(echo "$account_line" | grep -oE '\[cooldown[^]]+\]' || true)

echo "💳 Codex квота · $account"
echo
echo "5-час окно:  ${five_h}% свободно · сброс через $five_reset"
echo "Неделя:       ${week}% свободно · сброс через $week_reset"

if [ -n "$cooldown" ]; then
  echo
  echo "⚠️ Профиль в cooldown: $cooldown — OpenClaw не пытается использовать токен до окончания"
fi

if [ "$week" = "0" ] && [ -z "$cooldown" ]; then
  echo
  echo "ℹ️ Недельный план выбран, но cooldown снят. Если есть credits на ChatGPT Codex — OpenAI должна их подхватывать автоматически."
fi

echo
echo "Полная аналитика (включая credits balance): https://chatgpt.com/codex/settings/usage"
