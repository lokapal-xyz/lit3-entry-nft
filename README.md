# Lit3 Entry NFT

![Chapter NFT](Introduction.gif)

## Overview

Lit3 Entry NFT is an ERC-721 smart contract that transforms entries from the Lit3 Ledger into collectible digital assets. Each NFT ties to a unique entry (by title), with all future versions of that entry sharing the same NFT token.

This guide walks you through deploying the contract, minting NFTs, and updating metadata.

---

## Project Structure

```
├── src/
│   └── Lit3Ledger.sol              # Main contract
├── script/
│   ├── DeployLit3Ledger.s.sol      # Deployment script
│   └── InteractWithLit3.s.sol       # Interaction script for queries/archiving
├── test/
│   └── Lit3LedgerTest.t.sol         # Comprehensive test suite
├── scripts/
│   └── normalize-and-hash.js        # Text normalization & SHA-256 hashing utility
├── .env.example                     # Environment variables template
├── deploy-lit3ledger.sh             # Multi-network deployment script
├── archive-entry.sh                 # Archive new entries with optional hashing
├── archive-updated-entry.sh         # Update previous entries
├── update-curator-note.sh           # Update curator note
├── query-lit3.sh                    # Query existing entries
├── setup-lit3-subgraph.sh           # Subgraph setup script
├── foundry.toml                     # Foundry settings
└── README.md                        # This file
```

---

## Quick Start

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [OpenZeppelin](https://github.com/OpenZeppelin/openzeppelin-contracts)
- Base Sepolia ETH ([faucet](https://faucet.quicknode.com/base))
- BaseScan API key ([sign up](https://etherscan.io/apis?id=8453))


- Deployed Lit3 Ledger contract on Base (Sepolia or Mainnet)
- Entries archived in Lit3 Ledger that you want to mint as NFTs
- Metadata JSON files uploaded to IPFS (or accessible via HTTP URI)
- .env file with required environment variables

---

### Installation

1. **Clone the repository:**
```bash
git clone https://github.com/lokapal-xyz/lit3-entry-nft
cd lit3-entry-nft
```

2. **Install Foundry dependencies:**
```bash
forge install foundry-rs/forge-std --no-commit && forge install openzeppelin/openzeppelin-contracts --no-commit
```

3. **Create environment file:**
```bash
cp .env.example .env
```

4. **Run tests:**
```bash
forge test
```

---

## Environment Setup

Add these variables to your `.env` file:

```bash
# Addresses
CURATOR_ADDRESS=    # Who can mint NFTs
ROYALTY_RECIPIENT=  # Who receives royalties (optional, defaults to CURATOR)

# Royalty percentage in basis points (e.g., 500 = 5%)
ROYALTY_PERCENTAGE=500

# After deployment, these will be auto-populated:
NFT_ADDRESS_BASE_SEPOLIA=
NFT_ADDRESS_BASE=
NFT_CONTRACT_ADDRESS=

# RPC URLs (optional - uses public endpoints by default)
BASE_SEPOLIA_RPC_URL=https://sepolia.base.org
BASE_RPC_URL=https://mainnet.base.org

# Base Configuration
PRIVATE_KEY=        # Your deployment private key
BASESCAN_API_KEY=   # Your Basescan API key
```

---

## Step 1: Deploy the NFT Contract

Make scripts executable:

```bash
chmod +x deploy-lit3-nft.sh mint-entry.sh update-nft-metadata.sh
```

Deploy to Base Sepolia (testnet) first:

```bash
./deploy-lit3-nft.sh base-sepolia
```

Or deploy to Base Mainnet (uses real ETH):

```bash
./deploy-lit3-nft.sh base
```

The script will:
- Deploy the contract
- Verify the contract on BaseScan
- Create `deployments/nft-<network>.json`
- Auto-populate your `.env` file with the contract address

---

## Step 2: Prepare Metadata JSON

Before minting, create a JSON metadata file for each NFT. Upload it to IPFS using a service like:
- [Pinata](https://pinata.cloud/)
- [NFT.storage](https://nft.storage/)
- [Lighthouse](https://www.lighthouse.storage/)

**Example metadata JSON:**

```json
{
  "name": "Chapter One - Collector's Edition",
  "description": "A collectible entry from the Lit3 Archive. An original literary work preserved as an NFT.",
  "image": "ipfs://QmXxxx...",
  "attributes": [
    {
      "trait_type": "Entry Index",
      "value": "0"
    },
    {
      "trait_type": "Author",
      "value": "Author Name"
    },
    {
      "trait_type": "Project",
      "value": "Lit3"
    },
    {
      "trait_type": "Title",
      "value": "Chapter One"
    },
    {
      "trait_type": "Work Type",
      "value": "Poetry"
    },
    {
      "trait_type": "Genre",
      "value": "Fantasy"
    },
    {
      "trait_type": "Content Hash",
      "value": "0x1234567890abcdef..."
    },
    {
      "trait_type": "Creation Date",
      "value": "2025-10-13"
    }
  ]
}
```

**Important:** The `image` field should be an IPFS hash (`ipfs://...`) pointing to the actual image file, not an HTTP URL.

---

## Step 3: Mint an NFT

Once you have a metadata URI, mint the NFT:

```bash
./mint-entry.sh base-sepolia 0 "Chapter One" 0xRecipientAddress ipfs://QmMetadataHash
```

**Parameters:**
- `base-sepolia` - Network (base-sepolia or base)
- `0` - Entry index in Lit3 Ledger (must be the Version 1 entry)
- `"Chapter One"` - Title of the entry
- `0xRecipientAddress` - Ethereum address to receive the NFT
- `ipfs://QmMetadataHash` - URI to your JSON metadata

**Example:**

```bash
./mint-entry.sh base-sepolia 0 "Chapter One" 0x1234567890abcdef1234567890abcdef12345678 ipfs://QmXxxx...
```

The script will:
- Validate inputs
- Confirm minting parameters
- Execute the mint transaction
- Display the transaction link on BaseScan

---

## Step 4: Update Metadata (Optional)

If you need to update the metadata for an NFT (e.g., new image, additional attributes), upload new metadata to IPFS and update:

```bash
./update-nft-metadata.sh base-sepolia 1 ipfs://QmNewMetadataHash
```

**Parameters:**
- `base-sepolia` - Network
- `0` - Token ID of the NFT
- `ipfs://QmNewMetadataHash` - New metadata URI

**Note:** This only updates the metadata URI. The NFT still ties to the same entry index and version chain.

---

## Royalties

Royalties follow the EIP-2981 standard, meaning compatible marketplaces (OpenSea, Blur, etc.) will automatically pay royalties when NFTs are resold.

**Royalty details:**
- Percentage: Set during deployment (default 5% = 500 basis points)
- Recipient: Set during deployment (can be different from curator)
- Update royalties: Only contract owner can change

**Note:** Royalties are enforced by marketplaces, not on-chain. Only compatible platforms will respect them.

---

## Key Design Details

### One NFT Per Unique Title

- Each entry title can only have one associated NFT
- All versions of the same title share the same NFT token ID
- Minting a second NFT for the same title will revert
- NFT ties to the original entry index (version 1)

### Metadata Structure

- Metadata JSON lives on IPFS, not on-chain
- `tokenURI()` returns the IPFS metadata URI
- Image URI lives inside the JSON metadata
- On-chain storage only stores the metadata URI reference

### Updating vs. Re-minting

- Use `updateMetadata()` to change the metadata URI for an existing NFT
- Do NOT try to mint a second NFT for the same entry—it will revert
- When you update an entry in Lit3 Ledger, consider updating the NFT metadata to reflect the new version

---

## Troubleshooting

**"Entry already minted" error**
- You're trying to mint an NFT for an entry that already has one
- To update the NFT, use `update-nft-metadata.sh` instead

**"Invalid recipient address" error**
- The recipient address is not a valid Ethereum address (0x + 40 hex characters)
- Double-check the address format

**"Insufficient permissions" error**
- Only the curator can mint NFTs
- Use an account with the curator role

**NFT not showing in wallet**
- Wait a few minutes for blockchain confirmation
- Verify the token ID on BaseScan
- Some wallets require adding the contract manually

---

## Resources

- **Contract Source:** `src/Lit3EntryNFT.sol`
- **Deployment Script:** `script/DeployLit3EntryNFT.s.sol`
- **Interaction Script:** `script/InteractWithLit3EntryNFT.s.sol`
- **IPFS Services:** Pinata, NFT.storage, Lighthouse
- **ERC-721 Standard:** [EIP-721](https://eips.ethereum.org/EIPS/eip-721)
- **EIP-2981 Royalties:** [EIP-2981](https://eips.ethereum.org/EIPS/eip-2981)
- **Base Sepolia Explorer:** https://sepolia.basescan.org
- **Base Mainnet Explorer:** https://basescan.org

---

## Security Disclaimer

This contract has **not been formally audited** by a third-party security firm. While the code has been thoroughly tested on Sepolia testnet and reviewed for common vulnerabilities, it may still contain bugs or security issues.

**Use at your own risk.** If you intend to deploy this contract with real assets or significant value:

- Consider getting a formal security audit from a reputable firm
- Deploy on testnet first and thoroughly test with your use case
- Have the contract reviewed by experienced Solidity developers
- Use conservative assumptions about potential vulnerabilities
- Consider implementing gradual rollout and monitoring strategies

The authors and contributors are not responsible for any losses or damages resulting from the use of this code.

---

Built with Foundry by lokapal.eth