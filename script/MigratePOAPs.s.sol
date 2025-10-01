// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/POAPMigrator.sol";

/**
 * @title MigratePOAPsScript
 * @notice Foundry script to deploy POAPMigrator and migrate all POAPs
 * @dev Usage: forge script script/MigratePOAPs.s.sol --rpc-url https://rpc.gnosischain.com --broadcast
 *
 * Update the constants below before running:
 * - PRIVATE_KEY: Private key of the account owning the POAPs
 * - DESTINATION_ADDRESS: Address to receive the POAPs
 */
contract MigratePOAPsScript is Script {
    // CONFIGURATION - UPDATE THESE VALUES
    uint256 constant PRIVATE_KEY = 0x0000000000000000000000000000000000000000000000000000000000000000; // TODO: Replace with your private key
    address constant DESTINATION_ADDRESS = 0x0000000000000000000000000000000000000000; // TODO: Replace with destination address

    address constant POAP_CONTRACT = 0x22C1f6050E56d2876009903609a2cC3fEf83B415;

    function run() external {
        require(PRIVATE_KEY != 0, "PRIVATE_KEY not set");
        require(DESTINATION_ADDRESS != address(0), "DESTINATION_ADDRESS not set");

        address owner = vm.addr(PRIVATE_KEY);
        address destination = DESTINATION_ADDRESS;

        console.log("=== POAP Migration Script ===");
        console.log("Owner address:", owner);
        console.log("Destination address:", destination);
        console.log("POAP contract:", POAP_CONTRACT);

        // Deploy the migrator contract
        console.log("\nDeploying POAPMigrator contract...");
        vm.startBroadcast(PRIVATE_KEY);
        POAPMigrator migrator = new POAPMigrator();
        vm.stopBroadcast();

        address migratorContract = address(migrator);
        console.log("POAPMigrator deployed to:", migratorContract);

        // Check balance
        IPOAP poap = IPOAP(POAP_CONTRACT);
        uint256 balance = poap.balanceOf(owner);
        console.log("\nPOAPs owned:", balance);

        if (balance == 0) {
            console.log("No POAPs to migrate!");
            return;
        }

        // List all POAP token IDs
        console.log("\nToken IDs:");
        uint256[] memory tokenIds = new uint256[](balance);
        for (uint256 i = 0; i < balance; i++) {
            tokenIds[i] = poap.tokenOfOwnerByIndex(owner, i);
            console.log("  -", tokenIds[i]);
        }

        console.log("\nStarting migration...");

        vm.startBroadcast(PRIVATE_KEY);

        // Approve migrator contract to transfer POAPs
        console.log("Approving migrator contract...");
        IPOAP(POAP_CONTRACT).setApprovalForAll(migratorContract, true);

        // Call migrateAllPOAPs
        console.log("Calling migrateAllPOAPs...");
        migrator.migrateAllPOAPs(destination);

        vm.stopBroadcast();

        console.log("\n=== Migration Complete! ===");
        console.log("All", balance, "POAPs have been transferred to:", destination);
    }
}
