#!/usr/bin/env bash
set -euo pipefail

echo "============================================================"
echo " AUDITORIA DE SEGURANCA E ARQUITETURA - SERVIDOR LINUX"
echo " Data: $(date '+%Y-%m-%d %H:%M:%S') | Host: $(hostname)"
echo "============================================================"

echo -e "\n[1] Status dos Servicos Criticos:"
for svc in ssh ufw fail2ban backend-api nginx docker; do
    status=$(systemctl is-active "$svc" 2>/dev/null || true)
    printf "  - %-15s : %s\n" "$svc" "$status"
done

echo -e "\n[2] Verificacao de Hardening SSH:"
grep -E "^(Port|PermitRootLogin|PasswordAuthentication|PubkeyAuthentication)" /etc/ssh/sshd_config.d/99-hardening.conf 2>/dev/null || echo "  Arquivo 99-hardening.conf nao encontrado"

echo -e "\n[3] Politicas e Regras Ativas do Firewall (UFW):"
sudo ufw status | grep -E "Status:|2222|80|443"

echo -e "\n[4] Portas TCP/UDP em Escuta (Auditoria de Exposicao):"
ss -tulnp | awk 'NR==1 || /LISTEN/'

echo -e "\n[5] Status de Protecao Contra Intrusao (Fail2Ban):"
sudo fail2ban-client status sshd | grep -E "Currently failed|Total failed|Currently banned"

echo -e "\n[6] Permissoes de Chaves Privadas TLS:"
ls -la /etc/nginx/ssl/lab-selfsigned.key 2>/dev/null || echo "  Certificado TLS nao encontrado"

echo -e "\n============================================================"
echo " AUDITORIA CONCLUIDA"
echo "============================================================"
