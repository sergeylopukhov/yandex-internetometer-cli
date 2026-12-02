# Яндекс Интернетометр CLI

[![Версия](https://img.shields.io/github/v/release/sergeylopukhov/yandex-internetometer-cli?label=release)](https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/latest)
[![Сборка и тесты](https://github.com/sergeylopukhov/yandex-internetometer-cli/actions/workflows/build.yml/badge.svg)](https://github.com/sergeylopukhov/yandex-internetometer-cli/actions/workflows/build.yml)

Тест скорости интернета из терминала Linux или macOS. Команда `yandex-internetometer` выбирает сервер CDN Яндекса, измеряет скачивание и отдачу, затем показывает HTTP-задержку и джиттер. Для мониторинга есть вывод в JSON.

```console
$ yandex-internetometer
Server        cloudcdn-std-10.cdn.yandex.net
Download      306.80 Mbps
Upload        244.12 Mbps
HTTP latency  127.16 ms
Jitter        7.13 ms
```

*Пример замера на Mac с Apple Silicon.*

## Установка

Для CLI нужны Bash, curl и jq. Если их ещё нет, установите зависимости:

| Система | Команда |
|---|---|
| Debian, Ubuntu, Linux Mint | `sudo apt update && sudo apt install bash curl jq` |
| Fedora, Rocky Linux, AlmaLinux | `sudo dnf install bash curl jq` |
| Arch Linux, Manjaro | `sudo pacman -S --needed bash curl jq` |
| openSUSE | `sudo zypper install bash curl jq` |
| macOS | Если команда `jq --version` не найдена и установлен Homebrew, выполните `brew install jq`. |

Установщик выберет архив для вашей системы, проверит SHA-256 и положит команду в `~/.local/bin`. Для установки самой CLI права администратора не нужны.

```sh
curl -fsSLo install-internetometer.sh https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v0.1.0/install.sh &&
  sh install-internetometer.sh
```

Первый замер можно запустить по полному пути:

```sh
"$HOME/.local/bin/yandex-internetometer"
```

Чтобы вызывать команду по имени, добавьте `export PATH="$HOME/.local/bin:$PATH"` в настройки своей оболочки.

Установку опубликованного архива под обычным пользователем и запуск нативного движка [проверили в Debian 12, Ubuntu 22.04, Fedora и Arch Linux](https://github.com/sergeylopukhov/yandex-internetometer-cli/actions/runs/46911883690).

### Скачать вручную

| Система | Intel / AMD x86‑64 | ARM64 |
|---|---|---|
| Linux с glibc | [linux-x86_64.tar.gz][lx] | [linux-arm64.tar.gz][la] |
| macOS | [Intel Mac][mx] | [Apple Silicon][ma] |

Распакуйте выбранный архив и запустите `./yandex-internetometer`. Контрольные суммы всех архивов есть в [SHA256SUMS][sums]. Linux-сборки подготовлены на Ubuntu 22.04. Для систем с musl, в том числе Alpine Linux, предусмотрена сборка из исходников.

## Команды

| Задача | Команда |
|---|---|
| Обычный замер с индикацией в терминале | `yandex-internetometer` |
| Получить результат для скрипта | `yandex-internetometer --format=json` |
| Вывести только скорость отдачи в Мбит/с | `yandex-internetometer --json \| jq -e '.upload_mbps'` |
| Измерять по 5 секунд в 2 потока | `yandex-internetometer --duration 5 --streams 2` |
| Провести оба теста скорости через HTTPS | `yandex-internetometer --protocol https` |

По умолчанию скачивание и отдача занимают по 10 секунд плюс прогрев. На время замера утилита может занять весь канал. Остановить тест можно сочетанием Ctrl+C. В режиме JSON результат поступает в stdout, диагностика — в stderr. Код возврата успешного замера — `0`.

`--duration` принимает от 1 до 60 секунд, `--streams` — от 1 до 8 потоков. Режим `--protocol auto` проверяет доступность HTTP и при необходимости переключается на HTTPS с проверкой сертификатов. Для отдачи учитываются байты, получение которых подтвердил сервер. HTTP-задержка — медиана времени до первого байта ответа. Джиттер — среднее абсолютное отклонение от этой медианы.

## Сборка из исходников

Понадобятся Python 3, компилятор C, Bash, curl, jq и доступ к GitHub. Скрипт проверяет исходники движка по SHA-256 и собирает CLI для текущей системы.

```sh
git clone https://github.com/sergeylopukhov/yandex-internetometer-cli.git
cd yandex-internetometer-cli
python3 scripts/build.py
dist/yandex-internetometer --version
python3 tests/test_cli.py
```

При запуске CLI распаковывает движок в закрытый временный каталог. Если временный раздел смонтирован с `noexec`, задайте `TMPDIR` на разделе, где разрешён запуск программ.

Для роутеров доступен [Интернетометр для OpenWrt][wrt] с интерфейсом LuCI, историей и расписанием. Оба проекта используют один движок измерений. CLI распространяется по [лицензии MIT](LICENSE) и не связан с компанией Яндекс. [Официальный Интернетометр Яндекса](https://yandex.ru/internet/).

[lx]: https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v0.1.0/yandex-internetometer-linux-x86_64.tar.gz
[la]: https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v0.1.0/yandex-internetometer-linux-arm64.tar.gz
[mx]: https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v0.1.0/yandex-internetometer-macos-x86_64.tar.gz
[ma]: https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v0.1.0/yandex-internetometer-macos-arm64.tar.gz
[sums]: https://github.com/sergeylopukhov/yandex-internetometer-cli/releases/download/v0.1.0/SHA256SUMS
[wrt]: https://github.com/sergeylopukhov/luci-app-yandex-internetometer
