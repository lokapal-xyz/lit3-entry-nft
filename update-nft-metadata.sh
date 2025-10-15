# ============================================================================
# update-nft-metadata.sh
# Update metadata URI for an NFT
# Usage: ./update-nft-metadata.sh <network> <token_id> <new_metadata_uri>
# ============================================================================

set -e

source .env

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

show_usage() {
    echo -e "${BLUE}Update NFT Metadata Script${NC}"
    echo ""
    echo "Usage: $0 <network> <token_id> <new_metadata_uri>"
    echo ""
    echo "Arguments:"
    echo "  network            : base-sepolia or base"
    echo "  token_id           : Token ID of NFT to update"
    echo "  new_metadata_uri   : New IPFS or HTTP URI to JSON metadata"
    echo ""
    echo "Examples:"
    echo "  $0 base-sepolia 0 ipfs://QmYyyy..."
    echo ""
    exit 1
}

if [ $# -lt 3 ]; then
    echo -e "${RED}Error: Insufficient arguments${NC}"
    show_usage
fi

NETWORK=$1
TOKEN_ID=$2
NEW_METADATA_URI=$3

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

if ! [[ "$TOKEN_ID" =~ ^[0-9]+$ ]]; then
    echo -e "${RED}Error: token_id must be a number${NC}"
    exit 1
fi

echo -e "${BLUE}=== UPDATING NFT METADATA ===${NC}"
echo -e "${YELLOW}Network:${NC} $NETWORK"
echo -e "${YELLOW}Token ID:${NC} $TOKEN_ID"
echo -e "${YELLOW}New Metadata URI:${NC} $NEW_METADATA_URI"
echo ""

read -p "Continue with update? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Update cancelled${NC}"
    exit 0
fi

export ACTION="update-metadata"
export TOKEN_ID="$TOKEN_ID"
export NEW_METADATA_URI="$NEW_METADATA_URI"

echo -e "${BLUE}Executing metadata update transaction...${NC}"

forge script script/InteractWithLit3EntryNFT.s.sol:InteractWithLit3EntryNFT \
    --rpc-url "$RPC_URL" \
    --private-key "$PRIVATE_KEY" \
    --broadcast

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Metadata updated successfully!${NC}"
    echo ""
    echo -e "${BLUE}You can verify the transaction on: ${EXPLORER_URL}${NC}"
else
    echo -e "${RED}❌ Update operation failed${NC}"
    exit 1
fi