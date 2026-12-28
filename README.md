# ️ Linux Secure Server & Architecture Lab

![Linux](https://shields.io)
![VirtualBox](https://shields.io)
![Nginx](https://shields.io)
![Security](https://shields.io)

Laboratório prático de Engenharia de Sistemas, Arquitetura de Software e Segurança em Servidores Linux. O objetivo deste projeto é simular, documentar e automatizar o provisionamento de um ambiente de produção resiliente e seguro para hospedagem de APIs, microsserviços e bancos de dados.

---

##  Objetivos do Laboratório

- **Hardening de Sistema Operacional:** Redução da superfície de ataque, controle de privilégios e proteção de acesso remoto.
- **Arquitetura de Borda e Rede:** Isolamento de serviços internos, terminação TLS/HTTPS e balanceamento de carga via Proxy Reverso.
- **Gerenciamento de Processos e Resiliência:** Execução de aplicações como serviços gerenciados (`systemd`) com recuperação automática de falhas.
- **Automação e Reprodutibilidade:** Criação de scripts em Shell (`Bash`) para provisionamento padronizado e auditoria de segurança.

---

## ️ Arquitetura Alvo do Ambiente

O diagrama abaixo representa a topologia de rede e as camadas de proteção implementadas na máquina virtual, garantindo que apenas a camada de borda (Proxy Reverso) e a porta administrativa restrita (SSH) fiquem expostas:

```mermaid
flowchart LR
    subgraph Host[" Host Windows (Cliente / Admin)"]
        Browser[" Navegador / API Client"]
        Terminal[" Terminal SSH (Chave Assimétrica)"]
    end

    subgraph VM["️ Máquina Virtual Linux (Ubuntu Server/Desktop)"]
        subgraph Firewall[" Camada de Borda (UFW Firewall)"]
            P80443["Portas 80 / 443 (HTTP/HTTPS)"]
            P22["Porta SSH Customizada"]
            Block[" Demais Portas (DENY)"]
        end

        subgraph DMZ[" Proxy Reverso & Terminação TLS"]
            Nginx["Nginx / Caddy"]
        end

        subgraph AppLayer["️ Camada de Aplicação (Rede Interna / Localhost)"]
            App1["API Instance 1 (:8081)"]
            App2["API Instance 2 (:8082)"]
        end

        subgraph DataLayer["️ Camada de Dados (Isolada)"]
            DB[("Banco de Dados (:5432 / :1433)")]
            Cache[("Redis Cache (:6379)")]
        end
    end

    Browser -->|HTTPS| P80443
    Terminal -->|SSH Key Only| P22
    P80443 --> Nginx
    Nginx -->|Load Balancing| App1
    Nginx -->|Load Balancing| App2
    App1 --> DB
    App2 --> DB
    App1 --> Cache
```

---

##  Estrutura do Repositório

```text
linux-secure-server-lab/
├── README.md                  # Visão geral, topologia e roadmap do laboratório
├── docs/                      # Guias técnicos e registros de decisões (ADRs)
│   ├── 01-hardening-ssh.md
│   ├── 02-firewall-ufw.md
│   ├── 03-systemd-services.md
│   └── 04-reverse-proxy-nginx.md
├── configs/                   # Arquivos de configuração sanitizados
│   ├── ssh/sshd_config
│   ├── nginx/reverse-proxy.conf
│   └── systemd/backend-app.service
├── scripts/                   # Scripts de automação e auditoria
│   ├── setup-hardening.sh
│   └── security-audit.sh
└── docker/                    # Orquestração de ambientes isolados
    └── docker-compose.yml
```

---

##  Roadmap de Implementação

- [x] **Fase 0: Provisionamento Base**
  - Criação da VM no VirtualBox (4GB RAM, 2 vCPUs, Disco Dinâmico) e atualização inicial de pacotes.
- [x] **Fase 1: Hardening de Acesso e Rede**
  - Configuração de servidor OpenSSH com autenticação exclusiva por chaves (`Ed25519`).
  - Bloqueio de login direto como `root` (`PermitRootLogin no`).
  - Configuração de Firewall (`UFW`) com política padrão `deny incoming`.
  - Proteção contra força bruta com `Fail2Ban`.
- [x] **Fase 2: Gerenciamento de Serviços e Privilégios**
  - Criação de usuários de sistema sem shell (`/usr/sbin/nologin`) para execução das aplicações.
  - Configuração de daemons com `systemd` (restart automático, limites de recursos e logs via `journalctl`).
- [x] **Fase 3: Proxy Reverso e Segurança de Tráfego**
  - Configuração do Nginx como Proxy Reverso ocultando as portas internas das aplicações.
  - Implementação de certificados SSL/TLS e cabeçalhos de segurança HTTP (HSTS, X-Frame-Options).
  - Simulação de *Load Balancing* entre múltiplas instâncias.
- [x] **Fase 4: Isolamento com Contêineres e Automação**
  - Segregação de redes Docker (`frontend` vs `backend`) impedindo acesso externo ao banco de dados.
  - Consolidação dos comandos em scripts Bash idempotentes.

---

## ️ Ferramentas e Tecnologias Utilizadas

- **Sistema Operacional:** Ubuntu 26.04 LTS
- **Virtualização:** Oracle VM VirtualBox
- **Segurança & Rede:** OpenSSH, UFW (Uncomplicated Firewall), Fail2Ban, OpenSSL
- **Servidor Web / Proxy:** Nginx
- **Gerenciamento & Monitoramento:** systemd, journalctl, htop, ss, tcpdump
- **Automação & Contêineres:** Bash Scripting, Docker, Docker Compose

---

## ️ Nota de Segurança

Todas as configurações, chaves e endereços IP documentados neste repositório pertencem exclusivamente a um **ambiente de laboratório virtualizado e isolado**. Nenhuma credencial real ou dado sensível é versionado neste projeto.

---

## Autor
Amadeu Esteves
Desenvolvido como parte dos estudos contínuos em **Arquitetura de Software, Sistemas Operacionais e Segurança da Informação**.
