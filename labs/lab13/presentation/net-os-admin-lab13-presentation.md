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
title:  "Лабораторная работа №13"
subtitle:  "Настройка NFS"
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

Приобретение навыков настройки сервера NFS для удалённого доступа к ресурсам.

## Задание

- Установить и настроить сервер NFSv4.
- Подмонтировать удалённый ресурс на клиенте.
- Подключить каталог с контентом веб-сервера к дереву NFS.
- Подключить каталог для удалённой работы пользователя sgurbanov к дереву NFS.
- Написать скрипты для Vagrant, фиксирующие действия по установке и настройке сервера NFSv4 во внутреннем окружении виртуальных машин server и client, и внести соответствующие изменения в Vagrantfile.

# Выполнение лабораторной работы

# Настройка сервера NFSv4

## Установка NFS на сервере

```bash
sudo -i
dnf -y install nfs-utils
```

![Установка пакета nfs-utils на сервере](image/1.png)

## Создание корня дерева NFS

```bash
mkdir -p /srv/nfs
```

![Создание каталога /srv/nfs](image/2.png)

## Настройка экспорта каталога

```text
/srv/nfs *(ro)
```

Параметр `ro` разрешает только чтение; `*` — доступ с любых узлов.

![Содержимое файла /etc/exports](image/3.png)

## Настройка SELinux

```bash
semanage fcontext -a -t nfs_t "/srv/nfs(/.*)?"
restorecon -vR /srv/nfs
```

![Изменение контекста безопасности каталога](image/4.png)

## Запуск службы NFS

```bash
systemctl start nfs-server.service
systemctl enable nfs-server.service
```

![Запуск сервера NFS и настройка автозапуска](image/5.png)

## Настройка межсетевого экрана

```bash
firewall-cmd --add-service=nfs
firewall-cmd --add-service=nfs --permanent
firewall-cmd --reload
```

![Добавление службы nfs в межсетевой экран](image/6.png)

## Установка NFS на клиенте

```bash
sudo -i
dnf -y install nfs-utils
```

![Установка пакета nfs-utils на клиенте](image/7.png)

## Просмотр экспортируемых ресурсов

```bash
showmount -e server.sgurbanov.net
```

В списке отображается каталог `/srv/nfs`.

![Список экспортов сервера](image/8.png)

## Проверка TCP-соединений

```bash
lsof | grep TCP
```

![Результат проверки TCP-соединений](image/9.png)

## Проверка UDP-соединений

```bash
lsof | grep UDP
```

В выводе присутствуют службы `rpcbind`, `rpc.statd` и `rpc.mountd`.

![Службы RPC, использующие UDP](image/10.png)

## Разрешение дополнительных служб

Добавил службы `mountd` и `rpc-bind` в межсетевой экран и применил постоянную конфигурацию.

![Настройка служб mountd и rpc-bind](image/11.png)

## Проверка итогового списка экспортов

```bash
showmount -e server.sgurbanov.net
```

На снимке также видны каталоги `www` и `home/sgurbanov`, настроенные далее.

![Итоговый список экспортируемых ресурсов](image/12.png)

# Монтирование NFS на клиенте

## Создание точки монтирования

```bash
mkdir -p /mnt/nfs
mount server.sgurbanov.net:/srv/nfs /mnt/nfs
```

Приведена команда с правильным именем сервера: на снимке в имени допущена опечатка.

![Создание точки монтирования и ввод команды mount](image/13.png)

## Проверка монтирования NFS

В выводе `mount` присутствует ресурс `server.sgurbanov.net:/srv/nfs`, смонтированный в `/mnt/nfs` с типом `nfs4`.

![Результат выполнения команды mount](image/14.png)

## Параметры монтирования

- `vers=4.2` — версия NFS; `proto=tcp` — транспортный протокол.
- `rsize`, `wsize` — размеры блоков чтения и записи.
- `hard`, `timeo`, `retrans` — параметры повторов и тайм-аутов.
- `sec=sys` — аутентификация по UID/GID.
- `rw` на клиенте не отменяет серверное ограничение `ro`.

## Настройка автоматического монтирования

Запись в `/etc/fstab` с параметром `_netdev` задаёт монтирование после готовности сети. На снимке осталось шаблонное имя `server.user.net`.

![Редактирование файла /etc/fstab на клиенте](image/15.png)

## Формат записи в /etc/fstab

```text
server.sgurbanov.net:/srv/nfs /mnt/nfs nfs _netdev 0 0
```

Удалённый ресурс, точка монтирования, тип файловой системы, опции, параметры `dump` и `fsck`. Имя сервера приведено с подстановкой фактического логина.

## Проверка remote-fs.target

```bash
systemctl status remote-fs.target
```

Цель находится в состоянии `active`.

![Статус remote-fs.target на клиенте](image/16.png)

# Подключение каталогов к дереву NFS

## Bind-монтирование каталога веб-сервера

```bash
mkdir -p /srv/nfs/www
mount -o bind /var/www/ /srv/nfs/www/
```

Bind-монтирование предоставляет доступ к существующему каталогу по дополнительному пути.

![Подключение каталога веб-сервера](image/17.png)

## Просмотр удалённого каталога на клиенте

```bash
cd /mnt/nfs
ls
```

В выводе присутствуют `home`, `test.txt` и `www`.

![Содержимое каталога /mnt/nfs](image/18.png)

## Экспорт каталога веб-сервера

```text
/srv/nfs/www 192.168.0.0/16(rw)
```

Параметр `rw` разрешает чтение и запись клиентам указанной сети в рамках прав файловой системы.

![Настройка экспорта каталога www](image/19.png)

## Автоматическое bind-монтирование www

```text
/var/www /srv/nfs/www none bind 0 0
```

![Настройка /etc/fstab на сервере](image/20.png)

# Подключение каталогов для работы пользователей

## Подготовка каталога common

```bash
mkdir -p -m 700 ~/common
cd ~/common
touch sgurbanov@server.txt
```

Права `700` дают полный доступ владельцу. На снимке используется оболочка `root`, поэтому владелец не подтверждён.

![Создание каталога common и тестового файла](image/21.png)

## Подключение пользовательского каталога

```bash
mount -o bind /home/sgurbanov/common /srv/nfs/home/sgurbanov
```

![Bind-монтирование пользовательского каталога](image/22.png)

## Итоговая конфигурация /etc/exports

```text
/srv/nfs *(ro)
/srv/nfs/www 192.168.0.0/16(rw)
/srv/nfs/home/sgurbanov 192.168.0.0/16(rw)
```

![Экспорт корня NFS, www и пользовательского каталога](image/23.png)

## Итоговые записи bind в /etc/fstab

```text
/var/www /srv/nfs/www none bind 0 0
/home/sgurbanov/common /srv/nfs/home/sgurbanov none bind 0 0
```

![Записи автоматического bind-монтирования](image/24.png)

## Создание файла на клиенте

```bash
cd /mnt/nfs/home/sgurbanov/
touch sgurbanov@client.txt
```

![Создание тестового файла через NFS](image/25.png)

## Проверка файла на сервере

```bash
cd /home/sgurbanov/common
ls
```

Файл `sgurbanov@client.txt` появился на сервере, что подтверждает удалённую запись.

![Файлы в исходном каталоге пользователя](image/26.png)

# Внесение изменений в настройки внутреннего окружения виртуальных машин

## Подготовка конфигурации для Vagrant

```bash
cd /vagrant/provision/server
mkdir -p /vagrant/provision/server/nfs/etc
cp -R /etc/exports /vagrant/provision/server/nfs/etc/
```

![Копирование файла exports](image/27.png)

## Создание сценария сервера

```bash
cd /vagrant/provision/server
touch nfs.sh
chmod +x nfs.sh
```

![Создание исполняемого сценария nfs.sh](image/28.png)

## Сценарий настройки сервера

Сценарий устанавливает NFS, настраивает SELinux и firewall, выполняет bind-монтирование и запускает службу. На снимке остался шаблонный логин `user`.

![Содержимое provision/server/nfs.sh](image/29.png)

## Создание сценария клиента

```bash
cd /vagrant/provision/client
touch nfs.sh
chmod +x nfs.sh
```

![Создание исполняемого сценария клиента](image/30.png)

## Сценарий настройки клиента

Сценарий устанавливает `nfs-utils`, создаёт точку монтирования и добавляет запись в `/etc/fstab`. Для применения необходимо использовать фактическое имя сервера.

![Содержимое provision/client/nfs.sh](image/31.png)

## Настройка Vagrantfile: сервер

```ruby
server.vm.provision "server nfs",
  type: "shell",
  preserve_order: true,
  path: "provision/server/nfs.sh"
```

![Вызов серверного сценария](image/32.png)

## Настройка Vagrantfile: клиент

```ruby
client.vm.provision "client nfs",
  type: "shell",
  preserve_order: true,
  path: "provision/client/nfs.sh"
```

![Вызов клиентского сценария](image/33.png)

# Заключение

## Вывод

В ходе лабораторной работы приобретены навыки настройки сервера NFSv4 для удалённого доступа к ресурсам. Настроены экспорт каталогов, SELinux и межсетевой экран, выполнено монтирование NFS на клиенте, подключены каталоги веб-сервера и пользователя. Удалённая запись подтверждена созданием файла на клиенте и его появлением на сервере. Подготовлены сценарии Vagrant для автоматизации настройки.
