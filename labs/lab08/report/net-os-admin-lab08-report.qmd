---
## Author
author:
  name: Гурбанов Сарча
  email: 1032244850@rudn.ru
  affiliation:
    - name: Российский университет дружбы народов имени Патриса Лумумбы
      country: Российская Федерация
      postal-code: 117198
      city: Москва
      address: ул. Миклухо-Маклая, д. 6

## Title
title: "Лабораторная работа №8"
subtitle: "Настройка SMTP-сервера"
license: "CC BY"
abstract: |
  В данном отчёте представлены результаты выполнения лабораторной работы по установке и настройке SMTP-сервера Postfix.

  Описаны первоначальная конфигурация почтовой службы, проверка отправки сообщений, настройка DNS и подготовка скриптов для Vagrant.

  Сделаны выводы о результатах выполнения работы.
keywords: [лабораторная работа, SMTP, Postfix]
---

# Введение

# Цель работы

Приобретение практических навыков по установке и конфигурированию SMTP-сервера.

# Задачи
 
- Установить SMTP-сервер Postfix на виртуальной машине server.
- Выполнить первоначальную настройку Postfix с помощью утилиты postconf.
- Проверить отправку электронной почты с сервера и клиента.
- Сконфигурировать Postfix для работы в домене и настроить DNS-записи почтового сервера.
- Подготовить скрипты установки и настройки Postfix для Vagrant и внести изменения в Vagrantfile.

# Выполнение лабораторной работы

## Установка Postfix

На виртуальной машине server я перешёл в режим суперпользователя и установил пакет postfix:

```bash
sudo -i
dnf -y install postfix
```

![Установка Postfix на сервере](image/1.png){#fig:001}

Затем установил пакет s-nail, содержащий консольный почтовый клиент mail:

```bash
dnf -y install s-nail
```

![Установка пакета s-nail](image/2.png){#fig:002}

Разрешил работу службы SMTP в межсетевом экране FirewallD, добавив её в текущую и постоянную конфигурации:

```bash
firewall-cmd --add-service=smtp
firewall-cmd --add-service=smtp --permanent
firewall-cmd --list-services
```

В списке разрешённых служб появилась служба smtp (рис. [-@fig:003]).

![Настройка межсетевого экрана для SMTP](image/3.png){#fig:003}

Восстановил контекст безопасности SELinux, включил автоматический запуск Postfix и запустил почтовую службу:

```bash
restorecon -vR /etc
systemctl enable postfix
systemctl start postfix
```

![Восстановление контекста SELinux и запуск Postfix](image/4.png){#fig:004}

## Изменение параметров Postfix с помощью postconf

Для просмотра текущих параметров конфигурации Postfix воспользовался утилитой postconf:

```bash
postconf
```

![Просмотр настроек Postfix](image/5.png){#fig:005}

Проверил значение параметра myorigin, определяющего доменную часть адреса отправителя локальной почты:

```bash
postconf myorigin
```

Первоначально параметр имел значение `$myhostname`.

![Первоначальное значение параметра myorigin](image/6.png){#fig:006}

Проверил значение параметра mydomain. В качестве домена использовался sgurbanov.net. При первой попытке изменить myorigin возникла ошибка из-за некорректных кавычек в команде.

```bash
postconf mydomain
```

![Просмотр домена и первоначальная попытка изменения myorigin](image/7.png){#fig:007}

Для изменения параметра используется команда с обычными одинарными кавычками:

```bash
postconf -e 'myorigin = $mydomain'
postconf myorigin
```

Повторная проверка показала, что myorigin теперь имеет значение `$mydomain`.

![Проверка изменённого значения myorigin](image/8.png){#fig:008}

Проверил конфигурацию Postfix и выполнил её перечитывание:

```bash
postfix check
systemctl reload postfix
```

![Проверка и перечитывание конфигурации Postfix](image/9.png){#fig:009}

Вывел параметры, значения которых отличаются от стандартных:

```bash
postconf -n
```

На данном этапе Postfix был настроен на прослушивание локального интерфейса (inet_interfaces = localhost).

![Просмотр изменённых параметров Postfix](image/10.png){#fig:010}

Явно указал доменное имя sgurbanov.net и ограничил список используемых сетевых протоколов протоколом IPv4:

```bash
postconf -e 'mydomain = sgurbanov.net'
postconf inet_protocols
postconf -e 'inet_protocols = ipv4'
postfix check
systemctl reload postfix
```

![Настройка доменного имени и протокола IPv4](image/11.png){#fig:011}

## Проверка работы Postfix

На сервере отправил тестовое письмо с темой test1 пользователю sgurbanov:

```bash
echo . | mail -s test1 sgurbanov@server.sgurbanov.net
```

![Отправка тестового письма с сервера](image/12.png){#fig:012}

Для проверки доставки сообщения просмотрел журнал почтовой службы:

```bash
tail -f /var/log/maillog
```

В журнале присутствуют записи `dsn=2.0.0` и `status=sent (delivered to mailbox)`, подтверждающие успешную локальную доставку письма. Запись `removed` показывает, что обработанное сообщение было удалено из очереди.

Кроме того, в журнале присутствует предупреждение о необходимости полного перезапуска Postfix для применения изменения inet_protocols.

![Журнал успешной локальной доставки письма](image/13.png){#fig:013}

На виртуальной машине client перешёл в режим суперпользователя и установил Postfix:

```bash
sudo -i
dnf -y install postfix
```

![Установка Postfix на клиенте](image/14.png){#fig:014}

Установил консольный почтовый клиент:

```bash
dnf -y install s-nail
```

![Установка s-nail на клиенте](image/15.png){#fig:015}

Настроил использование IPv4, включил автоматический запуск и запустил Postfix:

```bash
postconf -e 'inet_protocols = ipv4'
postconf inet_protocols
systemctl enable postfix
systemctl start postfix
```

![Настройка и запуск Postfix на клиенте](image/16.png){#fig:016}

Перешёл под учётную запись sgurbanov и отправил тестовое письмо на сервер:

```bash
su sgurbanov
echo . | mail -s test1 sgurbanov@server.sgurbanov.net
```

![Отправка тестового письма с клиента](image/17.png){#fig:017}

В журнале почтовой службы клиента обнаружил сообщение `status=bounced` с пояснением `Host or domain name not found`. Таким образом, первая попытка отправки с клиента оказалась неуспешной вследствие ошибки разрешения имени server.sgurbanov.net. В отличие от локальной доставки на сервере, сообщение не было доставлено адресату.

![Журнал отправки письма с клиента](image/18.png){#fig:018}

На сервере проверил значения параметров inet_interfaces и mynetworks. Первоначально Postfix прослушивал только локальный интерфейс, а список доверенных сетей содержал адрес 127.0.0.1/32.

Для разрешения сетевых соединений и пересылки почты между узлами учебной сети выполнил настройку от имени суперпользователя:

```bash
postconf inet_interfaces
postconf mynetworks
sudo -i
postconf -e 'inet_interfaces = all'
postconf -e 'mynetworks = 127.0.0.0/8, 192.168.0.0/16'
```

![Настройка сетевых интерфейсов и доверенных сетей](image/19.png){#fig:019}

Проверил конфигурацию, перечитал её и выполнил полный перезапуск службы:

```bash
postfix check
systemctl reload postfix
systemctl stop postfix
systemctl start postfix
```

![Перезапуск Postfix после изменения сетевых параметров](image/20.png){#fig:020}

## Конфигурация Postfix для домена

Для отправки почты на доменные адреса необходимо указать почтовый сервер в DNS. В файле прямой зоны sgurbanov.net добавил MX-запись с приоритетом 10 и A-запись для узла mail.sgurbanov.net, соответствующего адресу 192.168.1.1.

Содержимое файла прямой DNS-зоны, показанное при редактировании:

```dns
$TTL 1D
@ IN SOA @ server.sgurbanov.net. (
    2020110500 ; serial
    1D         ; refresh
    1H         ; retry
    1W         ; expire
    3H )       ; minimum

    NS @
    A 192.168.1.1
    MX 10 mail.sgurbanov.net.

$ORIGIN sgurbanov.net.
server A 192.168.1.1
ns     A 192.168.1.1
dhcp   A 192.168.1.1
www    A 192.168.1.1
mail   A 192.168.1.1
```

![Настройка прямой DNS-зоны](image/21.png){#fig:021}

В соответствии с методическими указаниями внёс изменения в файл обратной DNS-зоны, добавив записи для почтового сервера.

```dns
$TTL 1D
@ IN SOA @ server.sgurbanov.net. (
    2020110500 ; serial
    1D         ; refresh
    1H         ; retry
    1W         ; expire
    3H )       ; minimum

    NS @
    A 192.168.1.1
    PTR server.sgurbanov.net.
    MX 10 mail.sgurbanov.net.

$ORIGIN 1.168.192.in-addr.arpa.
1 PTR server.sgurbanov.net.
1 PTR ns.sgurbanov.net.
1 PTR dhcp.sgurbanov.net.
1 PTR www.sgurbanov.net.
1 PTR mail.sgurbanov.net.
```

![Настройка обратной DNS-зоны](image/22.png){#fig:022}

Добавил домен sgurbanov.net в список доменов, для которых Postfix является конечной точкой доставки почты:

```bash
postconf -e 'mydestination = $myhostname, localhost.$mydomain, localhost, $mydomain'
```

![Изменение параметра mydestination](image/23.png){#fig:023}

Проверил конфигурацию Postfix, перечитал её, восстановил контексты безопасности SELinux и перезапустил службу DNS:

```bash
postfix check
systemctl reload postfix
restorecon -vR /etc
restorecon -vR /var/named
systemctl restart named
```

![Применение настроек Postfix и перезапуск DNS](image/24.png){#fig:024}

На клиенте проверил очередь почтовых сообщений:

```bash
postqueue -p
```

В очереди находилось одно сообщение, адресованное пользователю sgurbanov@sgurbanov.net. На момент проверки оно ещё находилось в обработке (рис. [-@fig:025]).

![Просмотр очереди почтовых сообщений](image/25.png){#fig:025}

Основные изменённые параметры конфигурации Postfix на сервере:

```ini
mydomain = sgurbanov.net
myorigin = $mydomain
inet_protocols = ipv4
inet_interfaces = all
mynetworks = 127.0.0.0/8, 192.168.0.0/16
mydestination = $myhostname, localhost.$mydomain, localhost, $mydomain
```

Параметр mydomain задаёт домен, myorigin определяет доменную часть адреса отправителя, inet_protocols ограничивает используемые протоколы, inet_interfaces определяет прослушиваемые интерфейсы, mynetworks задаёт доверенные сети, а mydestination — домены локальной доставки.

## Внесение изменений в настройки внутреннего окружения виртуальной машины

На сервере приступил к переносу конфигурационных файлов DNS в каталог проекта Vagrant:

```bash
cd /vagrant/provision/server/dns/var/named
cp -R /var/named/* /vagrant/provision/server/dns/var/named
```

При копировании система запросила подтверждение перезаписи существующих файлов.

![Копирование конфигурационных файлов DNS](image/27.png){#fig:027}

В каталоге /vagrant/provision/server создал файл mail.sh и предоставил ему права на выполнение:

```bash
cd /vagrant/provision/server
touch mail.sh
chmod +x mail.sh
```

![Создание скрипта mail.sh на сервере](image/28.png){#fig:028}

Для автоматизации установки и настройки SMTP-сервера предусмотрен скрипт mail.sh. Ниже приведён вариант скрипта в объёме задания по SMTP, без дополнительных настроек Dovecot и TLS, видимых в расширенном варианте на скриншоте.

```bash
#!/bin/bash

echo "Provisioning script $0"
echo "Install needed packages"
dnf -y install postfix
dnf -y install s-nail

echo "Configure firewall"
firewall-cmd --add-service=smtp --permanent
firewall-cmd --reload
restorecon -vR /etc

echo "Start postfix service"
systemctl enable postfix
systemctl start postfix

echo "Configure postfix"
postconf -e 'mydomain = sgurbanov.net'
postconf -e 'myorigin = $mydomain'
postconf -e 'inet_protocols = ipv4'
postconf -e 'inet_interfaces = all'
postconf -e 'mydestination = $myhostname, localhost.$mydomain, localhost, $mydomain'
postconf -e 'mynetworks = 127.0.0.0/8, 192.168.0.0/16'

postfix set-permissions
restorecon -vR /etc
systemctl stop postfix
systemctl start postfix
```

![Фрагмент расширенного серверного скрипта mail.sh](image/29.png){#fig:029}

На виртуальной машине client аналогичным образом создал исполняемый файл mail.sh:

```bash
cd /vagrant/provision/client
touch mail.sh
chmod +x mail.sh
nano mail.sh
```

![Создание скрипта mail.sh на клиенте](image/30.png){#fig:030}

Содержимое клиентского скрипта:

```bash
#!/bin/bash
echo "Provisioning script $0"
echo "Install needed packages"
dnf -y install postfix
dnf -y install s-nail
echo "Configure postfix"
postconf -e 'inet_protocols = ipv4'
echo "Start postfix service"
systemctl enable postfix
systemctl start postfix
```

![Содержимое клиентского скрипта mail.sh](image/31.png){#fig:031}

Для автоматического выполнения скрипта на сервере добавил в Vagrantfile следующий блок:

```ruby
server.vm.provision "server mail",
  type: "shell",
  preserve_order: true,
  path: "provision/server/mail.sh"
```

![Подключение серверного скрипта в Vagrantfile](image/32.png){#fig:032}

Для виртуальной машины client добавил аналогичный блок:

```ruby
client.vm.provision "client mail",
  type: "shell",
  preserve_order: true,
  path: "provision/client/mail.sh"
```

![Подключение клиентского скрипта в Vagrantfile](image/33.png){#fig:033}

Параметр type указывает тип скрипта, path определяет его расположение, а preserve_order позволяет сохранить заданный порядок выполнения операций provisioning.

# Выводы

В ходе лабораторной работы я получил практические навыки установки и настройки SMTP-сервера Postfix в Linux. Были настроены параметры домена, сетевых интерфейсов и доверенных сетей, а также разрешена работа SMTP в межсетевом экране. Проверка журнала Postfix подтвердила успешную локальную доставку письма на сервере. При отправке с клиента была выявлена ошибка разрешения доменного имени. Для работы с доменными адресами были внесены изменения в конфигурацию DNS и Postfix, просмотрена очередь почтовых сообщений. Также были подготовлены скрипты mail.sh и внесены изменения в Vagrantfile для автоматизации настройки виртуальных машин.

# Контрольные вопросы

1. В каком каталоге и в каком файле следует смотреть конфигурацию Postfix?

   Конфигурационные файлы расположены в каталоге `/etc/postfix`. Основным файлом настройки является `/etc/postfix/main.cf`.

2. Каким образом можно проверить корректность конфигурационного файла Postfix?

   С помощью команды `postfix check`. Для просмотра параметров конфигурации можно использовать `postconf` или `postconf -n`.

3. Какие параметры конфигурации необходимо изменить для отправки писем на доменные адреса?

   Параметр mydomain задаёт домен, myorigin определяет доменную часть адреса отправителя, mydestination задаёт домены локальной доставки. Для приёма соединений из сети настраиваются inet_interfaces и mynetworks. В прямой DNS-зоне также должна быть указана MX-запись, ссылающаяся на почтовый сервер с соответствующей A-записью.

4. Приведите примеры работы с утилитой mail по отправке, просмотру и удалению письма.

   Отправка письма:

   ```bash
   echo "Test message" | mail -s test1 sgurbanov@sgurbanov.net
   ```

   Просмотр почтового ящика: `mail`. В интерактивном режиме команда `1` открывает первое сообщение, `n` переходит к следующему, `d 1` помечает первое письмо для удаления, а `q` завершает работу с сохранением изменений.

5. Как посмотреть очередь сообщений, определить их количество, повторить отправку всех сообщений и удалить письмо из очереди?

   - `postqueue -p` — просмотр очереди; количество сообщений отображается в итоговой строке вывода.
   - `postqueue -f` — принудительная попытка доставки всех сообщений из очереди.
   - `postsuper -d QUEUE_ID` — удаление конкретного сообщения по идентификатору очереди (от имени суперпользователя).

# Список литературы {.unnumbered}

1. Королькова А. В., Кулябов Д. С. Администрирование сетевых подсистем. Лабораторная работа № 8. Настройка SMTP-сервера.
2. Postfix Documentation. — URL: <http://www.postfix.org/documentation.html>.

::: {#refs}
:::
