def add_path(start, target, available_versions):
    if start == target:
        return [[start]]
    paths = []
    for next in available_versions:
        if next > start:
            sub_paths = add_path(next, target, available_versions)
            for path in sub_paths:
                paths.append([start] + path)
    return paths

def main():
    target = 18
    start_versions = list(range(9, 18))
    available_versions = list(range(9, 19))  #версии с 9 до 18
    couter = 0
    total_paths = []
    total_updates = 0
    for start in start_versions:
        paths = add_path(start, target, available_versions)
        print(f"С версии {start} до {target}:")
        for path in paths:
            print(f"{' -> '.join(map(str, path))}")
            couter += 1    
        total_paths.append(paths)
    #print(total_paths)
    print("Общее кол-во путей:", couter)
    for sub in total_paths:
        total_updates += len(sub) - 1
    print("Общее кол-во обновлений:", total_updates)
if __name__ == "__main__":
    main()