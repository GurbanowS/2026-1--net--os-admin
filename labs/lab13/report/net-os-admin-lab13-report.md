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
title: "Лабораторная работа №13"
subtitle: "Настройка NFS"
license: "CC BY"
abstract: |
   В отчёте описаны настройка сервера NFSv4, монтирование удалённых ресурсов на клиенте, 
   подключение каталогов веб-сервера и пользователя, а также подготовка сценариев Vagrant.
keywords: [лабораторная работа, NFS, NFSv4, Vagrant]
---

# Введение

## Цель работы

Приобретение навыков настройки сервера NFS для удалённого доступа к ресурсам.

## Задание

- Установить и настроить сервер NFSv4.
- Подмонтировать удалённый ресурс на клиенте.
- Подключить каталог с контентом веб-сервера к дереву NFS.
- Подключить каталог для удалённой работы пользователя sgurbanov к дереву NFS.
- Написать скрипты для Vagrant, фиксирующие действия по установке и настройке сервера NFSv4 во внутреннем окружении виртуальных машин server и client, и внести соответствующие изменения в Vagrantfile.

# Выполнение лабораторной работы

## Настройка сервера NFSv4

На виртуальной машине `server` перешёл в режим суперпользователя и выполнил установку пакета `nfs-utils`, необходимого для работы с сетевой файловой системой NFS.

```bash
sudo -i
dnf -y install nfs-utils
```

![Установка пакета nfs-utils на сервере](image/1.png)

Создал каталог `/srv/nfs`, который используется в качестве корня дерева NFS:

```bash
mkdir -p /srv/nfs
```

![Создание корневого каталога NFS](image/2.png)

В файле `/etc/exports` указал каталог, доступный всем клиентам только для чтения. Символ `*` разрешает доступ с любых узлов, а параметр `ro` запрещает запись через данный экспорт.

```text
/srv/nfs *(ro)
```

![Настройка экспорта корневого каталога](image/3.png)

Задал контекст безопасности SELinux для каталога и его содержимого, после чего применил изменения:

```bash
semanage fcontext -a -t nfs_t "/srv/nfs(/.*)?"
restorecon -vR /srv/nfs
```

В результате контекст каталога `/srv/nfs` изменился с `var_t` на `nfs_t`.

![Настройка контекста безопасности SELinux](image/4.png)

Запустил службу NFS и включил её автоматический запуск при загрузке операционной системы:

```bash
systemctl start nfs-server.service
systemctl enable nfs-server.service
```

![Запуск службы nfs-server и настройка автозапуска](image/5.png)

Разрешил работу службы NFS в межсетевом экране. Параметр `--permanent` сохраняет правило, а команда `--reload` применяет постоянную конфигурацию.

```bash
firewall-cmd --add-service=nfs
firewall-cmd --add-service=nfs --permanent
firewall-cmd --reload
```

![Настройка межсетевого экрана для NFS](image/6.png)

На виртуальной машине `client` установил клиентские утилиты NFS:

```bash
sudo -i
dnf -y install nfs-utils
```

![Установка пакета nfs-utils на клиенте](image/7.png)

Проверил список экспортируемых сервером ресурсов:

```bash
showmount -e server.sgurbanov.net
```

Команда вывела список экспортов, в котором присутствует каталог `/srv/nfs`, доступный для всех узлов.

![Просмотр экспортируемых ресурсов NFS](image/8.png)

На сервере просмотрел сетевые соединения с помощью утилиты `lsof`:

```bash
lsof | grep TCP
lsof | grep UDP
```

При просмотре TCP-соединений были выведены предупреждения о невозможности доступа к отдельным файловым системам FUSE. В выводе UDP присутствуют процессы `rpcbind`, `rpc.statd` и `rpc.mountd`. Служба `rpcbind` сопоставляет RPC-программы с сетевыми портами, а `rpc.mountd` обслуживает запросы протокола монтирования.

![Вывод команды lsof при проверке TCP](image/9.png)

![Службы RPC, использующие UDP](image/10.png)

Добавил службы `mountd` и `rpc-bind` в настройки межсетевого экрана и применил изменения:

```bash
firewall-cmd --get-services
firewall-cmd --add-service=mountd --add-service=rpc-bind
firewall-cmd --add-service=mountd --add-service=rpc-bind --permanent
firewall-cmd --reload
```

![Добавление служб mountd и rpc-bind в межсетевой экран](image/11.png)

При повторной проверке командой `showmount -e server.sgurbanov.net` сервер вернул список доступных ресурсов. На снимке итоговой конфигурации также присутствуют экспорты `/srv/nfs/www` и `/srv/nfs/home/sgurbanov`, настроенные в последующих разделах работы.

![Итоговый список экспортируемых ресурсов NFS](image/12.png)

## Монтирование NFS на клиенте

На клиенте создал точку монтирования `/mnt/nfs` и подключил удалённый каталог. Команда для фактического имени сервера имеет следующий вид:

```bash
mkdir -p /mnt/nfs
mount server.sgurbanov.net:/srv/nfs /mnt/nfs
```

![Создание точки монтирования и ввод команды mount](image/13.png)

На снимке при вводе команды допущена опечатка в имени сервера (`sgurabnov`); фактическое имя `sgurbanov` подтверждается последующим выводом `mount`.

Для проверки подключённых файловых систем использовал команду `mount`:

```bash
mount
```

![Проверка смонтированных файловых систем](image/14.png)

В выводе команды присутствует строка `server.sgurbanov.net:/srv/nfs on /mnt/nfs type nfs4`. Это подтверждает подключение сетевого каталога. Основные параметры монтирования:

- `vers=4.2` — версия протокола NFS;
- `proto=tcp` — транспортный протокол TCP;
- `rsize=262144` и `wsize=262144` — размер блоков чтения и записи в байтах;
- `hard` — повторение запросов при недоступности сервера;
- `timeo=600` — тайм-аут RPC-запроса (60 секунд);
- `retrans=2` — число повторов до дальнейших действий по восстановлению;
- `sec=sys` — аутентификация на основе UID и GID;
- `clientaddr=192.168.1.30` — адрес клиента;
- `addr=192.168.1.1` — адрес сервера;
- `rw` — режим клиентского монтирования, который не отменяет ограничение `ro` на сервере.

Для автоматического монтирования при загрузке системы в `/etc/fstab` необходимо добавить запись (с подстановкой фактического имени сервера вместо `server.user.net`):

```text
server.sgurbanov.net:/srv/nfs /mnt/nfs nfs _netdev 0 0
```

![Редактирование файла /etc/fstab на клиенте](image/15.png)

Поля записи задают удалённый ресурс, локальную точку монтирования, тип файловой системы `nfs`, параметр `_netdev` (сетевой ресурс), отключение резервного копирования утилитой `dump` и отключение локальной проверки файловой системы `fsck` (два последних значения `0`).

Проверил состояние цели systemd, отвечающей за удалённые файловые системы:

```bash
systemctl status remote-fs.target
```

Цель `remote-fs.target` находится в состоянии `active`.

![Проверка состояния remote-fs.target](image/16.png)

## Подключение каталогов к дереву NFS

На сервере создал каталог `/srv/nfs/www` и выполнил bind-монтирование каталога веб-сервера `/var/www`:

```bash
mkdir -p /srv/nfs/www
mount -o bind /var/www/ /srv/nfs/www/
cd /srv/nfs
ls
```

Bind-монтирование позволяет обращаться к содержимому существующего каталога по другому пути без копирования данных. В каталоге `/srv/nfs` появился подкаталог `www`.

![Подключение каталога веб-сервера к дереву NFS](image/17.png)

На клиенте просмотрел содержимое смонтированного ресурса:

```bash
cd /mnt/nfs
ls
```

В выводе присутствуют `home`, `test.txt` и `www`.

![Содержимое удалённого каталога на клиенте](image/18.png)

Для предоставления доступа к каталогу веб-сервера из сети `192.168.0.0/16` добавил в `/etc/exports` отдельную запись с параметром `rw`, разрешающим чтение и запись в рамках прав файловой системы:

```text
/srv/nfs *(ro)
/srv/nfs/www 192.168.0.0/16(rw)
```

![Настройка экспорта каталога веб-сервера](image/19.png)

В файл `/etc/fstab` на сервере добавил запись для автоматического bind-монтирования каталога веб-сервера:

```text
/var/www /srv/nfs/www none bind 0 0
```

![Настройка автоматического bind-монтирования каталога www](image/20.png)

Параметр `bind` указывает, что существующий каталог должен быть доступен по дополнительному пути. Значение `none` используется для поля типа файловой системы при таком монтировании.

## Подключение каталогов для работы пользователей

Для подготовки пользовательского ресурса в задании предусмотрено создание каталога `common` с правами `700` и файла `sgurbanov@server.txt`:

```bash
mkdir -p -m 700 ~/common
cd ~/common
touch sgurbanov@server.txt
```

![Подготовка каталога common и тестового файла](image/21.png)

Режим `700` соответствует правам `rwx------`: чтение, запись и выполнение разрешены только владельцу. На снимке команды введены из оболочки `root`, поэтому принадлежность созданного таким способом каталога пользователю `sgurbanov` непосредственно этим снимком не подтверждается.

Подключил каталог `/home/sgurbanov/common` к дереву NFS с помощью bind-монтирования:

```bash
mount -o bind /home/sgurbanov/common /srv/nfs/home/sgurbanov
```

![Bind-монтирование пользовательского каталога](image/22.png)

В файл `/etc/exports` добавил пользовательский каталог с доступом на чтение и запись для сети `192.168.0.0/16`. Итоговое содержимое файла:

```text
/srv/nfs *(ro)
/srv/nfs/www 192.168.0.0/16(rw)
/srv/nfs/home/sgurbanov 192.168.0.0/16(rw)
```

![Итоговая конфигурация файла /etc/exports](image/23.png)

В `/etc/fstab` на сервере добавил запись для автоматического bind-монтирования пользовательского каталога. В результате в файле присутствуют следующие записи, относящиеся к NFS:

```text
/var/www /srv/nfs/www none bind 0 0
/home/sgurbanov/common /srv/nfs/home/sgurbanov none bind 0 0
```

![Итоговые записи bind-монтирования в файле /etc/fstab](image/24.png)

На клиенте под пользователем `sgurbanov` перешёл в сетевой каталог и создал тестовый файл:

```bash
cd /mnt/nfs/home/sgurbanov/
touch sgurbanov@client.txt
```

![Создание файла в удалённом каталоге на клиенте](image/25.png)

На сервере проверил содержимое исходного каталога:

```bash
cd /home/sgurbanov/common
ls
```

В выводе команды присутствуют файлы `sgurbanov@client.txt` и `sgurbanov@server.txt`. Таким образом, файл, созданный на клиенте, доступен на сервере, что подтверждает работоспособность удалённой записи через NFS.

![Проверка файлов пользовательского каталога на сервере](image/26.png)

## Внесение изменений в настройки внутреннего окружения виртуальных машин

В каталоге `/vagrant/provision/server` создал подкаталог для конфигурационных файлов NFS и скопировал в него файл `/etc/exports`:

```bash
cd /vagrant/provision/server
mkdir -p /vagrant/provision/server/nfs/etc
cp -R /etc/exports /vagrant/provision/server/nfs/etc/
```

![Подготовка конфигурационных файлов NFS для Vagrant](image/27.png)

Создал исполняемый сценарий `nfs.sh` для настройки сервера:

```bash
cd /vagrant/provision/server
touch nfs.sh
chmod +x nfs.sh
```

![Создание сценария настройки сервера](image/28.png)

Сценарий устанавливает необходимые пакеты, копирует конфигурацию, настраивает межсетевой экран и SELinux, подключает каталоги и запускает службу NFS. Ниже приведён текст сценария с подстановкой фактического логина `sgurbanov` вместо шаблонного `user`, который виден на снимке.

```bash
#!/bin/bash

echo "Provisioning script $0"

echo "Install needed packages"
dnf -y install nfs-utils

echo "Copy configuration files"
cp -R /vagrant/provision/server/nfs/etc/* /etc

restorecon -vR /etc

echo "Configure firewall"
firewall-cmd --add-service nfs --permanent
firewall-cmd --add-service mountd --add-service rpc-bind --permanent
firewall-cmd --reload

echo "Tuning SELinux"
mkdir -p /srv/nfs
semanage fcontext -a -t nfs_t "/srv/nfs(/.*)?"
restorecon -vR /srv/nfs

echo "Mounting dirs"
mkdir -p /srv/nfs/www
mount -o bind /var/www /srv/nfs/www
echo "/var/www /srv/nfs/www none bind 0 0" >> /etc/fstab
mkdir -p /srv/nfs/home/sgurbanov
mkdir -p -m 700 /home/sgurbanov/common
chown sgurbanov:sgurbanov /home/sgurbanov/common
mount -o bind /home/sgurbanov/common /srv/nfs/home/sgurbanov
echo "/home/sgurbanov/common /srv/nfs/home/sgurbanov none bind 0 0" >> /etc/fstab

echo "Start nfs service"
systemctl enable nfs-server
systemctl start nfs-server

systemctl restart firewalld
```

![Содержимое сценария provision/server/nfs.sh](image/29.png)

На виртуальной машине `client` создал исполняемый сценарий `nfs.sh`:

```bash
cd /vagrant/provision/client
touch nfs.sh
chmod +x nfs.sh
```

![Создание сценария настройки клиента](image/30.png)

Сценарий клиента устанавливает `nfs-utils`, создаёт точку монтирования, подключает удалённый каталог и добавляет соответствующую запись в `/etc/fstab`. Текст с подстановкой фактического имени сервера:

```bash
#!/bin/bash

echo "Provisioning script $0"

echo "Install needed packages"
dnf -y install nfs-utils

echo "Mounting dirs"
mkdir -p /mnt/nfs
mount server.sgurbanov.net:/srv/nfs /mnt/nfs
echo "server.sgurbanov.net:/srv/nfs /mnt/nfs nfs _netdev 0 0" >> /etc/fstab
restorecon -vR /etc
```

![Содержимое сценария provision/client/nfs.sh](image/31.png)

В конфигурационный файл `Vagrantfile` добавил вызов серверного сценария:

```ruby
server.vm.provision "server nfs",
  type: "shell",
  preserve_order: true,
  path: "provision/server/nfs.sh"
```

![Добавление сценария сервера в Vagrantfile](image/32.png)

Аналогично добавил вызов сценария клиента:

```ruby
client.vm.provision "client nfs",
  type: "shell",
  preserve_order: true,
  path: "provision/client/nfs.sh"
```

![Добавление сценария клиента в Vagrantfile](image/33.png)

Параметр `type: "shell"` задаёт тип сценария, `preserve_order: true` сохраняет порядок выполнения provision-сценариев, а `path` указывает путь к соответствующему файлу. Сценарии предназначены для автоматизации настройки NFS при выполнении provisioning в Vagrant.

# Контрольные вопросы

1. Как называется файл конфигурации, содержащий общие ресурсы NFS?

   Файл `/etc/exports`. В нём указываются экспортируемые каталоги, разрешённые клиенты и параметры доступа.

2. Какие порты должны быть открыты в брандмауэре, чтобы обеспечить полный доступ к серверу NFS?

   В рамках данной лабораторной работы необходимо разрешить службы `nfs` (2049), `rpc-bind` (111) и `mountd` (обычно 20048 при стандартной настройке firewalld). Для самого NFSv4 используется TCP-порт 2049; дополнительные службы RPC необходимы для совместимости и работы `showmount`. Для RPC-служб могут использоваться TCP и UDP.

3. Какую опцию следует использовать в `/etc/fstab`, чтобы убедиться, что общие ресурсы NFS могут быть установлены автоматически при перезагрузке?

   Опцию `_netdev`, которая указывает, что файловая система является сетевой и должна монтироваться после обеспечения доступности сети. Для обычного автоматического монтирования не следует указывать `noauto`.

# Вывод

В ходе лабораторной работы приобрёл навыки настройки сервера NFSv4 для удалённого доступа к ресурсам. Настроил экспорт каталогов, межсетевой экран и SELinux, подключил удалённый ресурс на клиенте, добавил каталог веб-сервера и пользовательский каталог к дереву NFS. Работоспособность сетевого доступа подтверждена выводом `mount` и появлением созданного на клиенте файла на сервере. Также подготовил сценарии настройки NFS для виртуальных машин `server` и `client` и добавил их вызовы в `Vagrantfile`.

# Список литературы {.unnumbered}

1. Королькова А. В., Кулябов Д. С. Администрирование сетевых подсистем. Лабораторная работа № 13. Настройка NFS. С. 93–98.

::: {#refs}
:::