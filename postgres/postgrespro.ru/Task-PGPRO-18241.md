

#### SSH Proxmox

В `Server View` по ПКМ на `Virtual Machine 1014 (ubuntu-25.10-x86-64-project-rp-latest-template) on node 'asusnode5'`
выбрать - clone, и выполнить в режиме (Mode) - `Full Clone`


Узнать ip адрес ВМ изнутри:

```bash
ip a
```

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'packer' ssh packer@10.5.56.57
```

Выполнение одиночных команд без интерактивности.
Если необходимо выполнить команду и получить текстовый вывод,
TTY не нужен и даже может мешать, поэтому используем ключ -T.

```bash
sshpass -p 'packer' ssh -T packer@10.5.56.57 "mkdir -p ~/upload; ls -la ~/"
```


```bash
# update and upgrade VM
sudo apt update -y; sudo apt upgrade -y;

# on VM (ubuntu) add packages
sudo apt install systemd-coredump build-essential gcc libreadline-dev zlib1g-dev flex bison gdb libxml2-dev libxslt-dev libssl-dev libxml2-utils xsltproc ccache pkg-config icu-devtools libicu-dev liblz4-dev libipc-run-perl git tmux mc micro libtool pandoc automake autotools-dev libevent-dev libunwind-dev libzstd-dev libldap2-dev tcl-dev libperl-dev python3-dev libfuse-perl valgrind gettext systemtap-sdt-dev lcov -y;
```

```bash
# Копирование с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/pgpro-build.sh packer@10.5.56.57:~/upload

# Изменяем 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/pgpro-build.sh; ls -la ~/upload;"
```

```bash
# Из ВМ можно запустить скрипт сборки БД:
~/upload/pgpro-build.sh
```


```bash
# Копируем дамп на ВМ:
# 1
sshpass -p 'packer' scp -l ~/Downloads/r2_cred_debt.dmp.gz packer@10.5.56.57:~/upload
# 2
rsync -avh --progress ~/Downloads/r2_cred_debt.dmp.gz packer@10.5.56.57:~/upload

# Наблюдаем загрузку в ВМ:
watch -n 1 "ls -hla upload/$(ls -a -1 upload/ | grep r2_cred)"
```

```text
Ошибка на ВМ:

r2_cred_debt.dmp.gz
3.52G  46%    7.54MB/s    0:08:40  rsync: [receiver] write failed on "/home/packer/upload/r2_cred_debt.dmp.gz": No space left on device (28)

Увеличить виртуальный диск в Proxmox VE:

В веб-интерфейсе выберите ВМ.

Перейдите на вкладку Hardware.

Выберите диск (обычно Hard Disk (scsi0) или vda).

Нажмите Disk Action -> Resize.

Укажите новый размер (например, +5G или 20G).

Далее вносим изменения в fs внутри ВМ:
```

```bash
# Проверить, что ядро увидело новый размер диска:
sudo fdisk -l /dev/vda

# Расширить раздел 1 на диске vda
sudo growpart /dev/vda 1

# Расширить файловую систему (ext4):
sudo resize2fs /dev/vda1

# Проверка что все Ок:
df -h / ; df; sudo fdisk -l /dev/vda
```





