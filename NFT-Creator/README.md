# NFT Marketplace Smart Contract

A comprehensive Clarity smart contract for creating, managing, and trading non-fungible tokens (NFTs) on the Stacks blockchain. This contract provides a full-featured NFT marketplace with minting capabilities, ownership management, royalty systems, and administrative controls.

## Overview

This smart contract implements a complete NFT ecosystem that includes token creation, marketplace trading, access control, and configurable parameters. It is designed for projects requiring professional-grade NFT functionality with built-in marketplace features and royalty distribution.

## Features

### Core NFT Functionality
- NFT minting with customizable metadata (name, description, category, attributes)
- Token ownership tracking and verification
- Token transfers with approval mechanisms
- Token burning capabilities
- Balance tracking for token holders
- Transfer lock functionality for individual tokens

### Marketplace Features
- List tokens for sale with custom pricing
- Purchase listed tokens with automatic payment distribution
- Automatic royalty calculation and distribution
- Unlist tokens from marketplace
- Configurable royalty percentages (up to 20%)
- Royalty recipient management

### Access Control
- Contract owner administrative privileges
- Authorized minter system for delegated minting rights
- Batch authorization for multiple minters
- Single token and operator-level approvals

### Administrative Controls
- Enable/disable minting functionality
- Configure mint prices
- Set maximum supply limits
- Update metadata base URI
- Freeze metadata URI permanently
- Emergency fund withdrawal
- Batch minting capabilities (up to 10 tokens per transaction)

## Contract Constants

### Error Codes
- ERR-UNAUTHORIZED-ACCESS (u100): Unauthorized access attempt
- ERR-NOT-TOKEN-OWNER (u101): Caller is not the token owner
- ERR-TOKEN-NOT-FOUND (u102): Token does not exist
- ERR-METADATA-FROZEN (u103): Metadata URI is permanently frozen
- ERR-MINT-LIMIT-REACHED (u104): Maximum supply limit reached
- ERR-BATCH-SIZE-EXCEEDED (u105): Batch size exceeds maximum allowed
- ERR-MINTING-DISABLED (u106): Minting is currently disabled
- ERR-INVALID-PERCENTAGE (u107): Invalid percentage value provided
- ERR-TOKEN-ALREADY-EXISTS (u108): Token already exists
- ERR-INSUFFICIENT-PAYMENT (u109): Payment amount insufficient
- ERR-TRANSFER-FAILED (u110): Token transfer failed

## State Variables

### Configuration
- current-token-id: Tracks the last minted token ID
- metadata-base-uri: Base URI for token metadata (default: "https://api.stellarforge.space/cosmos/")
- is-metadata-frozen: Whether metadata URI can be changed
- maximum-supply: Maximum number of tokens that can be minted (default: 10,000)
- is-minting-enabled: Whether minting is currently allowed
- royalty-basis-points: Royalty percentage in basis points (default: 500 = 5%)
- royalty-recipient: Address receiving royalty payments
- mint-price-micro-stx: Cost to mint a token in micro-STX

## Data Maps

### Storage Maps
- token-metadata: Stores name, description, category, and attributes for each token
- operator-approvals: Tracks operator approvals for token management
- single-token-approvals: Tracks approved addresses for specific tokens
- owner-token-balance: Tracks token count per owner
- authorized-minters: Maintains list of authorized minters
- listing-prices: Stores marketplace listing prices for tokens
- transfer-locks: Tracks which tokens are locked from transfers

## Public Functions

### Minting Functions

#### mint-token
Mint a new NFT with metadata.
```clarity
(mint-token (recipient principal) (token-name (string-ascii 64)) (token-description (string-ascii 256)) (token-category (string-ascii 256)) (token-attributes (string-ascii 512)))
```
- Requires: Contract owner or authorized minter
- Validates: Minting is enabled, supply limit not reached, payment if required
- Returns: Token ID of newly minted token

#### batch-mint-tokens
Mint multiple tokens to the same recipient in a single transaction.
```clarity
(batch-mint-tokens (recipient principal) (quantity uint) (base-name (string-ascii 50)) (token-description (string-ascii 256)) (token-category (string-ascii 256)))
```
- Requires: Contract owner only
- Validates: Batch size limit (max 10), supply limits
- Returns: Quantity of tokens minted

### Transfer Functions

#### transfer-token
Transfer a token to a new owner.
```clarity
(transfer-token (token-id uint) (sender principal) (recipient principal))
```
- Requires: Token owner or approved operator
- Validates: Token exists, not locked, valid recipient
- Returns: Success boolean

#### transfer-memo
Transfer a token with an attached memo.
```clarity
(transfer-memo (token-id uint) (sender principal) (recipient principal) (memo (buff 34)))
```
- Same requirements as transfer-token
- Additional: Includes memo in transaction

### Approval Functions

#### approve-token
Approve an address to manage a specific token.
```clarity
(approve-token (token-id uint) (approved-address principal))
```
- Requires: Token owner
- Returns: Success boolean

#### set-operator-approval
Grant or revoke operator status for all tokens.
```clarity
(set-operator-approval (operator principal) (approved bool))
```
- Requires: Token owner
- Returns: Success boolean

#### revoke-token-approval
Remove approval for a specific token.
```clarity
(revoke-token-approval (token-id uint))
```
- Requires: Token owner
- Returns: Success boolean

### Token Management

#### burn-token
Permanently destroy a token.
```clarity
(burn-token (token-id uint))
```
- Requires: Token owner
- Validates: Token not locked
- Returns: Success boolean

#### lock-token-transfers
Prevent a token from being transferred.
```clarity
(lock-token-transfers (token-id uint))
```
- Requires: Token owner
- Returns: Success boolean

#### unlock-token-transfers
Allow a locked token to be transferred again.
```clarity
(unlock-token-transfers (token-id uint))
```
- Requires: Token owner
- Returns: Success boolean

### Marketplace Functions

#### list-token-for-sale
List a token for sale in the marketplace.
```clarity
(list-token-for-sale (token-id uint) (price uint))
```
- Requires: Token owner
- Validates: Price greater than zero
- Returns: Success boolean

#### unlist-token-from-sale
Remove a token from marketplace listings.
```clarity
(unlist-token-from-sale (token-id uint))
```
- Requires: Token owner
- Returns: Success boolean

#### purchase-token
Buy a listed token from the marketplace.
```clarity
(purchase-token (token-id uint))
```
- Validates: Token is listed, buyer has sufficient funds
- Automatically: Calculates and distributes royalties, transfers token
- Returns: Success boolean

### Administrative Functions

#### configure-mint-price
Set the price to mint new tokens.
```clarity
(configure-mint-price (new-price uint))
```
- Requires: Contract owner
- Validates: Price is reasonable
- Returns: Success boolean

#### add-authorized-minter
Grant minting privileges to an address.
```clarity
(add-authorized-minter (minter principal))
```
- Requires: Contract owner
- Returns: Success boolean

#### remove-authorized-minter
Revoke minting privileges from an address.
```clarity
(remove-authorized-minter (minter principal))
```
- Requires: Contract owner
- Returns: Success boolean

#### batch-add-authorized-minters
Add multiple authorized minters at once.
```clarity
(batch-add-authorized-minters (minters (list 50 principal)))
```
- Requires: Contract owner
- Maximum: 50 minters per transaction
- Returns: Success boolean

#### configure-royalty-percentage
Set the marketplace royalty percentage.
```clarity
(configure-royalty-percentage (new-percentage uint))
```
- Requires: Contract owner
- Validates: Percentage between 0-2000 basis points (0-20%)
- Returns: Success boolean

#### configure-royalty-recipient
Set the address that receives royalty payments.
```clarity
(configure-royalty-recipient (new-recipient principal))
```
- Requires: Contract owner
- Returns: Success boolean

#### update-metadata-base-uri
Change the base URI for token metadata.
```clarity
(update-metadata-base-uri (new-uri (string-ascii 256)))
```
- Requires: Contract owner
- Validates: Metadata not frozen
- Returns: Success boolean

#### freeze-metadata-uri
Permanently lock the metadata URI.
```clarity
(freeze-metadata-uri)
```
- Requires: Contract owner
- Warning: This action is irreversible
- Returns: Success boolean

#### configure-maximum-supply
Update the maximum token supply.
```clarity
(configure-maximum-supply (new-limit uint))
```
- Requires: Contract owner
- Validates: New limit greater than current supply
- Returns: Success boolean

#### enable-minting
Allow new tokens to be minted.
```clarity
(enable-minting)
```
- Requires: Contract owner
- Returns: Success boolean

#### disable-minting
Prevent new tokens from being minted.
```clarity
(disable-minting)
```
- Requires: Contract owner
- Returns: Success boolean

#### emergency-withdraw-funds
Withdraw all STX from the contract.
```clarity
(emergency-withdraw-funds)
```
- Requires: Contract owner
- Returns: Amount withdrawn

## Read-Only Functions

### Token Information

#### get-current-token-id
Returns the ID of the most recently minted token.

#### get-token-uri
Returns the full metadata URI for a token.

#### get-token-owner
Returns the owner of a specific token.

#### get-token-metadata
Returns the stored metadata for a token.

#### get-total-supply
Returns the total number of tokens minted.

### Configuration Information

#### get-maximum-supply
Returns the maximum token supply limit.

#### get-metadata-base-uri
Returns the base URI for token metadata.

#### get-minting-status
Returns whether minting is currently enabled.

#### get-mint-price
Returns the current cost to mint a token.

#### get-royalty-info
Returns royalty percentage and recipient address.

### Account Information

#### get-balance
Returns the number of tokens owned by an address.

#### get-approved-address
Returns the approved address for a specific token.

#### is-approved-operator
Checks if an address is an approved operator for an owner.

### Marketplace Information

#### get-listing-price
Returns the listing price for a token if listed.

#### is-token-locked
Checks if a token is locked from transfers.

## Usage Examples

### Minting a Token
```clarity
(contract-call? .nft-marketplace mint-token 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "Digital Art #1"
  "A unique piece of digital artwork"
  "Art"
  "rarity:legendary,color:blue")
```

### Listing a Token for Sale
```clarity
(contract-call? .nft-marketplace list-token-for-sale u1 u1000000)
```

### Purchasing a Listed Token
```clarity
(contract-call? .nft-marketplace purchase-token u1)
```

### Transferring a Token
```clarity
(contract-call? .nft-marketplace transfer-token 
  u1 
  tx-sender 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Setting Royalty Percentage
```clarity
(contract-call? .nft-marketplace configure-royalty-percentage u750)
```

## Security Considerations

### Access Control
- Contract owner has exclusive rights to administrative functions
- Authorized minters can only mint tokens, not modify contract settings
- Token owners have full control over their individual tokens

### Transfer Protection
- Tokens can be locked to prevent unauthorized transfers
- Approval mechanisms provide granular control over token management
- Purchase function prevents self-purchases

### Payment Security
- Royalty calculations are performed automatically
- Payment validations ensure sufficient funds
- Emergency withdrawal function available for contract owner

## Deployment Configuration

### Initial Settings
- Contract owner is set to deployer address
- Maximum supply: 10,000 tokens
- Royalty percentage: 5% (500 basis points)
- Minting: Enabled
- Mint price: 0 STX (free minting)
- Metadata base URI: "https://api.stellarforge.space/cosmos/"

### Post-Deployment Steps
1. Configure mint price if desired
2. Set maximum supply if different from default
3. Add authorized minters if needed
4. Configure royalty recipient if different from owner
5. Update metadata base URI to production endpoint
6. Consider freezing metadata URI when finalized

## Technical Specifications

### Token Standard
- Implements SIP-009 NFT standard
- Unique token identifier: uint
- Non-fungible token name: digital-collectible

### Royalty System
- Basis points system (1 basis point = 0.01%)
- Maximum royalty: 20% (2000 basis points)
- Automatic distribution on marketplace sales

### Batch Operations
- Maximum batch mint: 10 tokens
- Maximum batch authorize: 50 minters

### String Limits
- Token name: 64 ASCII characters
- Token description: 256 ASCII characters
- Token category: 256 ASCII characters
- Token attributes: 512 ASCII characters
- Metadata base URI: 256 ASCII characters
- Transfer memo: 34 bytes