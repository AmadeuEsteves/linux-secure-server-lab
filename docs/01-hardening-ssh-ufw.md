# Fase 1: Hardening de Acesso Remoto (SSH) e Firewall (UFW)

## Objetivo
Configurar o acesso administrativo remoto via SSH eliminando vetores comuns de ataque (força bruta, login direto como `root` e varreduras na porta padrão) e aplicar uma política de firewall *Zero-Trust* para o tráfego de entrada.

---

## Decisões de Arquitetura e Segurança (ADRs)

1. **Alteração da Porta Padrão (`22` -> `2222`):** Reduz o ruído de varreduras automatizadas e bots. No Ubuntu moderno com *systemd socket activation*, o `ssh.socket` foi desativado em favor do `ssh.service` tradicional.
2. **Bloqueio de `PermitRootLogin`:** Obriga o administrador a autenticar com usuário nominativo e escalar privilégios via `sudo`, garantindo rastreabilidade e auditoria.
3. **Autenticação Exclusiva por Chaves Assimétricas (`Ed25519`):** `PasswordAuthentication no` elimina ataques de força bruta contra senhas.
4. **Firewall Stateful Zero-Trust (`UFW`):** Política `deny incoming` por padrão, liberando apenas a porta `2222/tcp` com `LIMIT` (bloqueia IPs que tentarem 6 ou mais conexões em 30 segundos).

---

## Passo a Passo de Implementação (Playbook)

### 1. Instalação do OpenSSH e Backup
```bash
sudo apt update && sudo apt install -y openssh-server
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
```

### 2. Cadastro da Chave Pública do Cliente (Windows -> Linux)
```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo "CHAVE_PUBLICA_ED25519_DO_CLIENTE" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### 3. Aplicação do Arquivo de Hardening SSH
```bash
sudo tee /etc/ssh/sshd_config.d/99-hardening.conf > /dev/null << 'CONF'
Port 2222
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
AllowTcpForwarding no
CONF
```

### 4. Desativação do Socket Padrão e Reinício do Serviço
```bash
sudo sshd -t
sudo systemctl disable --now ssh.socket
sudo systemctl enable --now ssh.service
sudo systemctl restart ssh
```

### 5. Configuração e Ativação do Firewall (UFW)
```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw limit 2222/tcp comment 'SSH Custom Port com Rate Limit'
sudo ufw --force enable
```

---

## Comandos de Validação e Auditoria

```bash
# Verifica se apenas a porta 2222 está em escuta
ss -tulnp | grep 2222

# Verifica as políticas e regras ativas do firewall
sudo ufw status verbose
```
