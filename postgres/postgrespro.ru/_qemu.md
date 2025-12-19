


#### 1. Основные пакеты:

sudo dnf install -y qemu qemu-kvm qemu-img qemu-block-extra nbd
3. 
4. Для удобства работы с разделами и файловыми системами:
   bash
   sudo dnf install util-linux e2fsprogs parted
4. Если нужны дополнительные форматы образов:
   bash
   sudo dnf install libguestfs-tools
   Упрощенный скрипт для эмуляции SATA диска:
   bash
   #!/bin/bash

# Установка зависимостей (если нужно)
# sudo dnf install qemu-img nbd util-linux e2fsprogs -y

# Создаем образ диска
qemu-img create -f qcow2 virtual_ssd.qcow2 10G

# Загружаем модуль NBD
sudo modprobe nbd max_part=8

# Подключаем образ через NBD
# Для Fedora обычно используется /dev/nbd0
sudo qemu-nbd --connect=/dev/nbd0 virtual_ssd.qcow2

# Далее работаем как с обычным диском
sudo fdisk -l /dev/nbd0
echo -e "n\np\n1\n\n\nw" | sudo fdisk /dev/nbd0
sudo mkfs.ext4 /dev/nbd0p1
sudo mount /dev/nbd0p1 /mnt

# После работы
# sudo umount /mnt
# sudo qemu-nbd --disconnect /dev/nbd0
# sudo rmmod nbd