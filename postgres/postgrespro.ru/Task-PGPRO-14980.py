
# python /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/Task-PGPRO-14980.py

import matplotlib.pyplot as plt
import matplotlib.patches as patches
from matplotlib.patches import Circle

def dot(ax, point, radius=1, color='red'):
    x, y = point
    ax.scatter(x, y, color=color, s=radius)
    return dot

def key(ax, point, radius=0.1, color='red'):
    circle = Circle(point, radius=radius, color=color, alpha=1)
    ax.add_patch(circle)
    return

def range(ax, lower, upper, label='', facecolor='blue', edgecolor='red', alpha=0.5):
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

fig, ax = plt.subplots()


# Add your ranges and dots. -----------


key(ax, (10, 16, ))
key(ax, (15, 5, ))

range(ax, (1, 3, ), (7, 11, ),'p-0')
range(ax, (7, 11, ), (13, 15, ),'p-1')
range(ax, (13, 15, ), (15, 17, ),'p-2')
range(ax, (15, 17, ), (19, 21, ),'p-3')
range(ax, (5, 15, ), (13, 17, ),'p-4', 'black')
range(ax, (9, 2, ), (19, 7, ),'p-5')
range(ax, (8, 7, ), (12, 10, ),'p-6')

# # Рисуем прямоугольники по главной диагонали
# range(ax, (1, 3,), (7, 11), 'p-1')
# range(ax, (7, 11), (13, 15), 'p-2')
# range(ax, (13, 15), (15, 17), 'p-3')
# range(ax, (15, 17), (17, 21), 'p-4')
#
# # Прямоугольники с другими цветами
# range(ax, (5, 15), (13, 17), 'p-5', facecolor='black')
# range(ax, (9, 2), (19, 7), 'p-8', edgecolor='yellow', facecolor='black')
# range(ax, (8, 7), (12, 10), 'p-9', edgecolor='yellow', facecolor='black')
# range(ax, (6, 10), (13, 17), 'p-6', edgecolor='yellow', facecolor='grey')
# range(ax, (8, 12), (13, 19), 'p-7', edgecolor='yellow', facecolor='grey')

# dot(ax, (3,6),3)
# dot(ax, (15,5),3)

# Show. -------------------------------
plt.xlim(0, 25)
plt.ylim(0, 25)
plt.gca().set_aspect('equal')
plt.grid(True, alpha=0.3)
plt.show()
