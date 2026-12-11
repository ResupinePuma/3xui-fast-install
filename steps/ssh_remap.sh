#!/usr/bin/env bash
# shellcheck source=steps/_lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")"; pwd)/_lib.sh"

info "Переназначение порта SSH на случайный порт в диапазоне 30000-30999 (через sshd_config.d)..."

# 1. Выбираем случайный порт
RAND_PORT=$(shuf -i 30000-30999 -n 1)
export SSH_PORT=$RAND_PORT

# 2. Создаем конфиг в sshd_config.d
# Это предпочтительнее изменения основного конфига.
CONF_FILE="/etc/ssh/sshd_config.d/90port.conf"
echo "Port $SSH_PORT" > "$CONF_FILE"
chmod 644 "$CONF_FILE"

# 3. Проверяем, что sshd_config.d включен. 
# Если нет, это обычно требует ручного вмешательства или правки основного конфига.
if ! grep -q "Include /etc/ssh/sshd_config.d/*" /etc/ssh/sshd_config; then
    warn "Директива 'Include /etc/ssh/sshd_config.d/*' не найдена в /etc/ssh/sshd_config. 
    Для работы нового конфига убедитесь, что она включена в конце основного файла."
fi

# 4. Перезапускаем sshd (проверяем синтаксис перед этим)
if sshd -t; then
    systemctl restart ssh
    success "SSH переназначен на порт: $SSH_PORT (конфиг: $CONF_FILE)"
else
    die "Ошибка синтаксиса sshd_config. Проверьте конфигурацию."
fi
