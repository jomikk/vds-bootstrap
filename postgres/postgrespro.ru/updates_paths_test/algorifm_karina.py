
# python3 algorifm_karina.py

# Карина Лицкевич (17.10.2025 16:39):
all_paths = []


# For each enterprise version list all pageinspect versions that were default for it
# ext_versions = {
#     9  : ['1.6'],
#     10 : ['1.7'],
#     11 : ['1.8'],
#     12 : ['1.9'],
#     13 : ['1.9', '1.9.1'],
#     14 : ['1.9.2', '1.9.3'],
#     15 : ['1.11.1', '1.11.2'],
#     16 : ['1.12.1', '1.12.2'],
#     17 : ['1.12.1', '1.12.2'],
#     18 : ['1.13'],
# }
# нельзя прейти от 13(1.9.1) -/-> 14(1.9.2)

ext_versions = {
    9  : ['1.6'],
    10 : ['1.7'],
    11 : ['1.8'],
    12 : ['1.9'],
    13 : ['1.9'],
    14 : ['1.9.2'],
    15 : ['1.11.1'],
    16 : ['1.12.1'],
    17 : ['1.12.1'],
    18 : ['1.13'],
}


# For each vanilla version specify pageinspect version that was default for it
vanilla_ext_versions = {
    9  : '1.5',
    10 : '1.6',
    11 : '1.7',
    12 : '1.7',
    13 : '1.8',
    14 : '1.9',
    15 : '1.11',
    16 : '1.12',
    17 : '1.12',
    18 : '1.13',
}


def generate_paths_rec(postgres_redaction, postgres_version, extension_version, path):
    # Add current version to the path
    path.append((postgres_redaction, postgres_version, extension_version))


    # End of recursion
    if (postgres_redaction == 'e' and postgres_version == 18 and extension_version == '1.13'):
        # TODO: Do everything that shoud be done in the end
        all_paths.append(path.copy())
        # Return `path` stack to the initial state
        path.pop()
        return


    if (postgres_redaction == 'v'):
        # No need to check updates from vanilla to vanilla and pageinspect
        # updates within vanilla, only upgrade to enterise
        for next_postgres_version in range(postgres_version, 19):
            # TODO: Do pg_upgrade
            for next_extension_version in ext_versions[next_postgres_version]:
                # TODO Do extension update
                generate_paths_rec('e', next_postgres_version, next_extension_version, path)
    else:
        # Upgrade pageinspect, if possible
        for next_extension_version in ext_versions[postgres_version]:
            # Note that for one postgres version ext_versions could be compared
            # just using strig comparison and it will be correct
            if next_extension_version > extension_version:
                generate_paths_rec('e', postgres_version, next_extension_version, path)
        # Now check postgres upgrades
        for next_postgres_version in range(postgres_version + 1, 19):
            # TODO: Do pg_upgrade
            for next_extension_version in ext_versions[next_postgres_version]:
                # TODO Do extension update
                generate_paths_rec('e', next_postgres_version, next_extension_version, path)


    # Return `path` stack to the initial state
    path.pop()
    return


def generate_paths():
    # Start with vanilla versions
    for postgres_version in range(12,19):
        # TODO: Install vanilla version
        # TODO: Create extension
        generate_paths_rec('v', postgres_version, vanilla_ext_versions[postgres_version], [])


    # Start with enterise version
    for postgres_version in range(9,19):
        # TODO: Install vanilla version
        for extension_version in ext_versions[postgres_version]:
            # TODO: Create extension of the specified version
            generate_paths_rec('e', postgres_version, extension_version, [])


if __name__ == "__main__":
    generate_paths()
    print(f"Общее кол-во путей: {len(all_paths)}")
    with open('upgrade_paths.txt', 'w', encoding='utf-8') as f:
        for path in all_paths:
            f.write(str(path))
            f.write('\n')