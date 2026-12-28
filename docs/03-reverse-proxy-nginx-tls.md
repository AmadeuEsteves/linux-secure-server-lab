# Fase 3: Proxy Reverso, Terminação TLS/HTTPS e Cabeçalhos de Segurança

## Objetivo
Implementar uma camada de borda utilizando o Nginx como Proxy Reverso para expor a aplicação interna de forma criptografada (HTTPS), ocultando a topologia do backend e aplicando cabeçalhos de proteção HTTP.

---

## Decisões de Arquitetura e Segurança (ADRs)

1. **Ocultação da Camada de Aplicação:** A API interna permanece vinculada exclusivamente a `127.0.0.1:8081` e bloqueada no firewall externo. Apenas as portas `80` e `443` do Nginx são expostas.
2. **Terminação TLS e Redirecionamento Forçado:** Todo tráfego recebido na porta `80` (HTTP) sofre redirecionamento permanente (`301`) para `443` (HTTPS), aceitando exclusivamente os protocolos modernos `TLSv1.2` e `TLSv1.3`.
3. **Supressão de Assinatura (`server_tokens off`):** Remove a versão exata do servidor web nas respostas HTTP e páginas de erro, dificultando o reconhecimento automatizado de vulnerabilidades.
4. **Cabeçalhos de Segurança HTTP (OWASP):**
   - `X-Frame-Options: DENY` (mitigação contra ataques de *Clickjacking*).
   - `X-Content-Type-Options: nosniff` (impede *MIME-sniffing* pelo navegador).
   - `Referrer-Policy: strict-origin-when-cross-origin` (controla o vazamento de metadados de origem).

---

## Passo a Passo de Implementação (Playbook)

### 1. Instalação do Nginx e Geração do Certificado TLS (Laboratório)
```bash
sudo apt update && sudo apt install -y nginx openssl

sudo mkdir -p /etc/nginx/ssl
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/lab-selfsigned.key \
  -out /etc/nginx/ssl/lab-selfsigned.crt \
  -subj "/C=BR/ST=Ceara/L=Fortaleza/O=LinuxLab/OU=Architecture/CN=192.168.1.105"

sudo chmod 600 /etc/nginx/ssl/lab-selfsigned.key
```

### 2. Configuração do Virtual Host com Proxy Reverso
```bash
sudo rm -f /etc/nginx/sites-enabled/default

sudo tee /etc/nginx/sites-available/secure-reverse-proxy.conf > /dev/null << 'CONF'
server {
    listen 80;
    listen [::]:80;
    server_name 192.168.1.105;
    return 301 https://hostrequest_uri;
}

server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name 192.168.1.105;

    ssl_certificate /etc/nginx/ssl/lab-selfsigned.crt;
    ssl_certificate_key /etc/nginx/ssl/lab-selfsigned.key;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers on;

    server_tokens off;

    add_header X-Frame-Options "DENY" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;

    location / {
        proxy_pass http://127.0.0.1:8081;
        proxy_http_version 1.1;

        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
CONF

sudo ln -sf /etc/nginx/sites-available/secure-reverse-proxy.conf /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

### 3. Liberação das Portas HTTP/HTTPS no Firewall (UFW)
```bash
sudo ufw allow 80/tcp comment 'HTTP Redirect to HTTPS'
sudo ufw allow 443/tcp comment 'HTTPS Reverse Proxy'
```

---

## Comandos de Validação e Auditoria

```bash
# Valida a sintaxe dos arquivos de configuração do Nginx
sudo nginx -t

# Confirma as portas expostas na interface externa (apenas 80, 443 e 2222)
sudo ufw status numbered
ss -tulnp

# Testa o redirecionamento HTTP -> HTTPS e verifica os cabeçalhos de segurança
curl -ik https://192.168.1.105
```
