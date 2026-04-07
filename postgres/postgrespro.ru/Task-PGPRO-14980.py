import matplotlib.pyplot as plt
import matplotlib.patches as patches

fig, ax = plt.subplots()

g2_part1 = patches.Rectangle(
    (1, 3),   # координаты левого нижнего угла (x, y)
    6,           # ширина
    8,           # высота
    edgecolor='red',
    facecolor='blue',
    alpha=0.5
)
ax.text(1, 3.5, 'g2_part1', fontsize=10, color='white')

g2_part2 = patches.Rectangle(
    (7,11),   # координаты левого нижнего угла (x, y)
    6,           # ширина
    4,           # высота
    edgecolor='red',
    facecolor='blue',
    alpha=0.5
)
g2_part3 = patches.Rectangle(
    (13,15),   # координаты левого нижнего угла (x, y)
    2,           # ширина
    2,           # высота
    edgecolor='red',
    facecolor='blue',
    alpha=0.5
)
g2_part4 = patches.Rectangle(
    (15,17),   # координаты левого нижнего угла (x, y)
    2,           # ширина
    4,           # высота
    edgecolor='red',
    facecolor='blue',
    alpha=0.5
)

g2_part5_1 = patches.Rectangle(
    (5,15),   # координаты левого нижнего угла (x, y)
    8,           # ширина
    2,           # высота
    edgecolor='yellow',
    facecolor='black',
    alpha=0.5
)
g2_part5_2 = patches.Rectangle(
    (6,10),   # координаты левого нижнего угла (x, y)
    7,           # ширина
    7,           # высота
    edgecolor='yellow',
    facecolor='grey',
    alpha=0.5
)
g2_part5_3 = patches.Rectangle(
    (8,12),   # координаты левого нижнего угла (x, y)
    5,           # ширина
    7,           # высота
    edgecolor='yellow',
    facecolor='grey',
    alpha=0.5
)

ax.add_patch(g2_part1)
ax.add_patch(g2_part2)
ax.add_patch(g2_part3)
ax.add_patch(g2_part4)
ax.add_patch(g2_part5_1)
ax.add_patch(g2_part5_2)
ax.add_patch(g2_part5_3)

plt.xlim(0, 25)
plt.ylim(0, 25)
plt.gca().set_aspect('equal')
plt.show()