#!/usr/bin/env python3
import sys

def get_fragments(text, marker="==="):
    parts = text.split(marker)
    return [parts[i] for i in range(1, len(parts) - 1, 2)]

def remove_fragments(text, fragments_to_remove, marker="==="):
    parts = text.split(marker)
    result = [parts[0]]
    for i in range(1, len(parts) - 1, 2):
        if parts[i] not in fragments_to_remove:
            result.append(marker)
            result.append(parts[i])
        result.append(parts[i + 1])
    return "".join(result)

file1, file2 = sys.argv[1], sys.argv[2]

with open(file1) as f: text1 = f.read()
with open(file2) as f: text2 = f.read()

frags1 = get_fragments(text1)
frags2 = get_fragments(text2)

common = set(frags1) & set(frags2)
print(f"Общих фрагментов: {len(common)}")

with open(file1 + '.cleaned', 'w') as f:
    f.write(remove_fragments(text1, common))
with open(file2 + '.cleaned', 'w') as f:
    f.write(remove_fragments(text2, common))


# python3 ./bash/clean_diff.py ~/textdiff31.txt ~/textdiff32.txt