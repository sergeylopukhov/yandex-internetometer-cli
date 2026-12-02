# Яндекс Интернетометр CLI

Неофициальная консольная утилита для Linux и macOS. Измеряет скорость скачивания и отдачи через CDN Яндекса, HTTP-задержку и джиттер. Работает от обычного пользователя.

## Установка

Скачайте архив для своей системы и архитектуры из [выпусков проекта](https://github.com/sergeylopukhov/yandex-internetometer-cli/releases). Для Mac с чипом Apple нужен `macos-arm64`, для Mac с процессором Intel — `macos-x86_64`. Для Linux доступны `linux-x86_64` и `linux-arm64` (glibc, сборка на Ubuntu 22.04).

Например, на Apple Silicon:

```sh
tar -xzf yandex-internetometer-macos-arm64.tar.gz
mkdir -p "$HOME/.local/bin"
install -m 755 yandex-internetometer "$HOME/.local/bin/yandex-internetometer"
"$HOME/.local/bin/yandex-internetometer"
```

Если `~/.local/bin` входит в `PATH`, команду можно запускать по имени. Для работы нужны Bash, curl, jq и стандартные утилиты системы. Если jq отсутствует, установите его из пакетов дистрибутива или через `brew install jq` на macOS.

## Запуск

```sh
yandex-internetometer
yandex-internetometer --format=json
yandex-internetometer --duration 5 --streams 2
yandex-internetometer --protocol https
```

По умолчанию скачивание и отдача занимают по 10 секунд плюс прогрев. Затем утилита измеряет задержку по HTTP-запросам. Это медиана времени до первого байта, джиттер — среднее абсолютное отклонение от медианы. В терминале виден ход замера. Ctrl+C прерывает тест. В режиме JSON результат выводится в stdout, диагностика — в stderr. Успешный замер возвращает код 0.

`--duration` задаёт длительность каждого этапа от 1 до 60 секунд, `--streams` — от 1 до 8 потоков. В режиме `auto` утилита проверяет доступность HTTP и при необходимости использует HTTPS. Для HTTPS используется curl с проверкой сертификатов. Исходящий тест считает байты, подтверждённые сервером. Во время измерения возможна полная загрузка канала.

## Сборка

```sh
python3 scripts/build.py
dist/yandex-internetometer --help
python3 tests/test_cli.py
```

Нужны Python 3, компилятор C и доступ к GitHub. Скрипт загружает исходники движка из зафиксированного коммита [Интернетометра для OpenWrt](https://github.com/sergeylopukhov/luci-app-yandex-internetometer/tree/4386e49db6d34ba2e0603377d9ef3cd8c1812a2e), проверяет SHA-256 и собирает исполняемый файл для текущей платформы. При запуске движок распаковывается в закрытый временный каталог. Нужен временный раздел, на котором разрешено выполнение программ для нативного HTTP-движка.

Проект распространяется по лицензии MIT. Официальный сервис Яндекса — [Интернетометр](https://yandex.ru/internet/).
