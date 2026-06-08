import numpy as np
import matplotlib.pyplot as plt
from scipy import stats

# diff - ваш список разностей
diff = [7, 7, 4, 4, 4, 8, 23, 4, 26, 7, 18, 10, 12, 7, 13, 8, 33, 21, 20, 8, 13, 12, 8, 7, 13, 8, 4, 11, 11, 4, 7, 15, 9, 12, 11, 3, 4, 21, 9, 4, 6, 4, 11, 11, 7, 7, 8, 28, 24, 29, 8, 29, 4, 3, 13, 16, 3, 4, 3, 21, 4, 7, 27, 7, 10, 29, 15, 4, 7, 7, 17, 13, 3, 10, 26, 2, 19, 17, 6, 15, 3, 7, 7, 4, 16, 4, 28, 15, 13, 15, 9, 4, 20]

from collections import Counter
# table = [[value, count] for value, count in sorted(Counter(diff).items())]

counter = Counter(diff)
values = sorted(counter.keys())
counts = [counter[v] for v in values]

print('\n'.join(f"{k}: {counter[k]}" for k in sorted(counter)))

plt.bar(values, counts, color='skyblue', edgecolor='black')
plt.xlabel('Значение')
plt.ylabel('Количество')
plt.title('Распределение значений diff')
plt.show()

# # 1. Параметры нормального распределения
# mean = np.mean(diff)
# std = np.std(diff)
#
# print(f"Среднее: {mean}")
# print(f"Стандартное отклонение: {std}")
#
# # 2. Сгенерировать нормальное распределение
# normal_dist = np.random.normal(mean, std, 1000)
#
# # 3. Построить гистограмму
# plt.hist(diff)
# # plt.hist(diff, bins=10, density=True, alpha=0.7, label='Данные')
# # x = np.linspace(min(diff), max(diff), 100)
# # plt.plot(x, stats.norm.pdf(x, mean, std), 'r-', label='Нормальное распределение')
# plt.legend()
# plt.show()
