// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import { Script, console } from "forge-std/Script.sol";
import { Lit3EntryNFT } from "../src/Lit3EntryNFT.sol";

/**
 * @title Lit3 Entry NFT Interaction Script
 * @author lokapal.eth
 * @notice Script for interacting with deployed Lit3EntryNFT contracts
 * @dev Use environment variables to specify the action and parameters
 */
contract InteractWithLit3EntryNFT is Script {
    ////////////
    // Errors //
    ////////////
    error InteractWithLit3EntryNFT__InvalidAction();
    error InteractWithLit3EntryNFT__ContractNotFound();

    ///////////////
    // Constants //
    ///////////////
    string constant ACTION_MINT = "mint";
    string constant ACTION_UPDATE_METADATA = "update-metadata";
    string constant ACTION_GET_TOKEN_ID = "get-token-id";
    string constant ACTION_GET_ENTRY_INDEX = "get-entry-index";
    string constant ACTION_GET_TOTAL_MINTED = "get-total-minted";
    string constant ACTION_STATUS = "status";

    function run() public {
        string memory action = vm.envString("ACTION");
        
        address contractAddress = _getContractAddress();
        Lit3EntryNFT nft = Lit3EntryNFT(contractAddress);

        if (_compareStrings(action, ACTION_MINT)) {
            _mintEntry(nft);
        } else if (_compareStrings(action, ACTION_UPDATE_METADATA)) {
            _updateMetadata(nft);
        } else if (_compareStrings(action, ACTION_GET_TOKEN_ID)) {
            _getTokenId(nft);
        } else if (_compareStrings(action, ACTION_GET_ENTRY_INDEX)) {
            _getEntryIndex(nft);
        } else if (_compareStrings(action, ACTION_GET_TOTAL_MINTED)) {
            _getTotalMinted(nft);
        } else if (_compareStrings(action, ACTION_STATUS)) {
            _getStatus(nft);
        } else {
            revert InteractWithLit3EntryNFT__InvalidAction();
        }
    }

    /**
     * @dev Mint a new NFT for an entry
     */
    function _mintEntry(Lit3EntryNFT nft) internal {
        uint256 entryIndex = vm.envUint("ENTRY_INDEX");
        string memory title = vm.envString("TITLE");
        address to = vm.envAddress("RECIPIENT");
        string memory metadataURI = vm.envString("METADATA_URI");

        console.log("=== MINTING NFT ===");
        console.log("Entry Index:", entryIndex);
        console.log("Title:", title);
        console.log("Recipient:", to);
        console.log("Metadata URI:", metadataURI);

        vm.startBroadcast();
        uint256 tokenId = nft.mintEntry(entryIndex, title, to, metadataURI);
        vm.stopBroadcast();

        console.log("NFT minted successfully!");
        console.log("Token ID:", tokenId);
        console.log("Total minted:", nft.getTotalMinted());
    }

    /**
     * @dev Update metadata URI for an NFT
     */
    function _updateMetadata(Lit3EntryNFT nft) internal {
        uint256 tokenId = vm.envUint("TOKEN_ID");
        string memory newMetadataURI = vm.envString("NEW_METADATA_URI");

        console.log("=== UPDATING METADATA ===");
        console.log("Token ID:", tokenId);
        console.log("New Metadata URI:", newMetadataURI);

        vm.startBroadcast();
        nft.updateMetadata(tokenId, newMetadataURI);
        vm.stopBroadcast();

        console.log("Metadata updated successfully!");
    }

    /**
     * @dev Get token ID by entry index
     */
    function _getTokenId(Lit3EntryNFT nft) internal view {
        uint256 entryIndex = vm.envUint("ENTRY_INDEX");

        console.log("=== GET TOKEN ID ===");
        console.log("Entry Index:", entryIndex);

        uint256 tokenId = nft.getTokenIdByEntry(entryIndex);
        console.log("Token ID:", tokenId);
    }

    /**
     * @dev Get entry index by token ID
     */
    function _getEntryIndex(Lit3EntryNFT nft) internal view {
        uint256 tokenId = vm.envUint("TOKEN_ID");

        console.log("=== GET ENTRY INDEX ===");
        console.log("Token ID:", tokenId);

        uint256 entryIndex = nft.getEntryIndexByToken(tokenId);
        console.log("Entry Index:", entryIndex);
    }

    /**
     * @dev Get total number of minted NFTs
     */
    function _getTotalMinted(Lit3EntryNFT nft) internal view {
        console.log("=== TOTAL MINTED ===");
        console.log("Total NFTs minted:", nft.getTotalMinted());
    }

    /**
     * @dev Get contract status and information
     */
    function _getStatus(Lit3EntryNFT nft) internal view {
        console.log("=== LIT3 ENTRY NFT STATUS ===");
        console.log("Contract Address:", address(nft));
        console.log("Curator:", nft.curator());
        console.log("Royalty Recipient:", nft.royaltyRecipient());
        console.log("Royalty Percentage:", nft.royaltyPercentage(), "basis points");
        console.log("Total Minted:", nft.getTotalMinted());
        console.log("Chain ID:", block.chainid);
    }

    /**
     * @dev Get contract address from environment or deployment file
     */
    function _getContractAddress() internal view returns (address) {
        try vm.envAddress("NFT_CONTRACT_ADDRESS") returns (address addr) {
            if (addr != address(0)) {
                return addr;
            }
        } catch {}

        string memory networkName;
        if (block.chainid == 8453) {
            networkName = "base";
        } else if (block.chainid == 84532) {
            networkName = "base-sepolia";
        } else {
            networkName = vm.toString(block.chainid);
        }

        string memory filePath = string.concat("deployments/nft-", networkName, ".json");
        
        try vm.readFile(filePath) returns (string memory file) {
            return vm.parseJsonAddress(file, ".contractAddress");
        } catch {
            revert InteractWithLit3EntryNFT__ContractNotFound();
        }
    }

    /**
     * @dev Compare strings
     */
    function _compareStrings(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(abi.encodePacked(a)) == keccak256(abi.encodePacked(b));
    }
}