import numpy as np
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d import Axes3D  # Для 3D проекции
from scipy.interpolate import griddata
import time


# Включаем интерактивный режим
plt.ion()

# Создаём 2D-фигуру один раз
fig, ax = plt.subplots(figsize=(10, 8))

# Переменные для хранения данных
ent = []
vanilla = []
diff = []

while True:
    data = np.loadtxt('/tmp/diff-cherry-3D.txt', delimiter = ' ', comments = '#', skiprows = 12)

    ent = data[:, 0]
    vanilla = data[:, 1]
    diff = data[:, 2]

    ax.clear()
    xi = np.linspace(ent.min(), ent.max(), 400)
    yi = np.linspace(vanilla.min(), vanilla.max(), 400)
    xi, yi = np.meshgrid(xi, yi)
    zi = griddata((ent, vanilla), diff, (xi, yi), method='cubic')

    # Основные линии уровня
    contour = ax.contour(xi, yi, zi, levels=30, colors='black', linewidths=1)
    ax.clabel(contour, inline=True, fontsize=9, fmt='%d')

    ax.set_xlabel('ent')
    ax.set_ylabel('vanilla')
    ax.set_title(r'diff=\$(git -C ${repo} cherry -v origin/ent-master~${ent} origin/master~${vanilla} | grep + | wc -l)')

    # Перерисовываем и даём время на отображение
    plt.draw()
    plt.pause(0.1)

    # Ждём N секунд до следующего обновления
    time.sleep(15)  # 5 секунд




