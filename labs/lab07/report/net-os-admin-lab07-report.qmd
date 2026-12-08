---
## Author
author:
  name: Гурбанов Сарча
  email: 1032244850@rudn.ru
  affiliation:
    - name: Российский университет дружбы народов
      country: Российская Федерация
      postal-code: 117198
      city: Москва
      address: ул. Миклухо-Маклая, д. 6

## Title
title: "Лабораторная работа №7"
subtitle: "Расширенные настройки межсетевого экрана"
license: "CC BY"
abstract: |
  В данном отчёте представлены результаты выполнения лабораторной работы по теме «Расширенные настройки межсетевого экрана».

  Рассмотрены создание пользовательской службы FirewallD, перенаправление портов, настройка маскарадинга и автоматизация конфигурации с помощью Vagrant.
keywords: [лабораторная работа]
---

# Введение

# Цель работы

Получить навыки настройки межсетевого экрана в Linux в части переадресации портов и настройки Masquerading.

# Задачи
 
- Настроить межсетевой экран виртуальной машины server для доступа к серверу по протоколу SSH через порт 2022 вместо стандартного порта 22.
- Настроить Port Forwarding на виртуальной машине server.
- Настроить маскарадинг на виртуальной машине server для организации доступа клиента к сети Интернет.
- Написать скрипт для Vagrant, фиксирующий действия по расширенной настройке межсетевого экрана, и внести соответствующие изменения в Vagrantfile.

# Выполнение лабораторной работы

## Создание пользовательской службы firewalld

На виртуальной машине server я перешёл в режим суперпользователя и создал пользовательский файл описания службы SSH на основе стандартного конфигурационного файла.

```bash
sudo -i
cp /usr/lib/firewalld/services/ssh.xml /etc/firewalld/services/ssh-custom.xml
```

![Создание пользовательского файла службы SSH](image/1.png){#fig:001 width=90%}

Просмотрел содержимое созданного файла с помощью команды:

```bash
cat /etc/firewalld/services/ssh-custom.xml
```

![Просмотр содержимого файла ssh-custom.xml](image/2.png){#fig:002 width=90%}

Исходное содержимое файла:

```xml
<?xml version="1.0" encoding="utf-8"?>
<service>
  <short>SSH</short>
  <description>Secure Shell (SSH) is a protocol for logging into and executing commands on remote machines. It provides secure encrypted communications. If you plan on accessing your machine remotely via SSH over a firewalled interface, enable this option. You need the openssh-server package installed for this option to be useful.</description>
  <port protocol="tcp" port="22"/>
</service>
```

Построчное описание синтаксиса файла:

- `<?xml version="1.0" encoding="utf-8"?>` — указывает версию XML и кодировку файла.
- `<service>` — корневой элемент описания службы.
- `<short>SSH</short>` — краткое название службы.
- `<description>` — текстовое описание назначения службы SSH.
- `<port protocol="tcp" port="22"/>` — определяет используемый протокол TCP и номер порта 22.
- `</service>` — закрывает корневой элемент описания службы.

Открыл файл в текстовом редакторе nano и изменил номер TCP-порта с 22 на 2022.

```xml
<port protocol="tcp" port="2022"/>
```

![Изменение порта SSH на 2022](image/3.png){#fig:003 width=90%}

После изменения конфигурации перезагрузил правила межсетевого экрана и просмотрел списки доступных и активных служб.

```bash
firewall-cmd --reload
firewall-cmd --get-services
firewall-cmd --list-services
```

Служба `ssh-custom` появилась в списке доступных служб, однако ещё не была активирована.

![Просмотр доступных и активных служб FirewallD](image/4.png){#fig:004 width=90%}

Добавил пользовательскую службу в текущую конфигурацию межсетевого экрана и повторно вывел список активных служб.

```bash
firewall-cmd --add-service=ssh-custom
firewall-cmd --list-services
```

Команда завершилась сообщением `success`, а служба `ssh-custom` появилась в списке активных служб.

![Активация пользовательской службы ssh-custom](image/5.png){#fig:005 width=90%}

## Перенаправление портов

Настроил перенаправление входящего TCP-трафика с порта 2022 на стандартный порт службы SSH — 22.

```bash
firewall-cmd --add-forward-port=port=2022:proto=tcp:toport=22
```

![Настройка перенаправления порта 2022 на порт 22](image/6.png){#fig:006 width=90%}

Для проверки созданного правила на виртуальной машине client выполнил подключение к серверу через порт 2022.

```bash
ssh -p 2022 sgurbanov@server.sgurbanov.net
```

После ввода пароля было успешно установлено SSH-соединение с сервером. Таким образом, правило перенаправления портов работает корректно.

![Подключение клиента к серверу по SSH через порт 2022](image/7.png){#fig:007 width=90%}

## Настройка Port Forwarding и Masquerading

На сервере проверил текущие параметры перенаправления сетевых пакетов.

```bash
sysctl -a | grep forward
```

Значение параметра `net.ipv4.ip_forward` было равно 0, то есть перенаправление IPv4-пакетов было отключено.

![Проверка параметров перенаправления сетевых пакетов](image/8.png){#fig:008 width=65%}

Для включения перенаправления IPv4-пакетов создал конфигурационный файл `90-forward.conf` и применил его настройки.

```bash
echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/90-forward.conf
sysctl -p /etc/sysctl.d/90-forward.conf
```

Содержимое файла `/etc/sysctl.d/90-forward.conf`:

```text
net.ipv4.ip_forward = 1
```

В результате значение параметра стало равным 1, что разрешает серверу перенаправлять IPv4-пакеты между сетевыми интерфейсами.

![Включение перенаправления IPv4-пакетов](image/9.png){#fig:009 width=90%}

Включил маскарадинг в сетевой зоне public и перезагрузил правила межсетевого экрана.

```bash
firewall-cmd --zone=public --add-masquerade --permanent
firewall-cmd --reload
```

Маскарадинг позволяет заменять исходные IP-адреса пакетов из внутренней сети адресом выходного интерфейса сервера. Обе команды завершились успешно.

![Включение маскарадинга в зоне public](image/10.png){#fig:010 width=90%}

## Внесение изменений в настройки внутреннего окружения виртуальной машины

Для автоматизации настройки межсетевого экрана перешёл в каталог `/vagrant/provision/server`, создал необходимые подкаталоги и скопировал в них конфигурационные файлы.

```bash
cd /vagrant/provision/server
mkdir -p /vagrant/provision/server/firewall/etc/firewalld/services
mkdir -p /vagrant/provision/server/firewall/etc/sysctl.d
cp -r /etc/firewalld/services/ssh-custom.xml /vagrant/provision/server/firewall/etc/firewalld/services/
cp -r /etc/sysctl.d/90-forward.conf /vagrant/provision/server/firewall/etc/sysctl.d/
```

![Подготовка каталогов и копирование конфигурационных файлов](image/11.png){#fig:011 width=90%}

Создал скрипт `firewall.sh` и предоставил ему право на выполнение.

```bash
cd /vagrant/provision/server
touch firewall.sh
chmod +x firewall.sh
```

![Создание исполняемого скрипта firewall.sh](image/12.png){#fig:012 width=90%}

В скрипт внёс команды копирования конфигурационных файлов, сохранения правил перенаправления портов, включения маскарадинга и восстановления контекстов SELinux.

Содержимое файла `firewall.sh`:

```bash
#!/bin/bash
echo "Provisioning script $0"
echo "Copy configuration files"
cp -R /vagrant/provision/server/firewall/etc/* /etc
echo "Configure masquerading"
firewall-cmd --add-service=ssh-custom --permanent
firewall-cmd --add-forward-port=port=2022:proto=tcp:toport=22 --permanent
firewall-cmd --zone=public --add-masquerade --permanent
firewall-cmd --reload
restorecon -vR /etc
```

![Содержимое скрипта автоматизации firewall.sh](image/13.png){#fig:013 width=90%}

В файл Vagrantfile добавил вызов созданного скрипта в разделе конфигурации виртуальной машины server.

```ruby
server.vm.provision "server firewall",
  type: "shell",
  preserve_order: true,
  path: "provision/server/firewall.sh"
```

Данная конфигурация предназначена для запуска скрипта в процессе подготовки виртуальной машины Vagrant.

![Добавление скрипта firewall.sh в Vagrantfile](image/14.png){#fig:014 width=90%}

# Выводы

В ходе лабораторной работы я получил навыки расширенной настройки межсетевого экрана FirewallD в Linux. Создал пользовательскую службу ssh-custom, настроил перенаправление TCP-порта 2022 на порт 22 и проверил возможность подключения к серверу по SSH через новый порт. Также включил перенаправление IPv4-пакетов и маскарадинг в зоне public. Для автоматизации настройки межсетевого экрана подготовил скрипт firewall.sh и добавил его вызов в Vagrantfile.

# Контрольные вопросы

1. Где хранятся пользовательские файлы firewalld?

   Пользовательские файлы описания служб хранятся в каталоге `/etc/firewalld/services`, а стандартные файлы — в `/usr/lib/firewalld/services`.

2. Какую строку надо включить в пользовательский файл службы, чтобы указать порт TCP 2022?

   ```xml
   <port protocol="tcp" port="2022"/>
   ```

3. Какая команда позволяет перечислить все службы, доступные в настоящее время на сервере?

   ```bash
   firewall-cmd --get-services
   ```

4. В чём разница между трансляцией сетевых адресов (NAT) и маскарадингом (Masquerading)?

   NAT — общий механизм преобразования IP-адресов сетевых пакетов. Маскарадинг — разновидность NAT, при которой исходный адрес заменяется адресом выходного интерфейса, а номера портов используются для различения соединений.

5. Какая команда разрешает входящий трафик на порт 4404 и перенаправляет его в службу SSH по IP-адресу 10.0.0.10?

   ```bash
   firewall-cmd --add-forward-port=port=4404:proto=tcp:toport=22:toaddr=10.0.0.10
   ```

6. Какая команда используется для включения маскарадинга IP-пакетов для всех пакетов, выходящих в зону public?

   ```bash
   firewall-cmd --zone=public --add-masquerade
   ```

# Список литературы {.unnumbered}

::: {#refs}
:::
