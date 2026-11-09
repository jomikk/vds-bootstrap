import re,os
import matplotlib.pyplot as plt
from matplotlib.ticker import MultipleLocator

data = {}  # runner -> {"success": n, "failed": n}

with open(os.path.expanduser("~/sandbox/ci-tests/ci-runners.log")) as f:
    for line in f:
        m = re.search(
            r"job\s*:\s*\d+,\s*status\s*\(\d+\)\s*:\s*(\w+),\s*runner id\s*\(\d+\)\s*:\s*(\d+)",
            line,
        )
        if not m:
            continue
        status, runner = m.group(1), m.group(2)
        data.setdefault(runner, {"success": 0, "failed": 0})
        data[runner]["success" if status == "success" else "failed"] += 1

runners = sorted(data, key=lambda x: int(x))
succ = [data[r]["success"] for r in runners]
fail = [data[r]["failed"] for r in runners]

fig, ax = plt.subplots(figsize=(12, 6))

# --- горизонтальные серые линии через 1 ---
ax.yaxis.set_major_locator(MultipleLocator(1))   # деления каждые 1
ax.grid(axis="y", which="major", color="lightgray",
        linestyle="-", linewidth=0.8, zorder=0)

ax.bar(runners, succ, color="blue", label="success", zorder=3)
ax.bar(runners, fail, bottom=succ, color="red", label="failed", zorder=3)

ax.set_xlabel("runner id")
ax.set_ylabel("количество запусков")
ax.set_title("Запуски по runner id (синий = success, красный = failed)")
ax.legend()
plt.xticks(rotation=45)
plt.tight_layout()
plt.savefig("histogram.png", dpi=150)
plt.show()
