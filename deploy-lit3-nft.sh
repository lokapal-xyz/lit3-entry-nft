#!/bin/bash

# ============================================================================
# deploy-lit3-nft.sh
# Deploy Lit3EntryNFT contract to Base networks
# Usage: ./deploy-lit3-nft.sh <network>
# ============================================================================

set -e

source .env

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

show_usage() {
    echo -e "${BLUE}Deploy Lit3 Entry NFT Script${NC}"
    echo ""
    echo "Usage: $0 <network>"
    echo ""
    echo "Networks:"
    echo "  base-sepolia  : Base Sepolia Testnet"
    echo "  base          : Base Mainnet"
    echo ""
    echo "Examples:"
    echo "  $0 base-sepolia"
    echo "  $0 base"
    echo ""
    exit 1
}

if [ $# -ne 1 ]; then
    echo -e "${RED}Error: Network required${NC}"
    show_usage
fi

NETWORK=$1

case $NETWORK in
    "base-sepolia"|"base")
        ;;
    *)
        echo -e "${RED}Error: Invalid network '$NETWORK'${NC}"
        echo "Supported networks: base-sepolia, base"
        exit 1
        ;;
esac

case $NETWORK in
    "base-sepolia")
        CHAIN_ID=84532
        RPC_URL="base-sepolia"
        NETWORK_NAME="Base Sepolia"
        EXPLORER_URL="https://sepolia.basescan.org"
        ;;
    "base")
        CHAIN_ID=8453
        RPC_URL="base"
        NETWORK_NAME="Base Mainnet"
        EXPLORER_URL="https://basescan.org"
        ;;
esac

echo -e "${BLUE}=== DEPLOYING LIT3 ENTRY NFT TO ${NETWORK_NAME} ===${NC}"

if [ ! -f .env ]; then
    echo -e "${RED}Error: .env file not found${NC}"
    exit 1
fi

if [ -z "$CURATOR_ADDRESS" ]; then
    echo -e "${RED}Error: CURATOR_ADDRESS not set in .env file${NC}"
    exit 1
fi

echo -e "${YELLOW}Network:${NC} ${NETWORK_NAME}"
echo -e "${YELLOW}Chain ID:${NC} ${CHAIN_ID}"
echo -e "${YELLOW}Curator:${NC} ${CURATOR_ADDRESS}"
echo -e "${YELLOW}Royalty Recipient:${NC} ${ROYALTY_RECIPIENT:-$CURATOR_ADDRESS}"
echo -e "${YELLOW}Royalty Percentage:${NC} ${ROYALTY_PERCENTAGE:-500} basis points"
echo ""

mkdir -p deployments

if [ "$NETWORK" = "base" ]; then
    echo -e "${RED}WARNING: You are deploying to BASE MAINNET${NC}"
    echo -e "${RED}This will use real ETH and cost real money!${NC}"
    echo ""
fi

read -p "Continue with deployment? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Deployment cancelled${NC}"
    exit 0
fi

echo -e "${BLUE}Deploying contract...${NC}"

DEPLOY_OUTPUT=$(forge script script/DeployLit3EntryNFT.s.sol:DeployLit3EntryNFT \
    --rpc-url "$RPC_URL" \
    --private-key "$PRIVATE_KEY" \
    --broadcast 2>&1)

echo "$DEPLOY_OUTPUT"

if echo "$DEPLOY_OUTPUT" | grep -q "DEPLOYMENT COMPLETE"; then
    CONTRACT_ADDRESS=$(echo "$DEPLOY_OUTPUT" | grep "Contract deployed to:" | grep -o "0x[a-fA-F0-9]*" | head -1)
    DEPLOYER_ADDRESS=$(echo "$DEPLOY_OUTPUT" | grep "Deployed by" | grep -o "0x[a-fA-F0-9]*" | head -1)
    BLOCK_NUMBER=$(echo "$DEPLOY_OUTPUT" | grep "Block number:" | grep -o "[0-9]*" | head -1)
    TIMESTAMP=$(echo "$DEPLOY_OUTPUT" | grep "Deployment timestamp:" | grep -o "[0-9]*" | head -1)
    
    if [ -z "$CONTRACT_ADDRESS" ]; then
        echo -e "${RED}❌ Failed to extract contract address${NC}"
        exit 1
    fi
    
    cat > "deployments/nft-${NETWORK}.json" << EOF
{
  "contractAddress": "${CONTRACT_ADDRESS}",
  "deployerAddress": "${DEPLOYER_ADDRESS}",
  "blockNumber": ${BLOCK_NUMBER},
  "chainId": ${CHAIN_ID},
  "deploymentTimestamp": ${TIMESTAMP}
}
EOF

    echo ""
    echo -e "${GREEN}✅ Contract deployed successfully!${NC}"
    echo -e "${GREEN}Contract Address: ${CONTRACT_ADDRESS}${NC}"
    echo -e "${GREEN}Deployment file created: deployments/nft-${NETWORK}.json${NC}"
    
    NFT_VAR="NFT_ADDRESS_${NETWORK//-/_}"
    NFT_VAR=$(echo "$NFT_VAR" | tr '[:lower:]' '[:upper:]')

    if grep -q "$NFT_VAR=" .env; then
        sed -i.bak "s/${NFT_VAR}=.*/${NFT_VAR}=${CONTRACT_ADDRESS}/" .env
    else
        echo "${NFT_VAR}=${CONTRACT_ADDRESS}" >> .env
    fi

    if grep -q "NFT_CONTRACT_ADDRESS=" .env; then
        sed -i.bak "s/NFT_CONTRACT_ADDRESS=.*/NFT_CONTRACT_ADDRESS=${CONTRACT_ADDRESS}/" .env
    else
        echo "NFT_CONTRACT_ADDRESS=${CONTRACT_ADDRESS}" >> .env
    fi
    
    echo -e "${GREEN}Updated .env with ${NFT_VAR}=${CONTRACT_ADDRESS}${NC}"
    
    if [ ! -z "$BASESCAN_API_KEY" ] && [ "$BASESCAN_API_KEY" != "your_basescan_api_key_here" ]; then
        echo ""
        echo -e "${BLUE}Verifying contract...${NC}"
        forge verify-contract \
            --chain-id "$CHAIN_ID" \
            --num-of-optimizations 200 \
            --watch \
            --etherscan-api-key "$BASESCAN_API_KEY" \
            --compiler-version v0.8.30+commit.d5aba93b \
            "$CONTRACT_ADDRESS" \
            src/Lit3EntryNFT.sol:Lit3EntryNFT || {
                echo -e "${YELLOW}⚠️  Verification failed, but deployment succeeded${NC}"
            }
    fi
    
    echo ""
    echo -e "${BLUE}View on Explorer: ${EXPLORER_URL}/address/${CONTRACT_ADDRESS}${NC}"
    echo ""
    echo -e "${YELLOW}Next steps:${NC}"
    echo "1. Test: ./mint-entry.sh ${NETWORK} <entry_index> <title> <recipient> <metadata_uri>"
    
else
    echo -e "${RED}❌ Deployment failed${NC}"
    exit 1
fi