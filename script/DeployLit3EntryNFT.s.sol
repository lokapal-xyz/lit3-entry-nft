// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import { Script, console } from "forge-std/Script.sol";
import { Lit3EntryNFT } from "../src/Lit3EntryNFT.sol";
import { console } from "forge-std/Test.sol";

contract DeployLit3EntryNFT is Script {
    error DeployLit3EntryNFT__InvalidAddresses();
    error DeployLit3EntryNFT__InvalidRoyalty();
    
    function run() public returns (Lit3EntryNFT) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        console.log("1");
        address curator = vm.envAddress("CURATOR_ADDRESS");
        address royaltyRecipient = vm.envOr("ROYALTY_RECIPIENT", curator);
        uint96 royaltyPercentage = uint96(vm.envOr("ROYALTY_PERCENTAGE", uint256(500))); // Default 5%
                console.log("2");
        if (curator == address(0) || royaltyRecipient == address(0)) {
            revert DeployLit3EntryNFT__InvalidAddresses();
        }
        if (royaltyPercentage > 10000) {
            revert DeployLit3EntryNFT__InvalidRoyalty();
        }
                console.log("3");
        vm.startBroadcast(deployerPrivateKey);
                console.log("4");
        Lit3EntryNFT nft = new Lit3EntryNFT(curator, royaltyRecipient, royaltyPercentage);
        
        vm.stopBroadcast();
        
        console.log("=== LIT3 ENTRY NFT DEPLOYMENT ===");
        console.log("Contract deployed to:", address(nft));
        console.log("Deployed by:", msg.sender);
        console.log("Curator:", curator);
        console.log("Royalty Recipient:", royaltyRecipient);
        console.log("Royalty Percentage:", royaltyPercentage, "basis points");
        console.log("Block number:", block.number);
        console.log("Chain ID:", block.chainid);
        console.log("Deployment timestamp:", block.timestamp);
        console.log("=== DEPLOYMENT COMPLETE ===");
        
        return nft;
    }
}