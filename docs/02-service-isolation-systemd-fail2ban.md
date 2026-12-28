# Fase 2: Isolamento de Processos (`systemd`), Menor Privilégio e Fail2Ban

## Objetivo
Garantir que aplicações sejam executadas sem privilégios administrativos em ambiente confinado (*sandbox*), isoladas da rede externa e protegidas contra tentativas persistentes de intrusão.

---

## Decisões de Arquitetura e Segurança (ADRs)

1. **Princípio do Menor Privilégio (`appservice`):** Criação de usuário de sistema sem diretório `/home` e sem shell interativo (`/usr/sbin/nologin`). Caso a aplicação seja comprometida, o atacante não possui acesso administrativo nem shell válido.
2. **Sandboxing via `systemd`:** Uso das diretivas `NoNewPrivileges=true`, `ProtectSystem=strict`, `ProtectHome=true` e `PrivateTmp=true` para restringir o acesso do processo ao sistema de arquivos do host.
3. **Bind Exclusivo em Loopback (`127.0.0.1:8081`):** A aplicação não escuta na interface de rede externa (`0.0.0.0`), forçando todo o tráfego a passar obrigatoriamente pelo Proxy Reverso.
4. **Resiliência Automática:** Configurado `Restart=always` com `RestartSec=5` para auto-recuperação em caso de falha crítica do processo.
5. **Prevenção de Intrusão (`Fail2Ban`):** Monitoramento ativo dos logs do `systemd` para banimento automático (1 hora) de IPs que excederem 3 tentativas falhas na porta SSH `2222`.

---

## Passo a Passo de Implementação (Playbook)

### 1. Instalação e Configuração do Fail2Ban
```bash
sudo apt update && sudo apt install -y fail2ban

sudo tee /etc/fail2ban/jail.d/sshd-custom.local > /dev/null << 'CONF'
[sshd]
enabled = true
port = 2222
filter = sshd
backend = systemd
maxretry = 3
findtime = 10m
bantime = 1h
CONF

sudo systemctl enable --now fail2ban
sudo systemctl restart fail2ban
```

### 2. Criação do Usuário de Serviço Sem Privilégios
```bash
sudo useradd --system --no-create-home --shell /usr/sbin/nologin appservice
sudo mkdir -p /opt/backend-api
sudo chown -R appservice:appservice /opt/backend-api
```

### 3. Deploy da Aplicação de Teste (Escutando apenas em Localhost)
```bash
sudo tee /opt/backend-api/server.py > /dev/null << 'PY'
from http.server import BaseHTTPRequestHandler, HTTPServer
import json, os

class HealthHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header("Content-type", "application/json")
        self.end_headers()
        payload = {
            "status": "healthy",
            "service": "backend-api-lab",
            "uid": os.getuid()
        }
        self.wfile.write(json.dumps(payload).encode())

if __name__ == "__main__":
    server = HTTPServer(("127.0.0.1", 8081), HealthHandler)
    server.serve_forever()
PY

sudo chown appservice:appservice /opt/backend-api/server.py
```

### 4. Configuração do Serviço Resiliente e Confinado (`systemd`)
```bash
sudo tee /etc/systemd/system/backend-api.service > /dev/null << 'UNIT'
[Unit]
Description=Backend API Lab Service (Isolated)
After=network.target

[Service]
Type=simple
User=appservice
Group=appservice
WorkingDirectory=/opt/backend-api
ExecStart=/usr/bin/python3 /opt/backend-api/server.py

Restart=always
RestartSec=5

NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
UNIT

sudo systemctl daemon-reload
sudo systemctl enable --now backend-api.service
```

---

## Comandos de Validação e Auditoria

```bash
# Verifica o status da jail do Fail2Ban
sudo fail2ban-client status sshd

# Verifica o status do serviço e logs
sudo systemctl status backend-api.service

# Valida a resposta local e o UID não-privilegiado do processo
curl -s http://127.0.0.1:8081

# Confirma isolamento de rede (bind exclusivo em 127.0.0.1)
ss -tulnp | grep 8081
```
