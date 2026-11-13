
# python /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/Task-PGPRO-14980.py

import matplotlib.pyplot as plt
import matplotlib.patches as patches

fig, ax = plt.subplots()

def key(point, radius=0.1, color='red', ax=ax):
    circle = patches.Circle(point, radius=radius, color=color, alpha=1)
    ax.add_patch(circle)
    return

def range(lower, upper, label='', facecolor='blue', edgecolor='red', alpha=0.5, ax=ax):
    x1, y1 = lower
    x2, y2 = upper

    x_min, y_min = (min(x1, x2), min(y1, y2))
    width, height  = (abs(x2 - x1), abs(y2 - y1))

    rectangle = patches.Rectangle(
        (x_min, y_min), width, height,
        facecolor=facecolor, edgecolor=edgecolor, alpha=alpha
    )

    ax.add_patch(rectangle)

    if label:
        text_x, text_y = (x_min, y_min)
        ax.text(text_x, text_y, label, fontsize=8, color='white', ha='left', va='bottom')

    return rectangle

# Range. ------------------------------
range((1, 3, ), (7, 11, ),'g2_part1')
range((7, 11, ), (13, 15, ),'g2_part2')
range((13, 15, ), (15, 17, ),'g2_part3')
range((15, 17, ), (19, 21, ),'g2_part4')
range((5, 15, ), (13, 17, ),'g2_part5', 'black')

# Show. -------------------------------
plt.xlim(0, 25)
plt.ylim(0, 25)
plt.gca().set_aspect('equal')
plt.grid(True, alpha=0.3)
plt.show()
