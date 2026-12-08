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
title: "Лабораторная работа № 10"
subtitle: "Расширенные настройки SMTP-сервера"
license: "CC BY"
abstract: |
  В данном отчёте представлены результаты выполнения лабораторной работы по теме «Расширенные настройки SMTP-сервера».

  Описаны использованные методы, полученные экспериментальные данные и их анализ.

  Сделаны выводы о достижении поставленной цели.
keywords: [лабораторная работа]
---

# Введение

## Цель работы

Приобретение практических навыков по конфигурированию SMTP-сервера в части настройки аутентификации.

## Задание
 
- Настройте Dovecot для работы с LMTP.
- Настройте аутентификацию посредством SASL на SMTP-сервере.
- Настройте работу SMTP-сервера поверх TLS.
- Скорректируйте скрипт для Vagrant, фиксирующий действия расширенной настройки SMTP-сервера во внутреннем окружении виртуальной машины server.

# Выполнение лабораторной работы

## Настройка LMTP в Dovecot

На виртуальной машине `server` перешёл в режим суперпользователя и запустил мониторинг журнала почтовой службы командой `tail -f /var/log/maillog` (рис. @fig:001). Журнал позволяет отслеживать запуск служб и обработку почтовых сообщений.

![Мониторинг журнала почтовой службы](image/1.png){#fig:001 width=90%}

В файле `/etc/dovecot/dovecot.conf` добавил протокол LMTP к списку используемых протоколов (рис. @fig:002). LMTP обеспечивает локальную доставку сообщений от Postfix в почтовые ящики посредством Dovecot.

```conf
protocols = imap pop3 lmtp
```

![Добавление протокола LMTP](image/2.png){#fig:002 width=90%}

В файле `/etc/dovecot/conf.d/10-master.conf` настроил службу `lmtp` и UNIX-сокет для взаимодействия с Postfix (рис. @fig:003).

```conf
service lmtp {
  unix_listener /var/spool/postfix/private/dovecot-lmtp {
    group = postfix
    user = postfix
    mode = 0600
  }
}
```

Сокет принадлежит пользователю и группе `postfix`; права `0600` разрешают чтение и запись владельцу.

![Настройка службы LMTP в Dovecot](image/3.png){#fig:003 width=90%}

В Postfix указал транспорт локальной доставки через созданный сокет (рис. @fig:004).

```bash
postconf -e 'mailbox_transport = lmtp:unix:private/dovecot-lmtp'
```

![Настройка транспорта локальной доставки Postfix](image/4.png){#fig:004 width=90%}

В файле `/etc/dovecot/conf.d/10-auth.conf` задал параметр `auth_username_format = %Lu` (рис. @fig:005). Он приводит полное имя пользователя к нижнему регистру и сохраняет доменную часть, если она указана. В методических указаниях для исключения доменной части предусмотрен формат `%Ln`.

![Настройка формата имени пользователя](image/5.png){#fig:005 width=90%}

Для применения конфигурации перезапустил службы Postfix и Dovecot (рис. @fig:006).

```bash
systemctl restart postfix
systemctl restart dovecot
```

![Перезапуск почтовых служб](image/6.png){#fig:006 width=90%}

На клиентской виртуальной машине перешёл под учётную запись `sgurbanov` и выполнил отправку тестового сообщения с темой `LMTP test` (рис. @fig:007). В команде использован адрес `user@user.net`.

![Отправка тестового письма с клиента](image/7.png){#fig:007 width=90%}

Просмотрел журнал почтовой службы на сервере (рис. @fig:008). В журнале отображаются остановка и повторный запуск Postfix, а также сообщения Dovecot. Записи об успешной доставке тестового письма в представленном фрагменте отсутствуют.

![Просмотр журнала Postfix и Dovecot](image/8.png){#fig:008 width=90%}

## Настройка SMTP-аутентификации

В файле `/etc/dovecot/conf.d/10-master.conf` настроил службу аутентификации пользователей (рис. @fig:009).

```conf
service auth {
  unix_listener /var/spool/postfix/private/auth {
    group = postfix
    user = postfix
    mode = 0660
  }
  unix_listener auth-userdb {
    mode = 0600
    user = dovecot
  }
}
```

Назначение параметров:

- `service auth` — определение службы аутентификации Dovecot;
- `unix_listener /var/spool/postfix/private/auth` — сокет, через который Postfix обращается к Dovecot для проверки учётных данных;
- `group = postfix` и `user = postfix` — группа и владелец сокета;
- `mode = 0660` — права на чтение и запись для владельца и группы;
- `unix_listener auth-userdb` — сокет для получения сведений о пользователях;
- `mode = 0600` и `user = dovecot` — доступ владельцу `dovecot`.

![Настройка службы аутентификации Dovecot](image/9.png){#fig:009 width=90%}

Указал Dovecot в качестве механизма SASL для Postfix и задал путь к сокету аутентификации (рис. @fig:010).

```bash
postconf -e 'smtpd_sasl_type = dovecot'
postconf -e 'smtpd_sasl_path = private/auth'
```

![Настройка SASL в Postfix](image/10.png){#fig:010 width=90%}

Установил ограничения для получателей сообщений, предназначенные для предотвращения использования сервера в качестве открытого SMTP relay (рис. @fig:011).

```bash
postconf -e 'smtpd_recipient_restrictions = reject_unknown_recipient_domain, permit_mynetworks, reject_non_fqdn_recipient, reject_unauth_destination, reject_unverified_recipient, permit'
```

Назначение ограничений:

- `reject_unknown_recipient_domain` — отклонение сообщений для неизвестных доменов получателей;
- `permit_mynetworks` — разрешение для клиентов доверенных сетей;
- `reject_non_fqdn_recipient` — отклонение неполных адресов получателей;
- `reject_unauth_destination` — запрет неразрешённой пересылки почты;
- `reject_unverified_recipient` — отклонение адресов получателей, не прошедших проверку;
- `permit` — разрешение запроса, если предыдущие ограничения не привели к отклонению.

![Настройка ограничений для получателей](image/11.png){#fig:011 width=90%}

Ограничил список доверенных сетей диапазоном локальных адресов `127.0.0.0/8` (рис. @fig:012).

```bash
postconf -e 'mynetworks = 127.0.0.0/8'
```

![Настройка доверенной сети Postfix](image/12.png){#fig:012 width=90%}

Для проверки SASL временно включил аутентификацию на порту 25 в файле `/etc/postfix/master.cf` (рис. @fig:013). Параметр `smtpd_sasl_auth_enable=yes` включает возможность аутентификации, а `permit_sasl_authenticated` разрешает работу аутентифицированным пользователям в рамках заданных ограничений.

![Включение SMTP-аутентификации на порту 25](image/13.png){#fig:013 width=90%}

Перезапустил Postfix и Dovecot для применения изменений (рис. @fig:014).

![Перезапуск Postfix и Dovecot](image/14.png){#fig:014 width=90%}

На клиентской виртуальной машине выполнил команду установки Telnet (рис. @fig:015).

```bash
dnf -y install telnet
```

![Установка Telnet на клиенте](image/15.png){#fig:015 width=90%}

Сформировал строку для механизма `AUTH PLAIN`, содержащую имя пользователя и пароль, разделённые нулевыми байтами и закодированные в Base64 (рис. @fig:016). Base64 является кодированием, а не шифрованием.

![Формирование строки аутентификации Base64](image/16.png){#fig:016 width=90%}

Подключился к серверу `server.sgurbanov.net` через порт 25 командой `telnet server.sgurbanov.net 25` и выполнил `EHLO test` (рис. @fig:017). В ответе сервера присутствуют возможности `STARTTLS` и `AUTH PLAIN`.

![Подключение к SMTP-серверу через Telnet](image/17.png){#fig:017 width=90%}

Выполнил команду `AUTH PLAIN` с подготовленной строкой. Ответ `235 2.7.0 Authentication successful` подтверждает успешную аутентификацию пользователя на SMTP-сервере (рис. @fig:018).

![Успешная SMTP-аутентификация](image/18.png){#fig:018 width=90%}

## Настройка SMTP over TLS

Для настройки шифрования скопировал временный сертификат и закрытый ключ Dovecot в соответствующие каталоги `/etc/pki/tls` (рис. @fig:019).

```bash
cp /etc/pki/dovecot/certs/dovecot.pem /etc/pki/tls/certs
cp /etc/pki/dovecot/private/dovecot.pem /etc/pki/tls/private
```

![Копирование сертификата и закрытого ключа](image/19.png){#fig:019 width=90%}

Настроил в Postfix пути к сертификату и ключу, базу кэширования TLS-сессий и уровни безопасности входящих и исходящих SMTP-соединений (рис. @fig:020).

```bash
postconf -e 'smtpd_tls_cert_file=/etc/pki/tls/certs/dovecot.pem'
postconf -e 'smtpd_tls_key_file=/etc/pki/tls/private/dovecot.pem'
postconf -e 'smtpd_tls_session_cache_database = btree:/var/lib/postfix/smtpd_scache'
postconf -e 'smtpd_tls_security_level = may'
postconf -e 'smtp_tls_security_level = may'
```

Значение `may` предусматривает использование TLS при наличии такой возможности.

![Настройка параметров TLS в Postfix](image/20.png){#fig:020 width=90%}

В файле `/etc/postfix/master.cf` настроил службу `submission` для приёма клиентских подключений на порту 587 (рис. @fig:021).

```conf
submission inet n - n - - smtpd
  -o smtpd_tls_security_level=encrypt
  -o smtpd_sasl_auth_enable=yes
  -o smtpd_recipient_restrictions=reject_non_fqdn_recipient,reject_unknown_recipient_domain,permit_sasl_authenticated,reject
```

Параметр `encrypt` требует использования TLS, а SASL обеспечивает проверку учётных данных.

![Настройка службы submission](image/21.png){#fig:021 width=90%}

Разрешил службу `smtp-submission` в межсетевом экране, сохранил изменения и перезапустил Postfix (рис. @fig:022). Ответы `success` подтверждают применение правил межсетевого экрана.

```bash
firewall-cmd --add-service=smtp-submission
firewall-cmd --add-service=smtp-submission --permanent
firewall-cmd --reload
systemctl restart postfix
```

![Настройка межсетевого экрана и перезапуск Postfix](image/22.png){#fig:022 width=90%}

На клиенте проверил подключение к серверу с использованием OpenSSL (рис. @fig:023).

```bash
openssl s_client -starttls smtp -crlf -connect server.sgurbanov.net:587
```

Сервер предоставил сертификат. Предупреждение `self-signed certificate` связано с использованием самоподписанного сертификата; доверенная проверка сертификата не пройдена.

![Проверка STARTTLS через OpenSSL](image/23.png){#fig:023 width=90%}

После подключения выполнил `EHLO test`. В списке возможностей сервера присутствует `AUTH PLAIN`, что подтверждает доступность механизма аутентификации в данном соединении (рис. @fig:024).

![Проверка возможностей SMTP-сервера через TLS](image/24.png){#fig:024 width=90%}

При первой попытке аутентификации сервер вернул ошибку `535 5.7.8` из-за некорректной строки Base64. После этого команда была введена повторно с исправленной строкой (рис. @fig:025).

![Проверка AUTH PLAIN через TLS](image/25.png){#fig:025 width=90%}

## Внесение изменений в настройки внутреннего окружения виртуальной машины

Перешёл в каталог `/vagrant/provision/server` и выполнил команды копирования файлов `dovecot.conf`, `10-master.conf`, `10-auth.conf` и `master.cf` в соответствующие подкаталоги `mail/etc` (рис. @fig:026). Это позволяет сохранять параметры служб для последующего развёртывания виртуальной машины. На скриншоте отображаются запросы подтверждения перезаписи файлов.

```bash
cd /vagrant/provision/server
cp -R /etc/dovecot/dovecot.conf /vagrant/provision/server/mail/etc/dovecot/
cp -R /etc/dovecot/conf.d/10-master.conf /vagrant/provision/server/mail/etc/dovecot/conf.d/
cp -R /etc/dovecot/conf.d/10-auth.conf /vagrant/provision/server/mail/etc/dovecot/conf.d/
mkdir -p /vagrant/provision/server/mail/etc/postfix/
cp -R /etc/postfix/master.cf /vagrant/provision/server/mail/etc/postfix/
```

![Копирование конфигурационных файлов в каталог Vagrant](image/26.png){#fig:026 width=90%}

В серверном скрипте `/vagrant/provision/server/mail.sh` зафиксировал установку пакетов Postfix, Dovecot и Telnet, копирование конфигураций, правила межсетевого экрана, настройки домена `sgurbanov.net`, параметры SASL и TLS, а также команды управления почтовыми службами (рис. @fig:027).

![Скрипт настройки почтовых служб Vagrant](image/27.png){#fig:027 width=90%}

# Контрольные вопросы

1. Приведите пример задания формата аутентификации пользователя в Dovecot в форме логина с указанием домена.

   В файле `/etc/dovecot/conf.d/10-auth.conf` можно указать `auth_username_format = %Lu`. Переменная `%u` содержит полное имя пользователя, а модификатор `L` приводит его к нижнему регистру.

2. Какие функции выполняет почтовый Relay-сервер?

   Relay-сервер принимает электронные письма и пересылает их другим почтовым серверам по направлению к конечному получателю.

3. Какие угрозы безопасности могут возникнуть в случае настройки почтового сервера как Relay-сервера?

   При отсутствии ограничений сервер может использоваться для несанкционированной пересылки сообщений и массовых спам-рассылок. Это может привести к перегрузке ресурсов и попаданию IP-адреса или домена в чёрные списки.

# Вывод

В ходе лабораторной работы приобретены практические навыки расширенной настройки SMTP-сервера Postfix совместно с Dovecot. Настроены параметры локальной доставки LMTP, механизм SASL, ограничения для получателей и служба submission с обязательным TLS. Успешная аутентификация на порту 25 подтверждена ответом сервера; на порту 587 проверены подключение STARTTLS и доступность AUTH PLAIN. В серверном скрипте Vagrant зафиксированы параметры расширенной настройки почтовых служб.

# Список литературы {.unnumbered}

- Postfix SASL Howto. — <http://www.postfix.org/SASL_README.html>.

::: {#refs}
:::