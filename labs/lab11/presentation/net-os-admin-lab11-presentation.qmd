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
title: Лабораторная 
subtitle: Структура и оформление
license: CC BY
date: today
date-format: "YYYY-MM-DD" # Example: 2025-09-06
---

# Информация

## Докладчик и стенд

- Гурбанов Сарча
- Студент
- Российский университет дружбы народов
- 1032249184@rudn.ru

# Вводная часть

## Цель и задачи

Приобрести практические навыки настройки удалённого доступа к серверу по SSH.

- Запретить прямой вход под `root` и задать список разрешённых пользователей.
- Проверить подключения по стандартному порту `22` и дополнительному порту `2022`.
- Настроить вход по ключу для `sgurbanov`.
- Открыть веб-страницу сервера через локальный SSH-туннель.
- Подготовить сценарий для применения настроек в Vagrant.

# Выполнение лабораторной работы

# Запрет удалённого доступа по SSH для пользователя root

## Пароль root и системный журнал

На сервере команда `passwd root` задала пароль. В соседнем терминале для просмотра журнала использовалась команда `journalctl -x -f`.

![Задание пароля пользователя root](image/1.png){width=63%}

![Команда просмотра системных событий](image/2.png){width=49%}

## Запрет прямого входа под root

В `/etc/ssh/sshd_config` добавлена директива `PermitRootLogin no`. Для применения правок используется `systemctl restart sshd`.

:::: {.columns}
::: {.column width="38%"}
![Директива PermitRootLogin no](image/5.png){width=100% height=52%}
:::

::: {.column width="59%"}
Первая попытка вернула `Permission denied`.

![Отказ при первой попытке входа](image/3.png){width=100%}

При повторе произошёл сброс соединения.

![Сброс соединения при повторной попытке входа](image/6.png){width=100%}
:::
::::

# Ограничение списка пользователей для удалённого доступа по SSH

## Список разрешённых пользователей

:::: {.columns}
::: {.column width="47%"}
**Разрешён только `vagrant`**

![Директива AllowUsers vagrant](image/9.png){width=83% height=30%}

Вход `sgurbanov` отклонён.

![Сообщение Permission denied](image/10.png){width=100%}
:::

::: {.column width="50%"}
**В список добавлен `sgurbanov`**

![Директива AllowUsers vagrant sgurbanov](image/11.png){width=83% height=30%}

После ввода пароля открылась оболочка сервера.

![Успешный вход пользователя sgurbanov](image/12.png){width=100%}
:::
::::

# Настройка дополнительных портов для удалённого доступа по SSH

## Порты 22 и 2022 в sshd_config

После перезапуска служба слушала порт `22`. Привязка к порту `2022` завершилась ошибкой `Permission denied`.

:::: {.columns}
::: {.column width="24%"}
![Директивы Port 22 и Port 2022](image/13.png){width=96%}
:::

::: {.column width="73%"}
![Статус sshd после первого перезапуска с портом 2022](image/14.png){width=100%}
:::
::::

## Настройка SELinux и firewalld

Для `2022/tcp` задан тип SELinux `ssh_port_t`. Порт открыт в текущей и постоянной конфигурациях `firewalld`.

```bash
semanage port -a -t ssh_port_t -p tcp 2022
firewall-cmd --add-port=2022/tcp
firewall-cmd --add-port=2022/tcp --permanent
```

:::: {.columns}
::: {.column width="49%"}
![Назначение порту типа ssh_port_t](image/15.png){width=100%}
:::

::: {.column width="49%"}
![Добавление порта в firewalld](image/16.png){width=100%}
:::
::::

## Проверка подключения через порт 22

Подключение через стандартный порт прошло успешно. В сеансе команда `sudo -i` открыла оболочку `root`.

:::: {.columns}
::: {.column width="55%"}
![Начало сеанса SSH на порту 22](image/17.png){width=100%}
:::

::: {.column width="42%"}
![Получение прав администратора и завершение сеанса](image/18.png){width=100% height=54%}
:::
::::

## Проверка подключения через порт 2022

Параметр `-p 2022` указал дополнительный порт. После проверки `sudo -i` две команды `logout` завершили сеанс.

:::: {.columns}
::: {.column width="55%"}
![Начало сеанса SSH на порту 2022](image/19.png){width=100%}
:::

::: {.column width="42%"}
![Получение прав администратора и выход через logout](image/20.png){width=100%}
:::
::::

# Настройка удалённого доступа по SSH по ключу

## Ключ Ed25519

На сервере включена аутентификация по ключу. На клиенте команда `ssh-keygen` создала пару ключей Ed25519.

:::: {.columns}
::: {.column width="30%"}
![Директива PubkeyAuthentication yes](image/21.png){width=100%}
:::

::: {.column width="67%"}
![Создание пары ключей Ed25519](image/22.png){width=100% height=61%}
:::
::::

## Копирование открытого ключа

При выполнении `ssh-copy-id sgurbanov@server.sgurbanov.net` клиент запросил пароль удалённой учётной записи для установки открытого ключа.

![Копирование открытого ключа Ed25519](image/23.png){width=99%}

## Вход по ключу

Команда `ssh sgurbanov@server.sgurbanov.net` открыла оболочку сервера без запроса пароля учётной записи.

![Подключение к серверу по ключу](image/24.png){width=99%}

# Организация SSH-туннеля и переадресация TCP-портов

## Локальная переадресация

В первом выводе `lsof | grep TCP` уже видны активные соединения SSH.

![Вывод lsof до запуска туннеля](image/26.png){width=100%}

Туннель пересылает соединения с порта `8080` клиента на порт `80` сервера.

```bash
ssh -fNL 8080:localhost:80 sgurbanov@server.sgurbanov.net
```

![Команда запуска SSH-туннеля](image/27.png){width=87%}

## Проверка SSH-туннеля

Вывод `lsof` показал, что процесс `ssh` слушает `localhost:8080` по IPv4 и IPv6. Имя `webcache` соответствует порту `8080`.

![Вывод lsof после запуска туннеля](image/29.png){width=99%}

По адресу `http://localhost:8080` открылась веб-страница сервера.

![Веб-страница сервера в браузере клиента](image/30.png){width=78%}

# Внесение изменений в настройки виртуальной машины

## Подготовка конфигурации Vagrant

Конфигурация `sshd_config` скопирована из `/etc/ssh/` в каталог `/vagrant/provision/server/ssh/etc/ssh/`. В каталоге `/vagrant/provision/server/` создан исполняемый файл `ssh.sh`.

![Копирование конфигурации sshd и создание ssh.sh](image/31.png){width=100%}

## Сценарий ssh.sh

Сценарий копирует конфигурацию, восстанавливает метки SELinux, открывает порт `2022` и перезапускает `sshd`.

![Сценарий ssh.sh в редакторе Nano](image/32.png){width=75% height=61%}

::: {.notes}

```bash
#!/bin/bash
echo "Provisioning script $0"
echo "Copy configuration files"
cp -R /vagrant/provision/server/ssh/etc/* /etc
restorecon -vR /etc
echo "Configure firewall"
firewall-cmd --add-port=2022/tcp
firewall-cmd --add-port=2022/tcp --permanent
echo "Tuning SELinux"
semanage port -a -t ssh_port_t -p tcp 2022
echo "Restart sshd service"
systemctl restart sshd
```

:::

## Подключение сценария в Vagrantfile

В настройках машины `server` добавлен вызов сценария настройки SSH.

```ruby
server.vm.provision "server ssh",
  type: "shell",
  preserve_order: true,
  path: "provision/server/ssh.sh"
```

![Фрагмент Vagrantfile с подключённым сценарием](image/33.png){width=62%}

# Заключение

## Вывод

- В конфигурации OpenSSH запрещён прямой вход под `root`. В список разрешённых добавлены `vagrant` и `sgurbanov`.
- С клиента проверены подключения на портах `22` и `2022`, а также вход по ключу Ed25519.
- Работа туннеля подтверждена загрузкой веб-страницы через `localhost:8080`.
- Для применения настроек SSH подготовлен сценарий и добавлен его вызов в `Vagrantfile`.
