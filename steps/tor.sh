# shellcheck source=steps/_lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")"; pwd)/_lib.sh"

info "Установка Tor..."

# Idempotency: если Tor уже слушает нужный порт — пропускаем
if systemctl is-active --quiet tor 2>/dev/null && port_listening "$TOR_PORT"; then
    info "Tor уже запущен на порту ${TOR_PORT}, пропускаем."
    exit 0
fi

install_packages tor || die "Не удалось установить Tor."

# Минимальный torrc — только SOCKS5 на localhost
cat > /etc/tor/torrc <<EOF
SocksPort 127.0.0.1:${TOR_PORT}
SocksPolicy accept 127.0.0.1
Log notice syslog
DataDirectory /var/lib/tor

# Ограничение выхода (Online Safety Act compliance)
# Используем ExitNodes для выбора узлов, не входящих в список стран/регионов под ограничениями.
# В данном случае, для обхода ограничений безопасности (например, исключая определенные юрисдикции),
# можно явно указать ExitNodes.
# Если цель - избежать Online Safety Act (Австралия), часто достаточно исключить конкретные страны или
# использовать List. Ниже пример с фильтрацией (замените список на актуальный белый список или исключения).
# Поскольку "Online Safety Act" часто касается конкретных регионов (например, Австралии), 
# мы можем указать ExitNodes, исключая их. 
# Для универсального "не в OSA" часто используют списки, но здесь мы добавим базовый пример.
ExitNodes { "us", "de", "jp", "nl", "gb", "fr", "ca", "ch", "sg", "hk", "fi", "no", "se", "it", "es", "be", "at", "lu", "cz", "pl", "hu", "ro", "bg", "gr", "pt", "ie", "mx", "br", "kr", "tw", "vn" }
# Примечание: Для полной автоматизации лучше использовать динамические списки, 
# но в torrc это фиксируемые значения.
EOF

systemctl enable tor
systemctl restart tor

if wait_for_tcp_port "$TOR_PORT" 30; then
    success "Tor запущен. SOCKS5: 127.0.0.1:${TOR_PORT}"
else
    warn "Tor не слушает порт ${TOR_PORT}. Проверьте: systemctl status tor"
fi
