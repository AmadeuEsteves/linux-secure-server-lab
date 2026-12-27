# Fase 1: Hardening de Acesso Remoto (SSH) e Firewall (UFW)

## Decisões de Arquitetura e Segurança (ADRs)

1. **Alteração da Porta Padrão (`22` -> `2222`):** Reduz o ruído de varreduras automatizadas e bots. No Ubuntu com *systemd socket activation*, o `ssh.socket` foi desativado em favor do `ssh.service`.
2. **Bloqueio de `PermitRootLogin`:** Obriga o administrador a autenticar com usuário nominativo e escalar privilégios via `sudo`, garantindo rastreabilidade.
3. **Autenticação Exclusiva por Chaves (`Ed25519`):** `PasswordAuthentication no` elimina ataques de força bruta contra senhas.
4. **Firewall Stateful Zero-Trust (`UFW`):** Política `deny incoming` por padrão, liberando apenas a porta `2222/tcp` com `LIMIT` (bloqueia IPs que tentarem 6 ou mais conexões em 30 segundos).

## Evidências de Validação

- **Auditoria de Sockets (`ss -tulnp`):** Apenas `0.0.0.0:2222` e `[::]:2222` em estado `LISTEN`.
- **Estado do Firewall (`ufw status verbose`):** `Status: active`, política `deny (entrada)` e `2222/tcp LIMIT IN`.
- **Acesso Remoto:** Validado via cliente OpenSSH no Windows usando chave `Ed25519`.
