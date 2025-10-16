import matplotlib.pyplot as plt


import matplotlib.pyplot as plt
import numpy as np

t = np.linspace(-10, 10, 100)
sig = 1 / (1 + np.exp(-t))

fig, ax = plt.subplots()

ax.axhline(y='222', color="grey")
#ax.axhline(y=0.5, color="black", linestyle=":")
ax.axhline(y='22332', color="grey")

ax.axvline(x=1, color="grey")
ax.axvline(x=100, color="grey")
ax.axvline(x=200, color="grey")

#ax.axline((0, 0.5), slope=0.25, color="black", linestyle=(0, (5, 5)))
ax.plot(t, sig, linewidth=2, label=r"$\sigma(t) = \frac{1}{1 + e^{-t}}$")
ax.set(xlim=(-50, 250), xlabel="extra")
ax.legend(fontsize=14)

plt.title("Диапазон значений бинарного индекса.")
#plt.xlabel("extra")
plt.ylabel("order_date")

plt.show()

