# Linux Secure Server & Architecture Lab (Laboratório - Arquitetura de Servidor Linux Seguro)

![Linux](https://shields.io)
![VirtualBox](https://shields.io)
![Nginx](https://shields.io)
![Docker](https://shields.io)
![Security](https://shields.io)

Laboratório prático de Engenharia de Sistemas, Arquitetura de Software e Segurança em Servidores Linux. O objetivo deste projeto é simular, documentar e automatizar o provisionamento de um ambiente de produção resiliente e seguro para hospedagem de APIs, microsserviços e bancos de dados.

---

## Objetivos do Laboratório

- **Hardening de Sistema Operacional:** Redução da superfície de ataque, controle de privilégios e proteção de acesso remoto.
- **Arquitetura de Borda e Rede:** Isolamento de serviços internos, terminação TLS/HTTPS e exposição controlada via Proxy Reverso.
- **Gerenciamento de Processos e Resiliência:** Execução de aplicações como serviços gerenciados (`systemd`) com sandboxing e recuperação automática de falhas.
- **Automação e Auditoria:** Criação de scripts em Shell (`Bash`) para verificação determinística de conformidade e segurança.

---

## Arquitetura Implementada no Ambiente

O diagrama abaixo representa a topologia de rede e as camadas de proteção ativas no servidor, garantindo que apenas a camada de borda (Proxy Reverso) e a porta administrativa restrita (SSH) fiquem expostas externamente:

```mermaid
flowchart LR
    subgraph Host["Host Windows (Cliente / Admin)"]
        Browser["Navegador / API Client"]
        Terminal["Terminal SSH (Chave Ed25519)"]
    end

    subgraph VM["Servidor Linux (Ubuntu 26.04 LTS)"]
        subgraph Firewall["Camada de Borda (UFW Firewall)"]
            P80443["Portas 80 / 443 (HTTP/HTTPS)"]
            P2222["Porta 2222 (SSH + Rate Limit + Fail2Ban)"]
            Block["Demais Portas (DENY INCOMING)"]
        end

        subgraph DMZ["Proxy Reverso & Terminação TLS"]
            Nginx["Nginx (TLS 1.2/1.3 + Security Headers)"]
        end

        subgraph AppLayer["Camada de Aplicação (Loopback 127.0.0.1)"]
            App1["API Systemd (:8081 - user: appservice)"]
            App2["API Container (:8082 - read_only)"]
        end

        subgraph DataLayer["Camada de Dados (Rede Docker Interna)"]
            DB[("PostgreSQL (:5432)")]
            Cache[("Redis Cache (:6379)")]
        end
    end

    Browser -->|HTTPS| P80443
    Terminal -->|SSH Key Only| P2222
    P80443 --> Nginx
    Nginx -->|Proxy Pass| App1
    App2 --> DB
    App2 --> Cache
```

---

## Estrutura do Repositório

```text
linux-secure-server-lab/
├── README.md                                        # Visão geral, topologia e roadmap do laboratório
├── docs/                                            # Playbooks técnicos e registros de decisões (ADRs)
│   ├── 01-hardening-ssh-ufw.md
│   ├── 02-service-isolation-systemd-fail2ban.md
│   ├── 03-reverse-proxy-nginx-tls.md
│   └── 04-container-isolation-and-audit.md
├── configs/                                         # Arquivos reais de configuração sanitizados
│   ├── ssh/
│   │   ├── 99-hardening.conf
│   │   └── sshd-custom.local
│   ├── nginx/
│   │   └── secure-reverse-proxy.conf
│   └── systemd/
│       └── backend-api.service
├── scripts/                                         # Scripts de auditoria e automação
│   └── security-audit.sh
└── docker/                                          # Orquestração de ambientes com redes isoladas
    ├── docker-compose.yml
    └── .env.example
```

---

## Roadmap de Implementação

- [x] **Fase 0: Provisionamento Base**
  - Criação da VM no VirtualBox (4GB RAM, 2 vCPUs, Disco Dinâmico), configuração de rede Bridge e atualização de pacotes.
- [x] **Fase 1: Hardening de Acesso Remoto e Firewall**
  - Configuração do servidor OpenSSH na porta customizada `2222` com autenticação exclusiva por chaves (`Ed25519`).
  - Bloqueio de login direto como `root` (`PermitRootLogin no`) e desativação de senha (`PasswordAuthentication no`).
  - Configuração de Firewall (`UFW`) com política padrão `deny incoming` e rate-limiting na porta SSH.
- [x] **Fase 2: Isolamento de Processos, Menor Privilégio e Fail2Ban**
  - Criação de usuário de sistema sem shell (`/usr/sbin/nologin`) para execução isolada de serviços.
  - Configuração de daemon com `systemd` aplicando sandboxing (`ProtectSystem=strict`, `NoNewPrivileges=true`) e restart automático.
  - Prevenção ativa contra força bruta via `Fail2Ban` monitorando o `systemd` journal.
- [x] **Fase 3: Proxy Reverso e Segurança de Tráfego**
  - Configuração do Nginx como Proxy Reverso ocultando portas internas vinculadas ao loopback (`127.0.0.1`).
  - Implementação de certificados SSL/TLS (`TLSv1.2` / `TLSv1.3`), redirecionamento forçado HTTP para HTTPS e cabeçalhos de segurança HTTP (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`).
- [x] **Fase 4: Isolamento com Contêineres e Auditoria Automatizada**
  - Segregação de redes Docker (`frontend_net` vs `backend_net` com `internal: true`) impedindo exposição externa do PostgreSQL e Redis.
  - Criação de script Bash (`security-audit.sh`) para auditoria determinística de serviços, portas, firewall e permissões.
- [ ] **Fase 5: Deploy de Aplicação Real (Python + SQLite)**
  - Implantação de aplicação Python em produção utilizando WSGI/ASGI, otimização de concorrência SQLite (WAL mode), controle estrito de escrita no sistema de arquivos e rotina automatizada de backup a quente.

---

## Ferramentas e Tecnologias Utilizadas

- **Sistema Operacional:** Ubuntu 26.04 LTS
- **Virtualização:** Oracle VM VirtualBox
- **Segurança & Rede:** OpenSSH, UFW (Uncomplicated Firewall), Fail2Ban, OpenSSL
- **Servidor Web / Proxy:** Nginx
- **Gerenciamento & Monitoramento:** systemd, journalctl, ss
- **Automação & Contêineres:** Bash Scripting, Docker, Docker Compose

---

## Nota de Segurança

Todas as configurações, certificados e endereços IP documentados neste repositório pertencem exclusivamente a um **ambiente de laboratório virtualizado e isolado**. Nenhuma credencial real ou dado sensível é versionado neste projeto.

---

## Autor

**Amadeu Esteves**  
Desenvolvido como parte dos estudos contínuos em **Arquitetura de Software, Sistemas Operacionais e Segurança da Informação**.
