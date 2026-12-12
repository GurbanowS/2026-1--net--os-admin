---
## Author
author:
  name: Гурбанов Сарча
  degrees: DSc
  orcid: 0000-0002-0877-7063
  email: 103224480@rudn.ru
  affiliation:
    - name: Российский университет дружбы народов
      country: Российская Федерация
      postal-code: 117198
      city: Москва
      address: ул. Миклухо-Маклая, д. 6
title: "Лабораторная работа №14"
subtitle: "Настройка файловых служб Samba"
license: CC BY
date: today
date-format: "YYYY-MM-DD" # Example: 2025-09-06
---

# Информация

## Докладчик

- Гурбанов Сарча
- студент
- Российский университет дружбы народов
- 1032244850@rudn.ru

# Вводная часть

## Цель работы

Приобретение навыков настройки доступа групп пользователей к общим ресурсам по протоколу SMB.

## Задание

- Установить и настроить сервер Samba.
- Настроить на клиенте доступ к разделяемым ресурсам.
- Написать скрипты для Vagrant, фиксирующие действия по установке и настройке Samba во внутреннем окружении виртуальных машин server и client, и внести соответствующие изменения в Vagrantfile.

# Выполнение лабораторной работы

# Настройка сервера Samba

## Установка Samba на сервере

```bash
sudo -i
dnf -y install samba
```

![Установка Samba на сервере](image/1.png)

## Создание группы и добавление пользователя

```bash
groupadd -g 1010 sambagroup
usermod -aG sambagroup sgurbanov
```

![Создание группы и добавление пользователя на сервере](image/2.png)

Группа `sambagroup` имеет GID 1010 и используется для управления доступом на запись.

## Создание общего каталога

```bash
mkdir -p /srv/sambashare
nano /etc/samba/smb.conf
```

![Создание общего каталога и открытие smb.conf](image/3.png)

## Настройка рабочей группы сервера

```ini
[global]
    workgroup = sgurbanov-NET
    security = user
```

![Настройка рабочей группы на сервере](image/4.png)

## Настройка общего ресурса Samba

```ini
[sambashare]
    comment = My Samba Share
    path = /srv/sambashare
    write list = @sambagroup
```

![Настройка общего ресурса sambashare](image/5.png)

Параметр `write list` разрешает запись членам группы `sambagroup` при наличии прав в Linux.

## Проверка конфигурации Samba

```bash
testparm
```

![Проверка конфигурации Samba](image/6.png)

Конфигурация успешно загружена: `Loaded services file OK`.

## Запуск службы Samba

```bash
systemctl start smb
systemctl enable smb
systemctl status smb
```

![Запуск и проверка состояния службы smb](image/7.png)

Служба находится в состоянии `active (running)`.

## Просмотр ресурсов Samba на сервере

```bash
smbclient -L //server
```

![Просмотр ресурсов Samba на сервере](image/8.png)

Выполнен анонимный вход. В списке ресурсов присутствует `sambashare`.

## Просмотр конфигурации межсетевого экрана

```bash
less /usr/lib/firewalld/services/samba.xml
```

![Открытие файла samba.xml](image/9.png)

![Содержимое файла samba.xml](image/10.png)

В конфигурации службы указаны порты TCP 139 и 445.

## Настройка межсетевого экрана сервера

```bash
firewall-cmd --add-service=samba
firewall-cmd --add-service=samba --permanent
firewall-cmd --reload
```

![Настройка межсетевого экрана на сервере](image/11.png)

## Настройка прав доступа к общему каталогу

```bash
chgrp sambagroup /srv/sambashare
chmod g=rwx /srv/sambashare
cd /srv
ls -Z
```

![Настройка прав доступа и просмотр контекста SELinux](image/12.png)

## Настройка контекста SELinux

```bash
semanage fcontext -a -t samba_share_t "/srv/sambashare(/.*)?"
restorecon -vR /srv/sambashare
ls -Z
```

![Изменение и проверка контекста SELinux](image/13.png)

Тип контекста каталога изменён с `var_t` на `samba_share_t`.

## Разрешение чтения и записи в SELinux

```bash
setsebool samba_export_all_rw 1
setsebool samba_export_all_rw 1 -P
```

![Настройка переключателя SELinux](image/14.png)

## Просмотр текущей учётной записи

```bash
id
```

![Просмотр UID и GID текущего пользователя root](image/15.png)

Команда выполнена под root (UID и GID равны 0).

## Создание файла на сервере

```bash
su sgurbanov
cd /srv/sambashare
touch sgurbanov@server.txt
```

![Создание файла под пользователем sgurbanov на сервере](image/16.png)

## Добавление пользователя в базу Samba

```bash
smbpasswd -L -a sgurbanov
```

![Добавление пользователя в базу Samba](image/17.png)

Пользователь `sgurbanov` добавлен в базу Samba.

# Монтирование файловой системы Samba на клиенте

## Установка клиентских пакетов

```bash
sudo -i
dnf -y install samba-client cifs-utils
```

![Установка клиентских пакетов Samba](image/18.png)

## Просмотр конфигурации межсетевого экрана клиента

```bash
less /usr/lib/firewalld/services/samba-client.xml
```

![Открытие файла samba-client.xml](image/19.png)

![Содержимое файла samba-client.xml](image/20.png)

В конфигурации указан порт UDP 138 и служба `netbios-ns`.

## Настройка межсетевого экрана клиента

```bash
firewall-cmd --add-service=samba-client
firewall-cmd --add-service=samba-client --permanent
firewall-cmd --reload
```

![Настройка межсетевого экрана на клиенте](image/21.png)

## Создание группы на клиенте

```bash
groupadd -g 1010 sambagroup
usermod -aG sambagroup sgurbanov
```

![Создание группы и добавление пользователя на клиенте](image/22.png)

## Открытие файла smb.conf на клиенте

```bash
nano /etc/samba/smb.conf
```

![Открытие конфигурационного файла на клиенте](image/23.png)

## Настройка рабочей группы клиента

```ini
[global]
    workgroup = sgurbanov-NET
    security = user
```

![Настройка рабочей группы на клиенте](image/24.png)

## Просмотр ресурсов сервера с клиента

```bash
smbclient -L //server -U sgurbanov
```

![Просмотр ресурсов сервера под пользователем sgurbanov](image/25.png)

Просмотр выполнен под учётной записью `SGURBANOV-NET\sgurbanov`.

## Создание точки монтирования

```bash
mkdir /mnt/samba
```

![Создание точки монтирования на клиенте](image/26.png)

## Монтирование ресурса Samba

```bash
mount -o username=sgurbanov,user,rw,uid=sgurbanov,gid=sambagroup //server/sambashare /mnt/samba
```

![Монтирование общего ресурса Samba](image/27.png)

## Проверка возможности записи

```bash
su sgurbanov
cd /mnt/samba
touch sgurbanov@client.txt
```

![Создание файла на разделяемом ресурсе с клиента](image/28.png)

При создании файла сообщение об ошибке не появилось.

## Размонтирование общего ресурса

```bash
umount /mnt/samba
```

![Размонтирование общего ресурса Samba](image/29.png)

## Создание файла учётных данных

```bash
touch /etc/samba/smbusers
chmod 600 /etc/samba/smbusers
```

![Создание файла учётных данных и настройка прав](image/30.png)

## Содержимое файла учётных данных

```ini
username=sgurbanov
password=<SMB-пароль>
```

Права `600` ограничивают доступ к файлу учётных данных его владельцем. Пароль скрыт.

![Содержимое файла учётных данных Samba](image/31.png)

## Открытие файла fstab

```bash
nano /etc/fstab
```

![Открытие файла fstab на клиенте](image/32.png)

## Настройка автоматического монтирования

```fstab
//server/sambashare /mnt/samba cifs user,rw,uid=sgurbanov,gid=sambagroup,credentials=/etc/samba/smbusers,_netdev 0 0
```

Опция `_netdev` указывает, что ресурс является сетевым, а `credentials` задаёт файл учётных данных.

![Запись о ресурсе Samba в файле fstab](image/33.png)

## Монтирование ресурсов из fstab

```bash
mount -a
```

![Монтирование ресурсов из fstab](image/34.png)

Выполнена команда монтирования ресурсов из `/etc/fstab`.

# Внесение изменений в настройки внутреннего окружения виртуальных машин

## Копирование конфигурации сервера

```bash
cd /vagrant/provision/server
mkdir -p /vagrant/provision/server/smb/etc/samba
cp -R /etc/samba/smb.conf /vagrant/provision/server/smb/etc/samba/
```

![Копирование конфигурации Samba для сервера](image/35.png)

## Создание скрипта настройки сервера

```bash
cd /vagrant/provision/server
touch smb.sh
chmod +x smb.sh
```

![Создание скрипта smb.sh на сервере](image/36.png)

## Скрипт настройки сервера Samba: Установка пакетов и копирование конфигурации

```bash
#!/bin/bash
LOGIN=sgurbanov
PASS='<SMB-пароль>'
echo "Provisioning script $0"
echo "Install needed packages"
dnf -y install samba samba-client cifs-utils
echo "Copy configuration files"
cp -R /vagrant/provision/server/smb/etc/* /etc
chown -R root:root /etc/samba/*
restorecon -vR /etc
```

## Скрипт настройки сервера Samba: Межсетевой экран и пользователи

```bash
echo "Configure firewall"
firewall-cmd --add-service samba --permanent
firewall-cmd --reload
echo "Users and groups"
groupadd -g 1010 sambagroup
usermod -aG sambagroup $LOGIN
echo -ne "$PASS\n$PASS\n" | smbpasswd -L -a -s $LOGIN
```

## Скрипт настройки сервера Samba: Общий каталог и SELinux

```bash
echo "Make share dir"
mkdir -p /srv/sambashare
chgrp sambagroup /srv/sambashare
chmod g=rwx /srv/sambashare
echo "Tuning SELinux"
semanage fcontext -a -t samba_share_t "/srv/sambashare(/.*)?"
setsebool samba_export_all_rw 1
setsebool samba_export_all_rw 1 -P
restorecon -vR /srv/sambashare
```

## Скрипт настройки сервера Samba: Запуск службы

```bash
echo "Start smb service"
systemctl enable smb
systemctl start smb
systemctl restart firewalld
```

## Скрипт настройки сервера Samba: результат редактирования

![Содержимое скрипта настройки сервера Samba](image/37.png){height=70%}

## Копирование конфигурации клиента

```bash
cd /vagrant/provision/client
mkdir -p /vagrant/provision/client/smb/etc/samba
cp -R /etc/samba/smb.conf /vagrant/provision/client/smb/etc/samba/
cp -R /etc/samba/smbusers /vagrant/provision/client/smb/etc/samba/
```

![Копирование конфигурации и файла учётных данных для клиента](image/38.png)

## Создание скрипта настройки клиента

```bash
cd /vagrant/provision/client
touch smb.sh
chmod +x smb.sh
```

![Создание скрипта smb.sh на клиенте](image/39.png)

## Скрипт настройки клиента Samba: Установка и копирование конфигурации

```bash
#!/bin/bash
LOGIN=sgurbanov
echo "Provisioning script $0"
mkdir -p /mnt/samba
echo "Install needed packages"
dnf -y install samba-client cifs-utils
echo "Copy configuration files"
cp -R /vagrant/provision/client/smb/etc/* /etc
chown -R root:root /etc/samba/*
restorecon -vR /etc
```

## Скрипт настройки клиента Samba: Межсетевой экран и пользователи

```bash
echo "Configure firewall"
firewall-cmd --add-service samba-client --permanent
firewall-cmd --reload
echo "Users and groups"
groupadd -g 1010 sambagroup
usermod -aG sambagroup $LOGIN
```

## Скрипт настройки клиента Samba: Настройка монтирования

```bash
echo "Mounting dirs"
mkdir -p /srv/sambashare
echo "//server/sambashare /mnt/samba cifs user,rw,credentials=/etc/samba/smbusers,uid=sgurbanov,gid=sambagroup,_netdev 0 0" >> /etc/fstab
restorecon -vR /etc
umount /mnt/samba
mount /mnt/samba
```

## Скрипт настройки клиента Samba: результат редактирования

![Содержимое скрипта настройки клиента Samba](image/40.png)

## Подключение серверного скрипта в Vagrantfile

```ruby
server.vm.provision "SMB server",
    type: "shell",
    preserve_order: true,
    path: "provision/server/smb.sh"
```

![Добавление скрипта настройки Samba для сервера в Vagrantfile](image/41.png)

## Подключение клиентского скрипта в Vagrantfile

```ruby
client.vm.provision "SMB client",
    type: "shell",
    preserve_order: true,
    path: "provision/client/smb.sh"
```

![Добавление скрипта настройки Samba для клиента в Vagrantfile](image/42.png)

# Заключение

## Вывод

Приобретены навыки настройки доступа групп пользователей к общим ресурсам по протоколу SMB. Настроены сервер Samba, права доступа и SELinux. На клиенте выполнено подключение общего ресурса и проверена возможность записи. Подготовлены скрипты настройки виртуальных машин и внесены изменения в Vagrantfile.

