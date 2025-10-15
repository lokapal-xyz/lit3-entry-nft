# ============================================================================
# mint-entry.sh
# Mint an NFT for a Lit3 Ledger entry
# Usage: ./mint-entry.sh <network> <entry_index> <title> <recipient> <metadata_uri>
# ============================================================================

set -e

source .env

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

show_usage() {
    echo -e "${BLUE}Mint Entry NFT Script${NC}"
    echo ""
    echo "Usage: $0 <network> <entry_index> <title> <recipient> <metadata_uri>"
    echo ""
    echo "Arguments:"
    echo "  network       : base-sepolia or base"
    echo "  entry_index   : Index of entry in Lit3Ledger"
    echo "  title         : Title of the entry"
    echo "  recipient     : Ethereum address to receive NFT"
    echo "  metadata_uri  : IPFS or HTTP URI to JSON metadata"
    echo ""
    echo "Examples:"
    echo "  $0 base-sepolia 0 \"Chapter One\" 0x1234...abcd ipfs://QmXxxx..."
    echo ""
    exit 1
}

if [ $# -lt 5 ]; then
    echo -e "${RED}Error: Insufficient arguments${NC}"
    show_usage
fi

NETWORK=$1
ENTRY_INDEX=$2
TITLE=$3
RECIPIENT=$4
METADATA_URI=$5

case $NETWORK in
    "base-sepolia"|"base")
        ;;
    *)
        echo -e "${RED}Error: Invalid network '$NETWORK'${NC}"
        exit 1
        ;;
esac

case $NETWORK in
    "base-sepolia")
        RPC_URL="base-sepolia"
        EXPLORER_URL="https://sepolia.basescan.org"
        ;;
    "base")
        RPC_URL="base"
        EXPLORER_URL="https://basescan.org"
        ;;
esac

if ! [[ "$ENTRY_INDEX" =~ ^[0-9]+$ ]]; then
    echo -e "${RED}Error: entry_index must be a number${NC}"
    exit 1
fi

if ! [[ "$RECIPIENT" =~ ^0x[a-fA-F0-9]{40}$ ]]; then
    echo -e "${RED}Error: Invalid recipient address${NC}"
    exit 1
fi

echo -e "${BLUE}=== MINTING NFT ===${NC}"
echo -e "${YELLOW}Network:${NC} $NETWORK"
echo -e "${YELLOW}Entry Index:${NC} $ENTRY_INDEX"
echo -e "${YELLOW}Title:${NC} $TITLE"
echo -e "${YELLOW}Recipient:${NC} $RECIPIENT"
echo -e "${YELLOW}Metadata URI:${NC} $METADATA_URI"
echo ""

read -p "Continue with minting? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Minting cancelled${NC}"
    exit 0
fi

export ACTION="mint"
export ENTRY_INDEX="$ENTRY_INDEX"
export TITLE="$TITLE"
export RECIPIENT="$RECIPIENT"
export METADATA_URI="$METADATA_URI"

echo -e "${BLUE}Executing mint transaction...${NC}"

forge script script/InteractWithLit3EntryNFT.s.sol:InteractWithLit3EntryNFT \
    --rpc-url "$RPC_URL" \
    --private-key "$PRIVATE_KEY" \
    --broadcast

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ NFT minted successfully!${NC}"
    echo ""
    echo -e "${BLUE}You can verify the transaction on: ${EXPLORER_URL}${NC}"
else
    echo -e "${RED}❌ Mint operation failed${NC}"
    exit 1
fi