import numpy as np
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d import Axes3D  # Для 3D проекции
from scipy.interpolate import griddata

# 1. Загрузка данных из файла
# Предполагается, что данные разделены пробелами или табуляцией
# delimiter	Разделитель столбцов	delimiter=':'
# skiprows	Пропустить N строк в начале	skiprows=1 (пропустить заголовок)
# comments	Символ комментария	comments='#'
# usecols	Загрузить только определённые столбцы	usecols=(0, 2) (только 0 и 2)
# dtype	Тип данных	dtype=np.int32
data = np.loadtxt(f"/home/jomikk/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/git/diff-cherry.txt", delimiter = ' ', comments = '#', skiprows = 12)

# 2. Разделение на столбцы
ent = data[:, 0]
vanilla = data[:, 1]
diff = data[:, 2]

# ----------------------------------------------------------------------------------------------------------------------
# График 2D - изолинии.
fig, ax = plt.subplots(figsize=(10, 8))

# Создание регулярной сетки для интерполяции
xi = np.linspace(0, 150, 400)
yi = np.linspace(0, 150, 400)
# xi = np.linspace(ent.min(), ent.max(), 400)
# yi = np.linspace(vanilla.min(), vanilla.max(), 400)
xi, yi = np.meshgrid(xi, yi)

# Интерполяция z на сетку
zi = griddata((ent, vanilla), diff, (xi, yi), method='cubic')

# Основные линии уровня
contour = plt.contour(xi, yi, zi, levels=10, colors='black', linewidths=1)

# Подписи значений на линиях
plt.clabel(contour, inline=True, fontsize=9, fmt='%d')

# ----------------------------------------------------------------------------------------------------------------------
# График 3D

# fig = plt.figure(figsize=(10, 7))
# ax = fig.add_subplot(111, projection='3d')

# Вариант 1: Точечный график (Scatter)
# ax.scatter(ent, vanilla, diff, c=diff, cmap='viridis', s=1)

# Вариант 2: График поверхности (Wireframe) - если данные сеточные (grid)
# Для этого нужно преобразовать x, y в сетку, если они не сеточные:
# xi = np.linspace(ent.min(), ent.max(), 100)
# yi = np.linspace(vanilla.min(), vanilla.max(), 100)
# xi, yi = np.meshgrid(xi, yi)
# zi = griddata((ent, vanilla), diff, (xi, yi), method='linear')
# ax.plot_wireframe(xi, yi, zi, color='blue', linewidth=0.5)

ax.set_xlabel('ent')
ax.set_ylabel('vanilla')
# ax.set_zlabel('diff')

ax.set_title(r'diff=\$(git -C ${repo} cherry -v origin/ent-master~${ent} origin/master~${vanilla} | grep + | wc -l)')

plt.show()
