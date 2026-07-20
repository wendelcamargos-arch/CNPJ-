#!/bin/bash

# ================================================
# CLONE E SINCRONIZAÇÃO COMPLETA
# Com suporte a repositórios privados
# Tenta: Token → SSH → HTTPS
# ================================================

set -e

GITHUB_USER="wendelcamargos-arch"
BASE_DIR="$HOME/github-repos"
GITHUB_TOKEN="${GITHUB_TOKEN:-}"

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 CLONE E SINCRONIZAÇÃO COMPLETA${NC}"
echo "════════════════════════════════════════"
echo -e "Usuário: ${BLUE}$GITHUB_USER${NC}"
echo -e "Diretório: ${BLUE}$BASE_DIR${NC}"
echo -e "Data: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# ===== FUNÇÃO: Tentar clonar com fallback =====
clonar_repo() {
    local nome=$1
    local privado=$2
    local caminho="$BASE_DIR/$nome"
    
    if [[ -d "$caminho/.git" ]]; then
        echo -e "${GREEN}✓${NC} $nome já clonado"
        return 0
    fi
    
    echo -e "${BLUE}⬇️${NC} Clonando $nome..."
    
    # Se for privado, tentar token e SSH
    if [[ "$privado" == "true" ]]; then
        
        # Tentar com Token
        if [[ -n "$GITHUB_TOKEN" ]]; then
            echo -e "  ${YELLOW}→${NC} Tentando com GitHub Token..."
            if git clone "https://$GITHUB_TOKEN@github.com/$GITHUB_USER/$nome.git" "$caminho" 2>/dev/null; then
                echo -e "  ${GREEN}✅ Sucesso com Token!${NC}"
                return 0
            fi
        fi
        
        # Tentar com SSH
        echo -e "  ${YELLOW}→${NC} Tentando com SSH..."
        if git clone "git@github.com:$GITHUB_USER/$nome.git" "$caminho" 2>/dev/null; then
            echo -e "  ${GREEN}✅ Sucesso com SSH!${NC}"
            return 0
        fi
        
        # Falhou
        echo -e "  ${RED}❌ Falha com Token e SSH${NC}"
        echo -e "  ${YELLOW}Ações:${NC}"
        echo "     1. Gere um token: https://github.com/settings/tokens/new"
        echo "     2. Export: export GITHUB_TOKEN='seu_token'"
        echo "     OU"
        echo "     1. Configure SSH: https://github.com/settings/keys"
        echo "     2. Execute: ssh-keygen -t ed25519"
        return 1
    else
        # Público - HTTPS simples
        if git clone "https://github.com/$GITHUB_USER/$nome.git" "$caminho" 2>/dev/null; then
            echo -e "  ${GREEN}✅ Clonado com sucesso!${NC}"
            return 0
        else
            echo -e "  ${RED}❌ Falha ao clonar${NC}"
            return 1
        fi
    fi
}

# ===== FUNÇÃO: Configurar submodules =====
configurar_submodules() {
    local repo=$1
    local repo_path="$BASE_DIR/$repo"
    
    if [[ ! -d "$repo_path/.git" ]]; then
        echo -e "${YELLOW}⏭️${NC} Pulando $repo (não clonado)"
        return 1
    fi
    
    echo -e "${BLUE}🔗${NC} Configurando submodules em $repo"
    cd "$repo_path"
    
    # Adicionar cada outro repo como submodule
    for outro in CNPJ- JARVIS Consulta-Cnpj-Abertos; do
        [[ "$outro" == "$repo" ]] && continue
        
        # Verificar se já existe
        if git config --file .gitmodules --get "submodule.${outro,,}.path" >/dev/null 2>&1; then
            echo -e "  ${GREEN}✓${NC} $outro já configurado"
        else
            echo -e "  ${YELLOW}→${NC} Adicionando $outro..."
            
            # Escolher URL baseado no tipo de repo
            if [[ "$outro" == "JARVIS" ]]; then
                # Para JARVIS, tentar SSH primeiro (melhor para privados)
                if git submodule add "git@github.com:$GITHUB_USER/$outro.git" "${outro,,}" 2>/dev/null; then
                    echo -e "    ${GREEN}✅ Adicionado (SSH)${NC}"
                elif [[ -n "$GITHUB_TOKEN" ]]; then
                    git submodule add "https://$GITHUB_TOKEN@github.com/$GITHUB_USER/$outro.git" "${outro,,}" 2>/dev/null && echo -e "    ${GREEN}✅ Adicionado (Token)${NC}" || echo -e "    ${YELLOW}⚠️${NC} Não foi possível adicionar"
                else
                    echo -e "    ${YELLOW}⚠️${NC} Não foi possível adicionar (configure Token ou SSH)"
                fi
            else
                # Para públicos, HTTPS é suficiente
                git submodule add "https://github.com/$GITHUB_USER/$outro.git" "${outro,,}" 2>/dev/null && echo -e "    ${GREEN}✅ Adicionado${NC}" || echo -e "    ${YELLOW}⚠️${NC} Já existe"
            fi
        fi
    done
    
    echo -e "  ${BLUE}🔄${NC} Atualizando submodules..."
    git submodule update --init --recursive --remote 2>/dev/null || true
    
    echo -e "  ${BLUE}💾${NC} Fazendo commit..."
    git add .gitmodules "${otro,,}" 2>/dev/null || true
    git commit -m "chore: configure submodules" 2>/dev/null || echo -e "    ${YELLOW}ℹ️${NC} Sem mudanças"
    
    echo -e "  ${BLUE}⬆️${NC} Fazendo push..."
    git push origin main 2>/dev/null || echo -e "    ${YELLOW}⚠️${NC} Push falhou (pode não ter permissão)"
    
    echo -e "  ${GREEN}✅ $repo sincronizado!${NC}"
    echo ""
}

# ===== PASSO 1: Criar diretório =====
echo -e "${BLUE}PASSO 1: Preparar diretório${NC}"
echo "─────────────────────────────────────"
mkdir -p "$BASE_DIR"
cd "$BASE_DIR"
echo -e "${GREEN}✅${NC} Diretório pronto"
echo ""

# ===== PASSO 2: Clonar repositórios =====
echo -e "${BLUE}PASSO 2: Clonar repositórios${NC}"
echo "─────────────────────────────────────"
clonar_repo "CNPJ-" "false"
clonar_repo "JARVIS" "true"
clonar_repo "Consulta-Cnpj-Abertos" "false"
echo ""

# ===== PASSO 3: Configurar submodules =====
echo -e "${BLUE}PASSO 3: Configurar submodules${NC}"
echo "─────────────────────────────────────"
configurar_submodules "CNPJ-"
configurar_submodules "JARVIS"
configurar_submodules "Consulta-Cnpj-Abertos"

# ===== VERIFICAÇÃO FINAL =====
echo -e "${BLUE}VERIFICAÇÃO FINAL${NC}"
echo "════════════════════════════════════════"
echo ""

echo -e "${BLUE}📂 Estrutura:${NC}"
cd "$BASE_DIR"
for repo in CNPJ- JARVIS Consulta-Cnpj-Abertos; do
    if [[ -d "$repo/.git" ]]; then
        echo -e "  ${GREEN}✅${NC} $repo"
    else
        echo -e "  ${RED}❌${NC} $repo"
    fi
done
echo ""

echo -e "${BLUE}📋 Submodules:${NC}"
for repo in CNPJ- JARVIS Consulta-Cnpj-Abertos; do
    if [[ -f "$repo/.gitmodules" ]]; then
        echo -e "  ${GREEN}✅${NC} $repo/.gitmodules"
    else
        echo -e "  ${YELLOW}⚠️${NC} $repo/.gitmodules (não encontrado)"
    fi
done
echo ""

echo "════════════════════════════════════════"
echo -e "${GREEN}✅ PROCESSO CONCLUÍDO!${NC}"
echo ""

echo -e "${BLUE}📍 Repositórios em:${NC}"
echo "   $BASE_DIR/CNPJ-"
echo "   $BASE_DIR/JARVIS"
echo "   $BASE_DIR/Consulta-Cnpj-Abertos"
echo ""

echo -e "${BLUE}🔗 Usar submodules:${NC}"
echo ""
echo "   # Em CNPJ-:"
echo "   from jarvis.seu_modulo import funcao"
echo "   from consulta_cnpj_abertos.seu_modulo import funcao"
echo ""
echo "   # Em JARVIS:"
echo "   from cnpj_.seu_modulo import funcao"
echo "   from consulta_cnpj_abertos.seu_modulo import funcao"
echo ""

echo -e "${BLUE}📝 Comandos úteis:${NC}"
echo "   # Ver status:"
echo "   cd $BASE_DIR/CNPJ- && git submodule status"
echo ""
echo "   # Atualizar:"
echo "   cd $BASE_DIR/CNPJ- && git submodule update --recursive --remote"
echo ""

echo -e "${BLUE}🔐 Para JARVIS (privado):${NC}"
if [[ -z "$GITHUB_TOKEN" ]]; then
    echo -e "  ${YELLOW}⚠️${NC} Token não configurado"
    echo "   Option 1 - Token:"
    echo "     1. Gere: https://github.com/settings/tokens/new"
    echo "     2. Export: export GITHUB_TOKEN='seu_token'"
    echo "     3. Re-execute este script"
    echo ""
    echo "   Option 2 - SSH:"
    echo "     1. Gere: ssh-keygen -t ed25519"
    echo "     2. Adicione: https://github.com/settings/keys"
    echo "     3. Re-execute este script"
else
    echo -e "  ${GREEN}✅${NC} GitHub Token configurado"
fi
echo ""

echo "════════════════════════════════════════"
