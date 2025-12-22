
https://github.com/qemu/qemu

#### 1. Основные пакеты:

```bash
sudo dnf install -y qemu qemu-kvm qemu-img nbd
```

```bash
qemu-kvm --version
```

Если нужно что-то еще можно всегда поискать:
```bash
 dnf search qemu
```

Для удобства работы с разделами и файловыми системами: util-linux e2fsprogs parted

Прежде проверим установлены ли они:
```bash
dnf list installed util-linux e2fsprogs parted
```
```terminaloutput
Updating and loading repositories:
Repositories loaded.
Installed packages
e2fsprogs.x86_64  1.47.2-3.fc42 a30739d376de46a09589f37704cfe359
parted.x86_64     3.6-11.fc42   a30739d376de46a09589f37704cfe359
util-linux.x86_64 2.40.4-7.fc42 a30739d376de46a09589f37704cfe359

Available packages
parted.i686       3.6-11.fc42   fedora
util-linux.i686   2.40.4-7.fc42 fedora

```

Если нет, установить:
```bash
sudo dnf install -y util-linux e2fsprogs parted
```

Если нужны дополнительные форматы образов:

```bash
sudo dnf install -y libguestfs-tools
```


#### Упрощенный скрипт для эмуляции SATA диска.

1. Установка зависимостей (если нужно)

```bash
mkdir -p ~/qemu-kvm/v-hdd
```

2. Создаем образ диска

```bash
cd ~/qemu-kvm/v-hdd && qemu-img create -f qcow2 virtual_ssd.qcow2 10G
ls -la ~/qemu-kvm/v-hdd
cd -
```

Загружаем модуль NBD

```bash
sudo modprobe nbd max_part=8
```

Подключаем образ через NBD (для Fedora обычно используется /dev/nbd0)

```bash
sudo qemu-nbd --connect=/dev/nbd0 ~/qemu-kvm/v-hdd/virtual_ssd.qcow2
```

Далее работаем как с обычным диском

```bash
sudo fdisk -l /dev/nbd0
```
```bash
echo -e "n\np\n1\n\n\nw" | sudo fdisk /dev/nbd0
```
```bash
sudo mkfs.ext4 /dev/nbd0p1
```
```bash
mkdir -p ~/qemu-kvm/mnt/sata-hdd
tree ~/qemu-kvm
```
```bash
sudo mount /dev/nbd0p1 ~/qemu-kvm/mnt/sata-hdd
```

```bash
sudo chmod a+rw ~/qemu-kvm/mnt/sata-hdd
```

Тест
```bash
# Для просмотра разделов (если они есть)
sudo parted /dev/nbd0 print
```



После работы

```bash
sudo umount ~/qemu-kvm/mnt/sata-hdd
sudo qemu-nbd --disconnect /dev/nbd0
sudo rmmod nbd
```
