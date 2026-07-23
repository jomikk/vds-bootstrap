# count.gdb
set pagination off
set $count = 0

break MemoryContextDeleteOnly
commands
  set $count = $count + 1
  printf "MemoryContextDeleteOnly: %d\n", $count
  continue
end

run