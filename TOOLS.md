# TOOLS.md — Local Operational Notes

Skills/MCP определяют _как_ инструменты работают. Этот файл — для **operational specifics** установки Григорий что не лезут в AGENTS.md (правила) или CLAUDE.md (память).

## Secrets

- `GARMIN_EMAIL`, `GARMIN_PASSWORD`, `TELEGRAM_BOT_TOKEN` → `/root/.openclaw/.env` (внутри контейнера). На хосте смонтировано из `/srv/bots/grag/.env`.
- OAuth-токен Codex (ChatGPT подписка Григорий) → `/root/.openclaw/agents/main/agent/auth-profiles.json` (внутри контейнера). На хосте: `/srv/bots/grag/openclaw/agents/main/agent/auth-profiles.json`.
- Никогда не echo секретов в чат и не коммитить (`.gitignore` защищает).

## MCP servers in use

- **garmin** — `npx -y @nicolasvegam/garmin-connect-mcp`. Использует `GARMIN_EMAIL` + `GARMIN_PASSWORD` из `.env`. Авторизуется при первом вызове, кеширует сессию в `/root/.npm/_npx/`.

## Workspace

- Workspace root внутри контейнера: `/root/workout/`. На хосте: `/srv/bots/grag/workspace/`.
- Git remote: TODO — Григорий должен создать private GitHub repo и добавить deploy key. До этого commit-push.sh коммитит только локально.
- Auto-commit в конце modifying turns: `bash .scripts/commit-push.sh "<msg>"` (см. AGENTS.md "Git Workspace").

## Logs

- Gateway: `docker logs workout-grag --tail 100` (с хоста).
- Codex internal logs sqlite: `/root/.openclaw/agents/main/agent/codex-home/logs_2.sqlite` (внутри контейнера) → на хосте `/srv/bots/grag/openclaw/agents/main/agent/codex-home/logs_2.sqlite`.

## Container management

С хоста (как root):
- Старт: `cd /srv/bots/grag && docker compose up -d`
- Стоп: `cd /srv/bots/grag && docker compose down`
- Перезапуск: `docker restart workout-grag`
- Логи реалтайм: `docker logs -f workout-grag`
- Зайти внутрь: `docker exec -it workout-grag bash`
- Ресурсы: `docker stats workout-grag --no-stream`

## Cron jobs

После первого старта бот создаёт cron jobs через `openclaw cron add`. Управление с хоста:
- `docker exec workout-grag openclaw cron list`
- `docker exec workout-grag openclaw cron run <id>` — запустить вручную для теста

Базовые daily-summary cron'ы для Григорий:
- `daily-summary-morning` — 09:00 Europe/Berlin
- `daily-summary-evening` — 22:00 Europe/Berlin
