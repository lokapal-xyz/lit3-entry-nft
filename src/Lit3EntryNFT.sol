// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {ERC721Royalty} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721Royalty.sol";
import {Ownable} from  "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title Lit3 Entry NFT
 * @author lokapal.eth
 * @notice NFT contract for archiving literary entries as collectibles
 * @dev Each NFT ties to a unique entry title from Lit3Ledger
 * All versions of the same title share one NFT token ID
 */
contract Lit3EntryNFT is ERC721, ERC721URIStorage, ERC721Royalty, Ownable {
    ////////////
    // Errors //
    ////////////
    error Lit3EntryNFT__NotCurator();
    error Lit3EntryNFT__EntryAlreadyMinted();
    error Lit3EntryNFT__EntryNotMinted();
    error Lit3EntryNFT__InvalidRoyaltyPercentage();
    error Lit3EntryNFT__ZeroAddress();
    error Lit3EntryNFT__NotPendingCurator();

    ///////////////////
    // State Variables
    ///////////////////
    uint256 private _currentId; // Starts at 0, will be 1 after first mint
    
    address public curator;
    address public pendingCurator;
    address public royaltyRecipient;
    uint96 public royaltyPercentage; // In basis points (e.g., 500 = 5%)
    
    // Mapping from entry index (first version) to token ID
    mapping(uint256 entryIndex => uint256 tokenId) public entryIndexToTokenId;
    
    // Mapping from token ID to entry index (for reverse lookup)
    mapping(uint256 tokenId => uint256 entryIndex) public tokenIdToEntryIndex;
    
    // Mapping from token ID to entry title (for metadata tracking)
    mapping(uint256 tokenId => string title) public tokenIdToTitle;

    ////////////
    // Events //
    ////////////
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


    ///////////////
    // Modifiers //
    ///////////////
    modifier onlyCurator() {
        if (msg.sender != curator) {
            revert Lit3EntryNFT__NotCurator();
        }
        _;
    }

    ///////////////
    // Functions //
    ///////////////
    
    /**
     * @dev Initialize the NFT contract
     * @param _curator Address of the curator (can mint NFTs)
     * @param _royaltyRecipient Address to receive royalties
     * @param _royaltyPercentage Royalty percentage in basis points (e.g., 500 = 5%)
     */
    constructor(
        address _curator,
        address _royaltyRecipient,
        uint96 _royaltyPercentage
    ) ERC721("Lit3 Entry", "LIT3") Ownable(msg.sender) {
        if (_curator == address(0) || _royaltyRecipient == address(0)) {
            revert Lit3EntryNFT__ZeroAddress();
        }
        if (_royaltyPercentage > 10000) {
            revert Lit3EntryNFT__InvalidRoyaltyPercentage();
        }

        curator = _curator;
        royaltyRecipient = _royaltyRecipient;
        royaltyPercentage = _royaltyPercentage;
    }

    /**
     * @dev Mint an NFT for a new entry (only callable by curator)
     * @param _entryIndex Index of the entry in Lit3Ledger (version 1)
     * @param _title Title of the entry
     * @param _to Recipient address for the NFT
     * @param _metadataURI Full metadata URI (JSON with image field inside)
     * @return tokenId The newly minted token ID
     *
     * Note: Metadata JSON should follow ERC-721 standard with structure:
     * {
     *   "name": "...",
     *   "description": "...",
     *   "image": "ipfs://...",
     *   "attributes": [...]
     * }
     */
    function mintEntry(
        uint256 _entryIndex,
        string memory _title,
        address _to,
        string memory _metadataURI
    ) public onlyCurator returns (uint256) {
        if (entryIndexToTokenId[_entryIndex] != 0) {
            revert Lit3EntryNFT__EntryAlreadyMinted();
        }
        if (_to == address(0)) {
            revert Lit3EntryNFT__ZeroAddress();
        }

        // Generate the new Token ID
        uint256 tokenId;
        unchecked {
            _currentId++; // Increment the counter
            tokenId = _currentId; // The new token ID
        }

        // Mint directly to recipient
        _safeMint(_to, tokenId);
        _setTokenURI(tokenId, _metadataURI);

        // Create mappings
        entryIndexToTokenId[_entryIndex] = tokenId;
        tokenIdToEntryIndex[tokenId] = _entryIndex;
        tokenIdToTitle[tokenId] = _title;

        // Set royalty
        _setTokenRoyalty(tokenId, royaltyRecipient, royaltyPercentage);

        emit EntryMinted(tokenId, _entryIndex, _title, _metadataURI, _to);

        return tokenId;
    }

    /**
     * @dev Update metadata URI for an NFT (curator only)
     * @param _tokenId Token ID to update
     * @param _newMetadataURI New metadata URI
     */
    function updateMetadata(uint256 _tokenId, string memory _newMetadataURI) 
        public 
        onlyCurator 
    {
        _requireOwned(_tokenId); // Reverts if not minted

        _setTokenURI(_tokenId, _newMetadataURI);
        
        emit EntryMetadataUpdated(_tokenId, _newMetadataURI);
    }

    /**
     * @dev Update royalty settings (owner only)
     * @param _newRecipient New royalty recipient address
     * @param _newPercentage New royalty percentage in basis points
     */
    function updateRoyalty(address _newRecipient, uint96 _newPercentage) 
        public 
        onlyOwner 
    {
        if (_newRecipient == address(0)) {
            revert Lit3EntryNFT__ZeroAddress();
        }
        if (_newPercentage > 10000) {
            revert Lit3EntryNFT__InvalidRoyaltyPercentage();
        }

        royaltyRecipient = _newRecipient;
        royaltyPercentage = _newPercentage;

        emit RoyaltyUpdated(_newRecipient, _newPercentage);
    }

    /**
     * @dev Initiate curator role transfer to a new address (owner only)
     * @param _newCurator Address of the new curator
     */
    function initiateCuratorTransfer(address _newCurator) public onlyOwner {
        if (_newCurator == address(0)) {
            revert Lit3EntryNFT__ZeroAddress();
        }
        pendingCurator = _newCurator;
        emit CuratorTransferInitiated(curator, _newCurator);
    }

    /**
     * @dev Accept curator role transfer (pending curator only)
     */
    function acceptCuratorTransfer() public {
        if (msg.sender != pendingCurator) {
            revert Lit3EntryNFT__NotPendingCurator();
        }
        address previousCurator = curator;
        curator = msg.sender;
        pendingCurator = address(0);
        emit CuratorTransferred(previousCurator, curator);
    }

    /**
     * @dev Cancel pending curator transfer (owner only)
     */
    function cancelCuratorTransfer() public onlyOwner {
        pendingCurator = address(0);
        emit CuratorTransferCancelled(curator);
    }

    /**
     * @dev Get the token ID for an entry
     * @param _entryIndex Index of the entry
     * @return tokenId The associated token ID (0 if not minted)
     */
    function getTokenIdByEntry(uint256 _entryIndex) public view returns (uint256) {
        return entryIndexToTokenId[_entryIndex];
    }

    /**
     * @dev Get the entry index for a token
     * @param _tokenId Token ID
     * @return entryIndex The associated entry index
     */
    function getEntryIndexByToken(uint256 _tokenId) public view returns (uint256) {
        _requireOwned(_tokenId); // Reverts if not minted
        return tokenIdToEntryIndex[_tokenId];
    }

    /**
     * @dev Get entry title for a token
     * @param _tokenId Token ID
     * @return title The entry title
     */
    function getEntryTitle(uint256 _tokenId) public view returns (string memory) {
        _requireOwned(_tokenId); // Reverts if not minted
        return tokenIdToTitle[_tokenId];
    }

    /**
     * @dev Get total number of NFTs minted
     * @return Total supply
     */
    function getTotalMinted() public view returns (uint256) {
        return _currentId;
    }

    // =================
    // ERC-721 Overrides
    // =================

    function tokenURI(uint256 tokenId)
        public
        view
        override(ERC721, ERC721URIStorage)
        returns (string memory)
    {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, ERC721Royalty, ERC721URIStorage)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}