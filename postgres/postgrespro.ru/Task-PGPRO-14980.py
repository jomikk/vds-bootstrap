
# python /home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/Task-PGPRO-14980.py

import matplotlib.pyplot as plt
import matplotlib.patches as patches

def dot(ax, point, radius=1, color='red'):
    x, y = point
    ax.scatter(x, y, color=color, s=radius)
    return dot

def range(ax, lower, upper, label='', facecolor='blue', edgecolor='red', alpha=0.5):
    """
    Рисует прямоугольник по главной диагонали

    Параметры:
    ax - оси matplotlib
    a - кортеж (x1, y1) - первая точка главной диагонали
    b - кортеж (x2, y2) - вторая точка главной диагонали
    label - текст надписи
    edgecolor - цвет границы
    facecolor - цвет заливки
    alpha - прозрачность (0-1)
    """
    x1, y1 = lower
    x2, y2 = upper

    # Вычисляем левый нижний угол (min по x и min по y)
    x_min = min(x1, x2)
    y_min = min(y1, y2)

    # Вычисляем ширину и высоту
    width = abs(x2 - x1)
    height = abs(y2 - y1)

    # Создаем прямоугольник
    range = patches.Rectangle(
        (x_min, y_min),  # левый нижний угол
        width,
        height,
        edgecolor=edgecolor,
        facecolor=facecolor,
        alpha=alpha
    )

    # Добавляем на оси
    ax.add_patch(range)

    # Добавляем текст (по центру или в указанной позиции)
    if label:
        # Позиция для текста - центр прямоугольника
        text_x = x_min
        text_y = y_min

        # Автоматически выбираем цвет текста для контраста
        # (можно оставить фиксированный или вычислять)
        ax.text(text_x, text_y, label,
                fontsize=8,
                color='white',
                ha='left',
                va='bottom'
                )

    return range

# Создаем фигуру и оси
fig, ax = plt.subplots()

dot(ax, (3, 6, ), 3)
range(ax, (1, 3, ), (7, 11, ),'p-0')
range(ax, (7, 11, ), (13, 15, ),'p-1')
range(ax, (13, 15, ), (15, 17, ),'p-2')
range(ax, (15, 17, ), (19, 21, ),'p-3')
range(ax, (5, 15, ), (13, 17, ),'p-4')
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

# Настройка отображения
plt.xlim(0, 25)
plt.ylim(0, 25)
plt.gca().set_aspect('equal')
plt.grid(True, alpha=0.3)  # Добавил сетку для наглядности
plt.show()
