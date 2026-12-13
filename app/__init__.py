import ssl

# shortcut: mysql-connector-python 26.x still reads ssl.PROTOCOL_TLSv1, TLSv1_1 and TLSv1_2, which
# Python 3.15 removed, so importing it crashes. Pointing them at PROTOCOL_TLS_CLIENT lets it import;
# they are only used if someone asks for one exact old TLS version, which this project never does.
# Delete this once the connector stops using them (try removing it after each connector upgrade).
for _name in ("PROTOCOL_TLSv1", "PROTOCOL_TLSv1_1", "PROTOCOL_TLSv1_2"):
    if not hasattr(ssl, _name):
        setattr(ssl, _name, ssl.PROTOCOL_TLS_CLIENT)
