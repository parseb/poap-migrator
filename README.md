# POAP Migrator

A Foundry script for migrating all your POAPs to a new address on Gnosis Chain.

## Features

- Deploy POAPMigrator contract
- Migrate all POAPs to a new address in batch
- Uses standard ERC-721 approval mechanism
- Single script execution

## Setup

1. **Install Foundry** (if not already installed):
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

2. **Install dependencies:**
```bash
forge install
```

## Configuration

Edit `script/MigratePOAPs.s.sol` and update the constants:

```solidity
uint256 constant PRIVATE_KEY = 0x...; // Your private key
address constant DESTINATION_ADDRESS = 0x...; // Address to receive POAPs
```

## Usage

Run the migration script:

```bash
forge script script/MigratePOAPs.s.sol --rpc-url https://rpc.gnosischain.com --broadcast
```

For a dry run (simulation):
```bash
forge script script/MigratePOAPs.s.sol --fork-url https://rpc.gnosischain.com
```

## What the Script Does

1. **Deploys** the POAPMigrator contract
2. **Checks** your POAP balance and lists all token IDs
3. **Approves** the migrator contract to transfer your POAPs
4. **Migrates** all POAPs to the destination address

## Smart Contract

The `POAPMigrator` contract provides:

- `migrateAllPOAPs(address to)` - Migrate all POAPs from caller to destination
- `migrateSpecificPOAPs(address to, uint256[] tokenIds)` - Migrate specific POAPs

POAP Contract on Gnosis: `0x22C1f6050E56d2876009903609a2cC3fEf83B415`

## Foundry Commands

### Build
```bash
forge build
```

### Test
```bash
forge test
```

### Format
```bash
forge fmt
```

### Gas Snapshots
```bash
forge snapshot
```

## Security

- ⚠️ **Never commit your private key to version control**
- Always verify the destination address before migrating
- Test with a fork first using `--fork-url` flag
- Ensure you're on the correct network (Gnosis Chain)

## How It Works

The migration uses standard ERC-721 approval:

1. You approve the POAPMigrator contract to transfer your POAPs
2. The contract calls `safeTransferFrom` for each POAP you own
3. All POAPs are transferred to the destination address in a single transaction

## License

MIT
