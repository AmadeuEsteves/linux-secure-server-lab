# Fase 2: Isolamento de Processos (`systemd`), Menor Privilégio e Fail2Ban

## Decisões de Arquitetura e Segurança (ADRs)

1. **Princípio do Menor Privilégio (`appservice`):** Criação de usuário de sistema sem diretório `/home` e sem shell interativo (`/usr/sbin/nologin`). Caso a aplicação seja comprometida, o atacante não possui acesso administrativo nem shell válido.
2. **Sandboxing via `systemd`:** Uso das diretivas `NoNewPrivileges=true`, `ProtectSystem=strict`, `ProtectHome=true` e `PrivateTmp=true` para restringir o acesso do processo ao sistema de arquivos do host.
3. **Bind Exclusivo em Loopback (`127.0.0.1:8081`):** A aplicação não escuta na interface de rede externa (`0.0.0.0`), forçando todo o tráfego futuro a passar obrigatoriamente pelo Proxy Reverso.
4. **Resiliência Automática:** Configurado `Restart=always` com `RestartSec=5` para auto-recuperação em caso de falha crítica do processo.
5. **Prevenção de Intrusão (`Fail2Ban`):** Monitoramento ativo dos logs do `systemd` para banimento automático (1 hora) de IPs que excederem 3 tentativas falhas na porta SSH `2222`.

## Evidências de Validação

- `systemctl status backend-api.service` confirmando execução isolada (`active (running)`).
- `curl -s http://127.0.0.1:8081` retornando o UID não-privilegiado do usuário `appservice`.
- `ss -tulnp` confirmando bind restrito a `127.0.0.1:8081`.
