// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/POAPMigrator.sol";

contract MockPOAP {
    mapping(uint256 => address) private _owners;
    mapping(address => uint256[]) private _ownedTokens;
    mapping(uint256 => uint256) private _ownedTokensIndex;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);

    function mint(address to, uint256 tokenId) external {
        require(_owners[tokenId] == address(0), "Token already minted");
        _owners[tokenId] = to;
        _ownedTokensIndex[tokenId] = _ownedTokens[to].length;
        _ownedTokens[to].push(tokenId);
        emit Transfer(address(0), to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) external {
        require(_owners[tokenId] == from, "Not owner");
        require(to != address(0), "Invalid recipient");

        // Remove from sender
        uint256 lastTokenIndex = _ownedTokens[from].length - 1;
        uint256 tokenIndex = _ownedTokensIndex[tokenId];

        if (tokenIndex != lastTokenIndex) {
            uint256 lastTokenId = _ownedTokens[from][lastTokenIndex];
            _ownedTokens[from][tokenIndex] = lastTokenId;
            _ownedTokensIndex[lastTokenId] = tokenIndex;
        }

        _ownedTokens[from].pop();

        // Add to recipient
        _owners[tokenId] = to;
        _ownedTokensIndex[tokenId] = _ownedTokens[to].length;
        _ownedTokens[to].push(tokenId);

        emit Transfer(from, to, tokenId);
    }

    function balanceOf(address owner) external view returns (uint256) {
        return _ownedTokens[owner].length;
    }

    function tokenOfOwnerByIndex(address owner, uint256 index) external view returns (uint256) {
        require(index < _ownedTokens[owner].length, "Index out of bounds");
        return _ownedTokens[owner][index];
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        return _owners[tokenId];
    }
}

contract POAPMigratorTest is Test {
    POAPMigrator public migrator;
    MockPOAP public mockPOAP;

    address constant POAP_CONTRACT_ADDRESS = 0x22C1f6050E56d2876009903609a2cC3fEf83B415;
    address public owner = makeAddr("owner");
    address public recipient = makeAddr("recipient");

    uint256[] public tokenIds;

    function setUp() public {
        // Deploy mock POAP contract
        mockPOAP = new MockPOAP();

        // Deploy migrator contract
        migrator = new POAPMigrator();

        // Use vm.etch to place mock POAP at the expected address
        vm.etch(POAP_CONTRACT_ADDRESS, address(mockPOAP).code);

        // Mint some test POAPs to owner
        tokenIds.push(1001);
        tokenIds.push(1002);
        tokenIds.push(1003);
        tokenIds.push(1004);
        tokenIds.push(1005);

        for (uint256 i = 0; i < tokenIds.length; i++) {
            vm.prank(address(this));
            MockPOAP(POAP_CONTRACT_ADDRESS).mint(owner, tokenIds[i]);
        }
    }

    function testMigrateAllPOAPs() public {
        // Check initial balances
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(owner), 5);
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(recipient), 0);

        // Simulate EIP-7702: Set migrator code on owner's address AFTER initial checks
        vm.etch(owner, address(migrator).code);

        // Migrate all POAPs
        vm.prank(owner);
        POAPMigrator(owner).migrateAllPOAPs(recipient);

        // Restore owner's code to check balances
        vm.etch(owner, "");

        // Check final balances
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(owner), 0);
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(recipient), 5);

        // Verify all tokens were transferred
        for (uint256 i = 0; i < tokenIds.length; i++) {
            assertEq(MockPOAP(POAP_CONTRACT_ADDRESS).ownerOf(tokenIds[i]), recipient);
        }
    }

    function testMigrateSpecificPOAPs() public {
        // Prepare specific token IDs to migrate
        uint256[] memory tokensToMigrate = new uint256[](3);
        tokensToMigrate[0] = 1001;
        tokensToMigrate[1] = 1003;
        tokensToMigrate[2] = 1005;

        // Check initial balances
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(owner), 5);
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(recipient), 0);

        // Simulate EIP-7702: Set migrator code on owner's address
        vm.etch(owner, address(migrator).code);

        // Migrate specific POAPs
        vm.prank(owner);
        POAPMigrator(owner).migrateSpecificPOAPs(recipient, tokensToMigrate);

        // Restore owner's code
        vm.etch(owner, "");

        // Check final balances
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(owner), 2);
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(recipient), 3);

        // Verify specific tokens were transferred
        assertEq(MockPOAP(POAP_CONTRACT_ADDRESS).ownerOf(1001), recipient);
        assertEq(MockPOAP(POAP_CONTRACT_ADDRESS).ownerOf(1003), recipient);
        assertEq(MockPOAP(POAP_CONTRACT_ADDRESS).ownerOf(1005), recipient);

        // Verify remaining tokens still with owner
        assertEq(MockPOAP(POAP_CONTRACT_ADDRESS).ownerOf(1002), owner);
        assertEq(MockPOAP(POAP_CONTRACT_ADDRESS).ownerOf(1004), owner);
    }

    function testCannotMigrateToZeroAddress() public {
        vm.etch(owner, address(migrator).code);

        vm.expectRevert("Invalid destination address");
        vm.prank(owner);
        POAPMigrator(owner).migrateAllPOAPs(address(0));
    }

    function testCannotMigrateWithNoTokens() public {
        address emptyAddress = address(0x999);
        vm.etch(emptyAddress, address(migrator).code);

        vm.expectRevert("No POAPs to migrate");
        vm.prank(emptyAddress);
        POAPMigrator(emptyAddress).migrateAllPOAPs(recipient);
    }

    function testCannotMigrateSpecificWithEmptyArray() public {
        uint256[] memory emptyArray = new uint256[](0);

        vm.etch(owner, address(migrator).code);

        vm.expectRevert("No token IDs provided");
        vm.prank(owner);
        POAPMigrator(owner).migrateSpecificPOAPs(recipient, emptyArray);
    }

    function testMigrateAllPOAPsEmitsTransferEvents() public {
        vm.etch(owner, address(migrator).code);

        // Record logs
        vm.recordLogs();

        vm.prank(owner);
        POAPMigrator(owner).migrateAllPOAPs(recipient);

        // Get the logs
        Vm.Log[] memory logs = vm.getRecordedLogs();

        // Verify we have 5 Transfer events
        uint256 transferCount = 0;
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].topics[0] == keccak256("Transfer(address,address,uint256)")) {
                transferCount++;
            }
        }
        assertEq(transferCount, 5, "Should emit 5 Transfer events");
    }

    function testFuzzMigrateSpecificPOAPs(uint8 numTokens, uint8 numToMigrate) public {
        // Bound the inputs to reasonable values
        numTokens = uint8(bound(uint256(numTokens), 1, 20));
        numToMigrate = uint8(bound(uint256(numToMigrate), 1, uint256(numTokens)));

        address testOwner = address(0x123);

        // Mint tokens
        for (uint256 i = 0; i < numTokens; i++) {
            vm.prank(address(this));
            MockPOAP(POAP_CONTRACT_ADDRESS).mint(testOwner, 2000 + i);
        }

        // Check initial balance
        uint256 initialRecipientBalance = IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(recipient);

        // Set up migrator
        vm.etch(testOwner, address(migrator).code);

        // Prepare tokens to migrate
        uint256[] memory tokensToMigrate = new uint256[](numToMigrate);
        for (uint256 i = 0; i < numToMigrate; i++) {
            tokensToMigrate[i] = 2000 + i;
        }

        // Migrate
        vm.prank(testOwner);
        POAPMigrator(testOwner).migrateSpecificPOAPs(recipient, tokensToMigrate);

        // Restore code
        vm.etch(testOwner, "");

        // Verify
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(testOwner), numTokens - numToMigrate);
        assertEq(IPOAP(POAP_CONTRACT_ADDRESS).balanceOf(recipient), numToMigrate + initialRecipientBalance);
    }
}
