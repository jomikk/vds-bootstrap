#!/bin/bash

source ~/upload/func-pg.sh

{
  export repo=~/merge;
  export branch=origin/ent-master;
}
env-pg ${repo}
git-pg ${branch}

git-pg $(commit)

: >~/upload/diff-cherry.txt
for (( c = 0; c < 900000000; c += 1 )); do
  # 1. Вычисляем w = floor((sqrt(8c + 1) - 1) / 2)
  # Используем bc для вычислений с плавающей точкой и целочисленного корня
  w=$(echo "scale=0; (sqrt(8*$c + 1) - 1) / 2" | bc -l | cut -d. -f1)
  # 2. t = c - w*(w+1)/2
  t=$((c - w * (w + 1) / 2))
  # 3. Получаем x и y
  vanilla=$t
  ent=$((w - t))
  # echo "c=$c -> x=$x, y=$y"
  diff=$(git -C ${repo} cherry -v ${branch}~${ent} origin/master~${vanilla} | grep + | wc -l)
  {
    echo "${ent} ${vanilla} ${diff}"
  } | tee -a ~/upload/diff-cherry.txt
done

cd ${home}

