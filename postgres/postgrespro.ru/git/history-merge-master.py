# {
#     # export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
#     export gitmsg="%H, %cd"
#
# cd /home/jomikk/pgpro
#
# # Создаем временную папку для хранения в файлах - списков коммитов
# dc=$(mktemp -d -p /tmp history.XXX)
# echo "Directory of Commits : ${dc}"
#
# # Получаем все коммиты ветки в порядке от старых к новым
# # по истории первого родителя или на первородной ветке
# git rev-list --first-parent --reverse origin/ent-master > ${dc}/commits_master_ent.txt
# git rev-list --first-parent --reverse origin/master > ${dc}/commits_master_up.txt
#
# # mapfile — встроенная команда (builtin) Bash (с версии 4.0).
# # Предназначена для эффективного чтения строк из стандартного ввода или файла в индексированный массив Bash,
# # что позволяет избежать многократного чтения с диска и накладных расходов, связанных с циклами while read.
# mapfile -t list_e < "${dc}/commits_master_ent.txt"
# mapfile -t list_u < "${dc}/commits_master_up.txt"
#
# count_e=${#list_e[@]}
#     count_u=${#list_u[@]}
#     start=0
#
# for ((item_e=0; item_e<count_e; item_e++)); do
# commit_e=${list_e[$item_e]}
# for ((item_u=start; item_u<count_u; item_u++)); do
# commit_u=${list_u[$item_u]}
# printf "\r${item_e}    :    ${item_u}        "
# if ! git merge-base --is-ancestor ${commit_u} "${commit_e}" 2>/dev/null; then
# # {
# #   git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "${commit_e}"
# #   git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "$(git rev-parse ${commit_u}^)"
# #   echo "=== [${item_e}, $((item_u - 1))] === "
# #   echo "============================================================================================="
# # } >> ${dc}/result.txt
# {
# echo "${item_e},"
# git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "${commit_e}"
# echo ",$((item_u - 1 - start)),"
# git --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}" "$(git rev-parse ${commit_u}^)"
# } | tr -d '\n' >> ${dc}/result.txt
# echo >> ${dc}/result.txt
# break
# fi
# done
# start=$((item_u - 1))
# done
# }

#!/usr/bin/env python3
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
import numpy as np
import sys

FILE = sys.argv[1] if len(sys.argv) > 1 else "/home/jomikk/result2.txt"

cols = ["item_e", "commit_e", "date_e", "item_u", "commit_u", "date_u"]
df = pd.read_csv(FILE, names=cols)
df = df.iloc[51000:]

df["date_e"] = pd.to_datetime(df["date_e"], utc=True)
df["date_u"] = pd.to_datetime(df["date_u"], utc=True)

df["lag_commits"] = df["item_e"] - df["item_u"]
df["lag_days"] = (df["date_e"] - df["date_u"]).dt.days
df["d_item_u"] = df["item_u"].diff().fillna(0)

# точка расхождения: первый коммит, где ent-коммит != первый недостижимый master
div_mask = df["commit_e"] != df["commit_u"]
if div_mask.any():
    div_idx = div_mask.idxmax()
    div_date = df.loc[div_idx, "date_e"]
    div_e = df.loc[div_idx, "item_e"]
else:
    div_date, div_e = None, None

print(f"Форк (первое расхождение): item_e={div_e}, date={div_date}")
print(f"Макс. отставание в коммитах: {df['lag_commits'].max()}")
print(f"Макс. отставание в днях:    {df['lag_days'].max()}")
print(f"Макс. вливание за шаг:      {df['d_item_u'].max():.0f} коммитов")

fig, axes = plt.subplots(2, 1, figsize=(15, 13), sharex=True)
fig.suptitle("История ent-master vs master", fontsize=14)

# 1. Ножницы
# ax = axes[0]
# ax.plot(df["date_e"], df["item_e"], label="item_e (ent)", lw=1.2)
# ax.plot(df["date_e"], df["item_u"], label="item_u (граница master)", lw=1.2)
# if div_date is not None:
#     ax.axvline(div_date, color="red", ls="--", lw=1, label=f"форк ({div_date.date()})")
# ax.set_ylabel("номер коммита"); ax.legend(); ax.set_title("1. Ножницы: ent vs граница master")
# ax.grid(alpha=0.3)

# 2. Смещение дат
ax = axes[1]
ax.plot(df["date_e"], df["lag_days"], color="tab:orange", lw=1)
if div_date is not None:
    ax.axvline(div_date, color="red", ls="--", lw=1)
ax.set_ylabel("date_e − date_u, дней"); ax.set_title("2. Смещение дат по доступности")
ax.grid(alpha=0.3)

# # 3. Динамика вливаний
ax = axes[0]
ax.bar(df["date_e"], df["d_item_u"], width=25, color="tab:green")
if div_date is not None:
    ax.axvline(div_date, color="red", ls="--", lw=1)
ax.set_ylabel("Δitem_u"); ax.set_title("3. Динамика вливаний истории master")
ax.grid(alpha=0.3)

for ax in axes:
    ax.xaxis.set_major_locator(mdates.YearLocator(2))
    ax.xaxis.set_major_formatter(mdates.DateFormatter("%Y"))

plt.tight_layout()
plt.savefig("report_1_3.png", dpi=150)
print("Сохранено: report_1_3.png")

# # 4. Тепловая карта зазора в днях
# fig2, ax = plt.subplots(figsize=(15, 6))
# sc = ax.scatter(df["date_e"], df["item_e"], c=df["lag_days"], cmap="inferno", s=6)
# plt.colorbar(sc, label="date_e − date_u, дней")
# if div_date is not None:
#     ax.axvline(div_date, color="red", ls="--", lw=1)
# ax.set_xlabel("дата ent-коммита"); ax.set_ylabel("item_e")
# ax.set_title("4. Тепловая карта зазора по календарю")
# ax.grid(alpha=0.3)
# plt.tight_layout(); plt.savefig("report_4.png", dpi=150)
# print("Сохранено: report_4.png")
#
# # 5. Лестница доступности
# fig3, ax = plt.subplots(figsize=(10, 10))
# ax.plot(df["item_e"], df["item_u"], lw=1.2, label="item_u(item_e)")
# ax.plot([0, df["item_e"].max()], [0, df["item_e"].max()], "k--", lw=0.8, label="y = x (синхронно)")
# if div_e is not None:
#     ax.axvline(div_e, color="red", ls="--", lw=1, label="форк")
# ax.set_xlabel("item_e"); ax.set_ylabel("item_u")
# ax.set_title("5. Лестница доступности (item_u как функция item_e)")
# ax.legend(); ax.grid(alpha=0.3)
# plt.tight_layout(); plt.savefig("report_5.png", dpi=150)
# print("Сохранено: report_5.png")
#
# # 6. Совмещённый таймлайн двух веток
# fig4, ax = plt.subplots(figsize=(15, 6))
# ax.scatter(df["date_u"], df["item_u"], s=3, color="tab:blue", label="граница master (item_u)")
# ax.scatter(df["date_e"], df["item_e"], s=3, color="tab:purple", alpha=0.5, label="ent (item_e)")
# if div_date is not None:
#     ax.axvline(div_date, color="red", ls="--", lw=1, label="форк")
# ax.set_xlabel("дата"); ax.set_ylabel("номер коммита")
# ax.set_title("6. Совмещённый таймлайн: master vs ent")
# ax.legend(); ax.grid(alpha=0.3)
# ax.xaxis.set_major_locator(mdates.YearLocator(2))
# ax.xaxis.set_major_formatter(mdates.DateFormatter("%Y"))
# plt.tight_layout(); plt.savefig("report_6.png", dpi=150)
# print("Сохранено: report_6.png")







