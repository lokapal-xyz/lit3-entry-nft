// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {Lit3EntryNFT} from "../src/Lit3EntryNFT.sol";

contract Lit3EntryNFTTest is Test {
    Lit3EntryNFT nft;
    address curator;
    address royaltyRecipient;
    address owner;
    address user1;
    address user2;

    uint96 constant DEFAULT_ROYALTY = 500; // 5%
    string constant ENTRY_TITLE = "My First Entry";
    string constant METADATA_URI = "ipfs://QmExample123";
    uint256 constant ENTRY_INDEX = 1;

    event EntryMinted(
        uint256 indexed tokenId,
        uint256 indexed entryIndex,
        string title,
        string metadataURI,
        address indexed to
    );

    event EntryMetadataUpdated(
        uint256 indexed tokenId,
        string newMetadataURI
    );

    event RoyaltyUpdated(
        address indexed newRecipient,
        uint96 newPercentage
    );

    event CuratorTransferInitiated(
        address indexed currentCurator,
        address indexed pendingCurator
    );

    event CuratorTransferred(
        address indexed previousCurator,
        address indexed newCurator
    );

    event CuratorTransferCancelled(address indexed curator);

    function setUp() public {
        owner = address(this);
        curator = makeAddr("curator");
        royaltyRecipient = makeAddr("royaltyRecipient");
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");

        nft = new Lit3EntryNFT(curator, royaltyRecipient, DEFAULT_ROYALTY);
    }

    // =====================
    // Constructor Tests
    // =====================

    function test_ConstructorInitializesCorrectly() public view {
        assertEq(nft.curator(), curator);
        assertEq(nft.pendingCurator(), address(0));
        assertEq(nft.royaltyRecipient(), royaltyRecipient);
        assertEq(nft.royaltyPercentage(), DEFAULT_ROYALTY);
        assertEq(nft.getTotalMinted(), 0);
    }

    function test_ConstructorRevertsWithZeroCurator() public {
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__ZeroAddress.selector);
        new Lit3EntryNFT(address(0), royaltyRecipient, DEFAULT_ROYALTY);
    }

    function test_ConstructorRevertsWithZeroRoyaltyRecipient() public {
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__ZeroAddress.selector);
        new Lit3EntryNFT(curator, address(0), DEFAULT_ROYALTY);
    }

    function test_ConstructorRevertsWithInvalidRoyalty() public {
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__InvalidRoyaltyPercentage.selector);
        new Lit3EntryNFT(curator, royaltyRecipient, 10001);
    }

    // =====================
    // Mint Tests
    // =====================

    function test_MintEntrySuccessfully() public {
        vm.prank(curator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        assertEq(tokenId, 1);
        assertEq(nft.balanceOf(user1), 1);
        assertEq(nft.ownerOf(tokenId), user1);
        assertEq(nft.getTotalMinted(), 1);
    }

    function test_MintEntryCreatesCorrectMappings() public {
        vm.prank(curator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        assertEq(nft.getTokenIdByEntry(ENTRY_INDEX), tokenId);
        assertEq(nft.getEntryIndexByToken(tokenId), ENTRY_INDEX);
        assertEq(nft.getEntryTitle(tokenId), ENTRY_TITLE);
    }

    function test_MintEntryEmitsCorrectEvent() public {
        vm.prank(curator);
        vm.expectEmit(true, true, true, true);
        emit EntryMinted(1, ENTRY_INDEX, ENTRY_TITLE, METADATA_URI, user1);
        nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);
    }

    function test_MintEntryRevertsIfNotCurator() public {
        vm.prank(user1);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__NotCurator.selector);
        nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);
    }

    function test_MintEntryRevertsIfAlreadyMinted() public {
        vm.prank(curator);
        nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        vm.prank(curator);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__EntryAlreadyMinted.selector);
        nft.mintEntry(ENTRY_INDEX, "Different Title", user2, METADATA_URI);
    }

    function test_MintEntryRevertsWithZeroAddress() public {
        vm.prank(curator);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__ZeroAddress.selector);
        nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, address(0), METADATA_URI);
    }

    function test_MintMultipleEntriesIncrementsTokenId() public {
        vm.prank(curator);
        uint256 tokenId1 = nft.mintEntry(1, "Entry 1", user1, METADATA_URI);
        
        vm.prank(curator);
        uint256 tokenId2 = nft.mintEntry(2, "Entry 2", user2, METADATA_URI);

        assertEq(tokenId1, 1);
        assertEq(tokenId2, 2);
        assertEq(nft.getTotalMinted(), 2);
    }

    // =====================
    // Metadata Update Tests
    // =====================

    function test_UpdateMetadataSuccessfully() public {
        vm.prank(curator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        string memory newURI = "ipfs://QmNewMetadata456";
        vm.prank(curator);
        nft.updateMetadata(tokenId, newURI);

        assertEq(nft.tokenURI(tokenId), newURI);
    }

    function test_UpdateMetadataEmitsCorrectEvent() public {
        vm.prank(curator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        string memory newURI = "ipfs://QmNewMetadata456";
        vm.prank(curator);
        vm.expectEmit(true, true, false, true);
        emit EntryMetadataUpdated(tokenId, newURI);
        nft.updateMetadata(tokenId, newURI);
    }

    function test_UpdateMetadataRevertsIfNotCurator() public {
        vm.prank(curator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        vm.prank(user1);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__NotCurator.selector);
        nft.updateMetadata(tokenId, "ipfs://QmNewMetadata456");
    }

    function test_UpdateMetadataRevertsIfTokenNotMinted() public {
        vm.prank(curator);
        vm.expectRevert();
        nft.updateMetadata(999, "ipfs://QmNewMetadata456");
    }

    // =====================
    // Royalty Tests
    // =====================

    function test_UpdateRoyaltySuccessfully() public {
        address newRecipient = makeAddr("newRecipient");
        uint96 newPercentage = 1000; // 10%

        vm.prank(owner);
        nft.updateRoyalty(newRecipient, newPercentage);

        assertEq(nft.royaltyRecipient(), newRecipient);
        assertEq(nft.royaltyPercentage(), newPercentage);
    }

    function test_UpdateRoyaltyEmitsCorrectEvent() public {
        address newRecipient = makeAddr("newRecipient");
        uint96 newPercentage = 1000;

        vm.prank(owner);
        vm.expectEmit(true, true, false, true);
        emit RoyaltyUpdated(newRecipient, newPercentage);
        nft.updateRoyalty(newRecipient, newPercentage);
    }

    function test_UpdateRoyaltyRevertsIfNotOwner() public {
        vm.prank(user1);
        vm.expectRevert();
        nft.updateRoyalty(makeAddr("newRecipient"), 1000);
    }

    function test_UpdateRoyaltyRevertsWithZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__ZeroAddress.selector);
        nft.updateRoyalty(address(0), 1000);
    }

    function test_UpdateRoyaltyRevertsWithInvalidPercentage() public {
        vm.prank(owner);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__InvalidRoyaltyPercentage.selector);
        nft.updateRoyalty(makeAddr("newRecipient"), 10001);
    }

    // =====================
    // Curator Transfer Tests (Two-Step)
    // =====================

    function test_InitiateCuratorTransfer_Success() public {
        address newCurator = makeAddr("newCurator");
        
        vm.prank(owner);
        vm.expectEmit(true, true, false, false);
        emit CuratorTransferInitiated(curator, newCurator);
        
        nft.initiateCuratorTransfer(newCurator);
        
        assertEq(nft.pendingCurator(), newCurator);
        assertEq(nft.curator(), curator); // Curator hasn't changed yet
    }

    function test_InitiateCuratorTransfer_RevertWhen_ZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__ZeroAddress.selector);
        
        nft.initiateCuratorTransfer(address(0));
    }

    function test_InitiateCuratorTransfer_RevertWhen_NotOwner() public {
        vm.prank(user1);
        vm.expectRevert();
        
        nft.initiateCuratorTransfer(makeAddr("newCurator"));
    }

    function test_AcceptCuratorTransfer_Success() public {
        address newCurator = makeAddr("newCurator");
        
        // Step 1: Initiate transfer
        vm.prank(owner);
        nft.initiateCuratorTransfer(newCurator);
        
        // Step 2: New curator accepts
        vm.prank(newCurator);
        vm.expectEmit(true, true, false, false);
        emit CuratorTransferred(curator, newCurator);
        
        nft.acceptCuratorTransfer();
        
        assertEq(nft.curator(), newCurator);
        assertEq(nft.pendingCurator(), address(0)); // Pending cleared
    }

    function test_AcceptCuratorTransfer_RevertWhen_NotPendingCurator() public {
        address newCurator = makeAddr("newCurator");
        
        vm.prank(owner);
        nft.initiateCuratorTransfer(newCurator);
        
        // Try to accept from wrong address
        vm.prank(user1);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__NotPendingCurator.selector);
        
        nft.acceptCuratorTransfer();
    }

    function test_CancelCuratorTransfer_Success() public {
        address newCurator = makeAddr("newCurator");
        
        // Step 1: Initiate transfer
        vm.prank(owner);
        nft.initiateCuratorTransfer(newCurator);
        
        assertEq(nft.pendingCurator(), newCurator);
        
        // Step 2: Owner cancels
        vm.prank(owner);
        vm.expectEmit(true, false, false, false);
        emit CuratorTransferCancelled(curator);
        
        nft.cancelCuratorTransfer();
        
        assertEq(nft.pendingCurator(), address(0));
        assertEq(nft.curator(), curator); // Unchanged
    }

    function test_CancelCuratorTransfer_RevertWhen_NotOwner() public {
        address newCurator = makeAddr("newCurator");
        
        vm.prank(owner);
        nft.initiateCuratorTransfer(newCurator);
        
        // Try to cancel from unauthorized address
        vm.prank(user1);
        vm.expectRevert();
        
        nft.cancelCuratorTransfer();
    }

    function test_TwoStepCuratorTransferFlow() public {
        address newCurator = makeAddr("newCurator");
        
        // Step 1: Owner initiates
        vm.prank(owner);
        nft.initiateCuratorTransfer(newCurator);
        assertEq(nft.pendingCurator(), newCurator);
        
        // Step 2: New curator accepts
        vm.prank(newCurator);
        nft.acceptCuratorTransfer();
        assertEq(nft.curator(), newCurator);
        assertEq(nft.pendingCurator(), address(0));
        
        // Step 3: Verify only new curator can now mint
        vm.prank(newCurator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);
        
        assertEq(nft.ownerOf(tokenId), user1);
        
        // Step 4: Verify old curator can no longer mint
        vm.prank(curator);
        vm.expectRevert(Lit3EntryNFT.Lit3EntryNFT__NotCurator.selector);
        nft.mintEntry(2, "Another Entry", user2, METADATA_URI);
    }

    // =====================
    // View Function Tests
    // =====================

    function test_GetTokenIdByEntryReturnsZeroIfNotMinted() public view {
        assertEq(nft.getTokenIdByEntry(999), 0);
    }

    function test_GetEntryIndexByTokenRevertsIfNotMinted() public {
        vm.expectRevert();
        nft.getEntryIndexByToken(999);
    }

    function test_GetEntryTitleRevertsIfNotMinted() public {
        vm.expectRevert();
        nft.getEntryTitle(999);
    }

    // =====================
    // ERC721 Compliance Tests
    // =====================

    function test_SupportsERC721Interface() public view {
        assertTrue(nft.supportsInterface(0x80ac58cd)); // ERC721
    }

    function test_SupportsERC721URIStorageMetadata() public view {
        // ERC721URIStorage is not a separate interface; it extends ERC721
        // Test that the base ERC721 interface is supported
        assertTrue(nft.supportsInterface(0x80ac58cd)); // ERC721
    }

    function test_SupportsERC2981RoyaltyStandard() public view {
        assertTrue(nft.supportsInterface(0x2a55205a)); // ERC2981
    }

    function test_TransferNFT() public {
        vm.prank(curator);
        uint256 tokenId = nft.mintEntry(ENTRY_INDEX, ENTRY_TITLE, user1, METADATA_URI);

        vm.prank(user1);
        nft.transferFrom(user1, user2, tokenId);

        assertEq(nft.ownerOf(tokenId), user2);
        assertEq(nft.balanceOf(user1), 0);
        assertEq(nft.balanceOf(user2), 1);
    }

    // =====================
    // Integration Tests
    // =====================

    function test_FullWorkflow() public {
        // Mint first entry
        vm.prank(curator);
        uint256 tokenId1 = nft.mintEntry(1, "Entry 1", user1, "ipfs://entry1");

        // Mint second entry
        vm.prank(curator);
        uint256 tokenId2 = nft.mintEntry(2, "Entry 2", user2, "ipfs://entry2");

        // Update metadata
        vm.prank(curator);
        nft.updateMetadata(tokenId1, "ipfs://entry1-updated");

        // Initiate curator transfer
        address newCurator = makeAddr("newCurator");
        vm.prank(owner);
        nft.initiateCuratorTransfer(newCurator);

        // New curator accepts
        vm.prank(newCurator);
        nft.acceptCuratorTransfer();

        // New curator mints
        vm.prank(newCurator);
        uint256 tokenId3 = nft.mintEntry(3, "Entry 3", user1, "ipfs://entry3");

        // Verify state
        console.log(tokenId1, tokenId2, tokenId3);
        assertEq(nft.getTotalMinted(), 3);
        assertEq(nft.balanceOf(user1), 2);
        assertEq(nft.balanceOf(user2), 1);
        assertEq(nft.curator(), newCurator);
    }
}