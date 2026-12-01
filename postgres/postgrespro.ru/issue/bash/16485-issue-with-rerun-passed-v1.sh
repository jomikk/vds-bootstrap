#!/bin/bash

# =============================================================================
# PGPRO-16485 — Получение списка задач PGPRO за последний год с текстом
# «Повторный прогон прошел.» в описании.
#
# JQL: project = PGPRO AND description ~ "Повторный прогон прошел" AND created >= -365d
#
# Вывод: markdown-таблица (Номер | Статус | Название задачи) в stdout.
# Токен Jira: ${HOME}/.jira_token (Authorization: Bearer).
# Запуск:
#   bash ~/sandbox/slonik/16485/16485-jira-povtorny-progon-v1.sh \
#     2>&1 | tee ~/sandbox/slonik/16485/16485-jira-povtorny-progon-list-v2.md
# =============================================================================

JIRA_URL="https://jira.postgrespro.ru"
TOKEN_FILE="${HOME}/.jira_token"
JQL='project = PGPRO AND description ~ "Повторный прогон прошел" AND created >= -365d'

[ -f "${TOKEN_FILE}" ] || { echo "FAIL: нет ${TOKEN_FILE}"; exit 1; }
TOKEN=$(cat "${TOKEN_FILE}")

python3 - "${JIRA_URL}" "${TOKEN}" "${JQL}" <<'EOF'
import json, sys, urllib.request, urllib.parse

jira_url, token, jql = sys.argv[1], sys.argv[2], sys.argv[3]
fields = "key,status,summary"

rows, start_at, page = [], 0, 100
while True:
    params = urllib.parse.urlencode({
        "jql": jql, "fields": fields,
        "maxResults": page, "startAt": start_at,
    })
    req = urllib.request.Request(
        f"{jira_url}/rest/api/2/search?{params}",
        headers={"Authorization": f"Bearer {token}"},
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        d = json.load(r)
    for i in d.get("issues", []):
        f = i["fields"]
        status = f["status"]["name"] if f.get("status") else ""
        rows.append((i["key"], status, f.get("summary") or ""))
    start_at += page
    if start_at >= d.get("total", 0):
        break

def key_num(k):
    try:
        return int(k.split("-")[1])
    except Exception:
        return 0

rows.sort(key=lambda r: key_num(r[0]), reverse=True)

print("# Задачи PGPRO с «Повторный прогон прошел.» в описании (за последний год)")
print()
print(f"JQL: `{jql}`")
print(f"Найдено: {len(rows)} (PGPRO-20325 дважды с разными статусами)")
print()
print("| Номер | Статус | Название задачи |")
print("|---|---|---|")
for key, status, summary in rows:
    print(f"| {key} | {status} | {summary} |")
EOF
