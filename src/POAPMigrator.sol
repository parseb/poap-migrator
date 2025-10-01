// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IPOAP {
    function safeTransferFrom(address from, address to, uint256 tokenId) external;
    function balanceOf(address owner) external view returns (uint256);
    function tokenOfOwnerByIndex(address owner, uint256 index) external view returns (uint256);
    function setApprovalForAll(address operator, bool approved) external;
}

/**
 * @title POAPMigrator
 * @notice Contract for batch migrating POAPs to a new address
 * @dev Uses standard ERC-721 approval mechanism - user must setApprovalForAll first
 */
contract POAPMigrator {
    address constant POAP_CONTRACT = 0x22C1f6050E56d2876009903609a2cC3fEf83B415;

    /**
     * @notice Migrates all POAPs from msg.sender to a new address
     * @param to The destination address to receive all POAPs
     * @dev Caller must have called setApprovalForAll(thisContract, true) on POAP contract first
     */
    function migrateAllPOAPs(address to) external {
        require(to != address(0), "Invalid destination address");

        IPOAP poap = IPOAP(POAP_CONTRACT);
        address from = msg.sender;

        uint256 balance = poap.balanceOf(from);
        require(balance > 0, "No POAPs to migrate");

        // Transfer all POAPs
        // Note: We iterate in reverse to handle index shifting
        for (uint256 i = balance; i > 0; i--) {
            uint256 tokenId = poap.tokenOfOwnerByIndex(from, i - 1);
            poap.safeTransferFrom(from, to, tokenId);
        }
    }

    /**
     * @notice Migrates specific POAP tokens to a new address
     * @param to The destination address to receive the POAPs
     * @param tokenIds Array of token IDs to migrate
     * @dev Caller must have called setApprovalForAll(thisContract, true) on POAP contract first
     */
    function migrateSpecificPOAPs(address to, uint256[] calldata tokenIds) external {
        require(to != address(0), "Invalid destination address");
        require(tokenIds.length > 0, "No token IDs provided");

        IPOAP poap = IPOAP(POAP_CONTRACT);
        address from = msg.sender;

        for (uint256 i = 0; i < tokenIds.length; i++) {
            poap.safeTransferFrom(from, to, tokenIds[i]);
        }
    }
}