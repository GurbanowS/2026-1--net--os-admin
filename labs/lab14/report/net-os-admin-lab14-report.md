---
## Author
author:
  name: Гурбанов Сарча
  degrees: DSc
  orcid: 0000-0002-0877-7063
  email: 1032244850@rudn.ru
  affiliation:
    - name: Российский университет дружбы народов
      country: Российская Федерация
      postal-code: 117198
      city: Москва
      address: ул. Миклухо-Маклая, д. 6

## Title
title: "Лабораторная работа №14"
subtitle: "Настройка файловых служб Samba"
license: "CC BY"
abstract: |
  В данном отчёте представлены результаты выполнения лабораторной работы по настройке файловых служб Samba.

  Описаны настройка сервера Samba, монтирование общего ресурса на клиенте и подготовка скриптов Vagrant.

  Сделаны выводы о достижении поставленной цели.
keywords: [лабораторная работа, Samba, SMB, CIFS, Vagrant]
---

# Введение

## Цель работы

Приобретение навыков настройки доступа групп пользователей к общим ресурсам по протоколу SMB.

## Задание

- Установить и настроить сервер Samba.
- Настроить на клиенте доступ к разделяемым ресурсам.
- Написать скрипты для Vagrant, фиксирующие действия по установке и настройке Samba во внутреннем окружении виртуальных машин server и client, и внести соответствующие изменения в Vagrantfile.

# Выполнение лабораторной работы

## Настройка сервера Samba

1. На сервере перешёл в режим суперпользователя и начал установку Samba:

```bash
sudo -i
dnf -y install samba
```

![Установка Samba на сервере](image/1.png)

2. Создал группу `sambagroup` с идентификатором GID 1010 и добавил в неё пользователя `sgurbanov`:

```bash
groupadd -g 1010 sambagroup
usermod -aG sambagroup sgurbanov
```

Группа предназначена для управления правами записи в общий каталог.

![Создание группы и добавление пользователя на сервере](image/2.png)

3. Создал каталог для разделяемого ресурса и открыл конфигурационный файл Samba:

```bash
mkdir -p /srv/sambashare
nano /etc/samba/smb.conf
```

![Создание общего каталога и открытие smb.conf](image/3.png)

4. В разделе `[global]` файла `/etc/samba/smb.conf` указал рабочую группу и режим пользовательской аутентификации:

```ini
[global]
    workgroup = sgurbanov-NET
    security = user
```

Параметр `workgroup` задаёт имя рабочей группы, а `security = user` предполагает проверку учётных данных пользователя.

![Настройка рабочей группы на сервере](image/4.png)

5. В конец файла `/etc/samba/smb.conf` добавил описание общего ресурса:

```ini
[sambashare]
    comment = My Samba Share
    path = /srv/sambashare
    write list = @sambagroup
```

Параметр `comment` задаёт описание ресурса, `path` — путь к каталогу, `write list` — список пользователей и групп, которым разрешена запись. Символ `@` обозначает группу. Для записи также необходимы соответствующие права в файловой системе Linux.

![Настройка общего ресурса sambashare](image/5.png)

6. Проверил корректность конфигурационного файла:

```bash
testparm
```

Сообщение `Loaded services file OK` свидетельствует об успешной загрузке конфигурации. Роль сервера — `ROLE_STANDALONE`.

![Проверка конфигурации Samba](image/6.png)

7. Запустил службу Samba, добавил её в автозагрузку и проверил состояние:

```bash
systemctl start smb
systemctl enable smb
systemctl status smb
```

Служба имеет состояние `active (running)` и включена в автозагрузку (`enabled`).

![Запуск и проверка состояния службы smb](image/7.png)

8. Проверил наличие общих ресурсов с помощью утилиты smbclient:

```bash
smbclient -L //server
```

После ввода пустого пароля выполнен анонимный вход (`Anonymous login successful`). В списке ресурсов отображаются `print$`, `sambashare` и `IPC$`. Сообщение об отключении SMB1 не помешало получению списка ресурсов.

![Просмотр ресурсов Samba на сервере](image/8.png)

9. Просмотрел файл конфигурации межсетевого экрана для службы Samba:

```bash
less /usr/lib/firewalld/services/samba.xml
```

В описании службы указаны порты TCP 139 и 445, а также подключение службы `samba-client`.

![Открытие файла samba.xml](image/9.png)

![Содержимое файла samba.xml](image/10.png)

10. Разрешил работу Samba в межсетевом экране и применил изменения:

```bash
firewall-cmd --add-service=samba
firewall-cmd --add-service=samba --permanent
firewall-cmd --reload
```

Команды завершились сообщением `success`. Опция `--permanent` сохраняет правила для последующих запусков системы.

![Настройка межсетевого экрана на сервере](image/11.png)

11. Изменил группу-владельца общего каталога, предоставил ей права чтения, записи и выполнения, затем просмотрел контекст SELinux:

```bash
chgrp sambagroup /srv/sambashare
chmod g=rwx /srv/sambashare
cd /srv
ls -Z
```

До изменения контекста каталог `sambashare` имел тип `var_t`.

![Настройка прав доступа и просмотр контекста SELinux](image/12.png)

12. Настроил контекст безопасности SELinux для разделяемого ресурса:

```bash
semanage fcontext -a -t samba_share_t "/srv/sambashare(/.*)?"
restorecon -vR /srv/sambashare
ls -Z
```

После применения настроек тип контекста каталога изменился на `samba_share_t`. Правило распространяется на каталог и его содержимое.

![Изменение и проверка контекста SELinux](image/13.png)

13. Разрешил экспорт ресурсов Samba для чтения и записи на уровне SELinux:

```bash
setsebool samba_export_all_rw 1
setsebool samba_export_all_rw 1 -P
```

Опция `-P` сохраняет значение переключателя после перезагрузки. В учебной конфигурации этот переключатель разрешает Samba экспорт ресурсов с чтением и записью с учётом остальных ограничений доступа.

![Настройка переключателя SELinux](image/14.png)

14. Проверил сведения о текущей учётной записи, затем переключился на пользователя `sgurbanov` и создал файл в общем каталоге:

```bash
id
su sgurbanov
cd /srv/sambashare
touch sgurbanov@server.txt
```

Команда `id` была выполнена под root (UID и GID равны 0). При создании файла под `sgurbanov` сообщение об ошибке не отображалось.

![Просмотр UID и GID текущего пользователя root](image/15.png)

![Создание файла под пользователем sgurbanov на сервере](image/16.png)

15. Добавил пользователя в локальную базу учётных записей Samba:

```bash
smbpasswd -L -a sgurbanov
```

После ввода и подтверждения SMB-пароля получено сообщение `Added user sgurbanov`.

![Добавление пользователя в базу Samba](image/17.png)

## Монтирование файловой системы Samba на клиенте

1. На клиенте перешёл в режим суперпользователя и установил необходимые пакеты:

```bash
sudo -i
dnf -y install samba-client cifs-utils
```

Пакет `samba-client` содержит клиентские утилиты, а `cifs-utils` используется для монтирования ресурсов CIFS.

![Установка клиентских пакетов Samba](image/18.png)

2. Просмотрел описание службы межсетевого экрана для клиента Samba:

```bash
less /usr/lib/firewalld/services/samba-client.xml
```

В файле указан порт UDP 138 и подключение службы `netbios-ns`.

![Открытие файла samba-client.xml](image/19.png)

![Содержимое файла samba-client.xml](image/20.png)

3. Настроил межсетевой экран клиента:

```bash
firewall-cmd --add-service=samba-client
firewall-cmd --add-service=samba-client --permanent
firewall-cmd --reload
```

Все команды завершились успешно.

![Настройка межсетевого экрана на клиенте](image/21.png)

4. Создал группу `sambagroup` с тем же GID 1010 и добавил в неё пользователя:

```bash
groupadd -g 1010 sambagroup
usermod -aG sambagroup sgurbanov
```

![Создание группы и добавление пользователя на клиенте](image/22.png)

5. Открыл `/etc/samba/smb.conf` и указал рабочую группу, совпадающую с рабочей группой сервера:

```bash
nano /etc/samba/smb.conf
```

![Открытие конфигурационного файла на клиенте](image/23.png)

```ini
[global]
    workgroup = sgurbanov-NET
    security = user
```

![Настройка рабочей группы на клиенте](image/24.png)

6. Подключился к серверу под учётной записью пользователя `sgurbanov` и просмотрел доступные ресурсы:

```bash
smbclient -L //server -U sgurbanov
```

В списке отображаются `print$`, `sambashare`, `IPC$` и домашний ресурс `sgurbanov`. Просмотр осуществлялся под учётной записью Samba `SGURBANOV-NET\sgurbanov`, а не анонимно.

![Просмотр ресурсов сервера под пользователем sgurbanov](image/25.png)

7. Создал точку монтирования общего ресурса:

```bash
mkdir /mnt/samba
```

![Создание точки монтирования на клиенте](image/26.png)

8. Подмонтировал общий ресурс сервера:

```bash
mount -o username=sgurbanov,user,rw,uid=sgurbanov,gid=sambagroup //server/sambashare /mnt/samba
```

Опция `username` указывает пользователя Samba, `user` разрешает пользовательское монтирование, `rw` задаёт режим чтения и записи, а `uid` и `gid` задают отображаемые на клиенте идентификаторы владельца и группы. При подключении запрашивается SMB-пароль.

![Монтирование общего ресурса Samba](image/27.png)

9. Проверил возможность записи в общий каталог под пользователем `sgurbanov`:

```bash
su sgurbanov
cd /mnt/samba
touch sgurbanov@client.txt
```

При создании файла сообщение об ошибке не отображалось.

![Создание файла на разделяемом ресурсе с клиента](image/28.png)

10. Отмонтировал общий ресурс:

```bash
umount /mnt/samba
```

![Размонтирование общего ресурса Samba](image/29.png)

11. Создал файл для хранения учётных данных и ограничил права доступа к нему:

```bash
touch /etc/samba/smbusers
chmod 600 /etc/samba/smbusers
```

Права `600` разрешают чтение и запись только владельцу файла. Для автоматического подключения в файле учётных данных используется следующий формат (пароль скрыт):

![Создание файла учётных данных и настройка прав](image/30.png)

```ini
username=sgurbanov
password=<SMB-пароль>
```

![Содержимое файла учётных данных Samba](image/31.png)

12. Открыл файл `/etc/fstab` для настройки автоматического монтирования:

```bash
nano /etc/fstab
```

![Открытие файла fstab на клиенте](image/32.png)

Добавил строку для ресурса Samba:

```fstab
//server/sambashare /mnt/samba cifs user,rw,uid=sgurbanov,gid=sambagroup,credentials=/etc/samba/smbusers,_netdev 0 0
```

Тип файловой системы `cifs` используется для подключения SMB-ресурса. Параметр `credentials` задаёт путь к файлу учётных данных, `_netdev` указывает, что файловая система является сетевой. Последние два поля `0 0` отключают обработку ресурса утилитами dump и fsck.

![Запись о ресурсе Samba в файле fstab](image/33.png)

13. Выполнил команду монтирования ресурсов, указанных в `/etc/fstab`:

```bash
mount -a
```

На снимке зафиксирован запуск команды.

![Монтирование ресурсов из fstab](image/34.png)

## Внесение изменений в настройки внутреннего окружения виртуальных машин

1. На сервере создал каталог для конфигурационных файлов Samba и скопировал в него файл `smb.conf`:

```bash
cd /vagrant/provision/server
mkdir -p /vagrant/provision/server/smb/etc/samba
cp -R /etc/samba/smb.conf /vagrant/provision/server/smb/etc/samba/
```

![Копирование конфигурации Samba для сервера](image/35.png)

2. Создал исполняемый файл скрипта настройки сервера:

```bash
cd /vagrant/provision/server
touch smb.sh
chmod +x smb.sh
```

![Создание скрипта smb.sh на сервере](image/36.png)

3. В файле `/vagrant/provision/server/smb.sh` прописал скрипт установки и настройки Samba (значение пароля скрыто):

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
echo "Configure firewall"
firewall-cmd --add-service samba --permanent
firewall-cmd --reload
echo "Users and groups"
groupadd -g 1010 sambagroup
usermod -aG sambagroup $LOGIN
echo -ne "$PASS\n$PASS\n" | smbpasswd -L -a -s $LOGIN
echo "Make share dir"
mkdir -p /srv/sambashare
chgrp sambagroup /srv/sambashare
chmod g=rwx /srv/sambashare
echo "Tuning SELinux"
semanage fcontext -a -t samba_share_t "/srv/sambashare(/.*)?"
setsebool samba_export_all_rw 1
setsebool samba_export_all_rw 1 -P
restorecon -vR /srv/sambashare
echo "Start smb service"
systemctl enable smb
systemctl start smb
systemctl restart firewalld
```

Скрипт устанавливает пакеты, копирует конфигурацию, настраивает межсетевой экран, создаёт группу и учётную запись Samba, задаёт права доступа и контекст SELinux, запускает службу smb.

![Содержимое скрипта настройки сервера Samba](image/37.png)

4. На клиенте создал каталог для конфигурационных файлов и скопировал в него `smb.conf` и `smbusers`:

```bash
cd /vagrant/provision/client
mkdir -p /vagrant/provision/client/smb/etc/samba
cp -R /etc/samba/smb.conf /vagrant/provision/client/smb/etc/samba/
cp -R /etc/samba/smbusers /vagrant/provision/client/smb/etc/samba/
```

![Копирование конфигурации и файла учётных данных для клиента](image/38.png)

5. Создал исполняемый файл скрипта настройки клиента:

```bash
cd /vagrant/provision/client
touch smb.sh
chmod +x smb.sh
```

![Создание скрипта smb.sh на клиенте](image/39.png)

6. В файле `/vagrant/provision/client/smb.sh` прописал скрипт установки и настройки клиента Samba:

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
echo "Configure firewall"
firewall-cmd --add-service samba-client --permanent
firewall-cmd --reload
echo "Users and groups"
groupadd -g 1010 sambagroup
usermod -aG sambagroup $LOGIN
echo "Mounting dirs"
mkdir -p /srv/sambashare
echo "//server/sambashare /mnt/samba cifs user,rw,credentials=/etc/samba/smbusers,uid=sgurbanov,gid=sambagroup,_netdev 0 0" >> /etc/fstab
restorecon -vR /etc
umount /mnt/samba
mount /mnt/samba
```

Скрипт устанавливает клиентские пакеты, копирует конфигурацию и учётные данные, настраивает межсетевой экран и группу, добавляет запись в `/etc/fstab` и монтирует общий ресурс.

![Содержимое скрипта настройки клиента Samba](image/40.png)

7. В Vagrantfile добавил вызовы скриптов в разделы конфигурации виртуальных машин server и client:

```ruby
server.vm.provision "SMB server",
    type: "shell",
    preserve_order: true,
    path: "provision/server/smb.sh"

client.vm.provision "SMB client",
    type: "shell",
    preserve_order: true,
    path: "provision/client/smb.sh"
```

Настройки предусматривают запуск соответствующих shell-скриптов при выполнении provisioning Vagrant.

![Добавление скрипта настройки Samba для сервера в Vagrantfile](image/41.png)

![Добавление скрипта настройки Samba для клиента в Vagrantfile](image/42.png)

# Контрольные вопросы

1. Какова минимальная конфигурация для smb.conf для создания общего ресурса, который предоставляет доступ к каталогу /data?

```ini
[data]
    path = /data
```

При такой конфигурации используется стандартная аутентификация Samba, а права доступа также зависят от прав файловой системы.

2. Как настроить общий ресурс, который даёт доступ на запись всем пользователям, имеющим права на запись в файловой системе Linux?

- В разделе ресурса указать `read only = no` (или `writable = yes`). Права файловой системы Linux при этом продолжают действовать.

3. Как ограничить доступ на запись к ресурсу только членам определённой группы?

- Установить `read only = yes` и указать `write list = @sambagroup`. Членам группы также необходимо предоставить права записи на уровне файловой системы.

4. Какой переключатель SELinux нужно использовать, чтобы позволить пользователям получать доступ к домашним каталогам на сервере через SMB?

```bash
setsebool -P samba_enable_home_dirs on
```

5. Как ограничить доступ к определённому ресурсу только узлам из сети 192.168.10.0/24?

- В разделе соответствующего ресурса файла `/etc/samba/smb.conf` указать:

```ini
hosts allow = 192.168.10.0/24
hosts deny = ALL
```

6. Какую команду можно использовать, чтобы отобразить список всех пользователей Samba на сервере?

```bash
pdbedit -L
```

7. Что нужно сделать пользователю для доступа к ресурсу, который настроен как многопользовательский ресурс?

- Добавить свои учётные данные SMB в связку ключей ядра Linux командой `cifscreds add server` и ввести пароль. Ресурс должен быть смонтирован с опцией `multiuser`.

8. Как установить общий ресурс Samba в качестве многопользовательской учётной записи, где пользователь alice используется как минимальная учётная запись пользователя?

```bash
mount -t cifs //server/sambashare /mnt/samba -o username=alice,multiuser,sec=ntlmssp
```

9. Как можно запретить пользователям просматривать учётные данные монтирования Samba в файле /etc/fstab?

- Хранить имя пользователя и пароль в отдельном файле, доступном только root (`chmod 600`), и указать в `/etc/fstab` путь к нему с помощью параметра `credentials=/etc/samba/smbusers`.

10. Какая команда позволяет перечислить все экспортируемые ресурсы Samba, доступные на определённом сервере?

```bash
smbclient -L //server -U sgurbanov
```

# Вывод

В ходе лабораторной работы приобретены навыки настройки доступа групп пользователей к общим ресурсам по протоколу SMB. Настроены сервер Samba, права доступа к разделяемому каталогу, межсетевой экран и контекст безопасности SELinux. На клиенте выполнено подключение к ресурсу Samba, проверена возможность создания файла и подготовлена запись в `/etc/fstab` для автоматического монтирования. Созданы скрипты настройки сервера и клиента и внесены изменения в Vagrantfile.

# Список литературы {.unnumbered}

1. Королькова А. В., Кулябов Д. С. Администрирование сетевых подсистем. Лабораторная работа № 14. Настройка файловых служб Samba. С. 99–105.
2. Всё о Samba. — URL: <http://smb-conf.ru/>.

::: {#refs}
:::
