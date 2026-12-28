# Fase 4: Isolamento de Redes com Docker e Auditoria Automatizada

## Objetivo
Orquestrar uma arquitetura multicamada em contêineres (API, Banco de Dados Relacional e Cache) aplicando segregação estrita de rede e implementar um script automatizado de auditoria de conformidade.

---

## Decisões de Arquitetura e Segurança (ADRs)

1. **Segregação de Redes (`frontend_net` vs `backend_net`):** A rede `backend_net` utiliza a diretiva `internal: true`, removendo qualquer rota de saída para a internet e impedindo que o PostgreSQL e o Redis sejam acessados fora da comunicação interna com a API.
2. **Ausência de Portas Publicadas para Dados:** Os serviços `db` (5432) e `cache` (6379) não declaram mapeamento `ports` no host, eliminando a exposição direta na interface externa.
3. **Hardening de Contêiner da API:**
   - Execução com usuário não-privilegiado (`user: "1000:1000"`).
   - Sistema de arquivos raiz somente leitura (`read_only: true`).
   - Bloqueio de escalonamento de privilégios (`no-new-privileges:true`).
   - Bind restrito a loopback (`127.0.0.1:8082`).
4. **Auditoria Contínua via Shell Script:** Criação de `scripts/security-audit.sh` para verificar de forma determinística o estado dos daemons, regras do UFW, diretivas SSH, sockets abertos e status do Fail2Ban.

---

## Passo a Passo de Implementação (Playbook)

### 1. Instalação do Docker Engine e Docker Compose v2
```bash
sudo apt update && sudo apt install -y docker.io docker-compose-v2
sudo systemctl enable --now docker
sudo usermod -aG docker \$USER
```

### 2. Provisionamento da Pilha Segregada
```bash
cd ~/projetos/linux-secure-server-lab/docker
cp .env.example .env
docker compose up -d
```

### 3. Execução do Script de Auditoria
```bash
cd ~/projetos/linux-secure-server-lab
chmod +x scripts/security-audit.sh
./scripts/security-audit.sh
```

---

## Comandos de Validação e Auditoria

```bash
# Verifica o status dos contêineres em execução
docker compose -f docker/docker-compose.yml ps

# Confirma que apenas a porta 8082 (loopback) está vinculada no host
ss -tulnp | grep -E "8082|5432|6379"

# Inspeciona a propriedade internal: true da rede de dados
docker network inspect docker_backend_net | grep Internal
```
