# Achievement Badge NFT Smart Contract

A decentralized credentialing system for issuing verifiable achievement badges as non-fungible tokens (NFTs) on the Stacks blockchain. This contract implements the Open Badges 2.0 specification for educational credentials and skill verification.

## Overview

This smart contract enables organizations to mint, transfer, and verify digital achievement badges on the blockchain. Each badge is an NFT with comprehensive metadata that includes achievement criteria, issuer information, skill tags, and cryptographic verification.

## Features

- **NFT-Based Credentials**: Each badge is a unique, non-fungible token with permanent on-chain records
- **Open Badges 2.0 Compliance**: Full compliance with the Open Badges specification for interoperability
- **Access Control**: Role-based authorization system for badge issuers
- **Comprehensive Metadata**: Rich badge information including descriptions, criteria, images, and skill levels
- **Transferable Badges**: Badge holders can transfer ownership to other principals
- **User Collections**: Automatic indexing of all badges earned by each user
- **Verification System**: Cryptographic hash verification for badge authenticity
- **Expiration Support**: Optional expiration timestamps for time-limited credentials

## Contract Structure

### Data Storage

**Non-Fungible Token**
- `achievement-badge`: The core NFT definition for badges

**Data Variables**
- `next-badge-id`: Counter for badge ID generation
- `badge-id-to-remove`: Temporary storage for badge removal operations

**Maps**
- `badge-metadata-registry`: Stores Open Badges 2.0 compliant metadata
- `badge-issuance-records`: Tracks issuance details and evidence
- `verified-badge-issuers`: Access control list for authorized issuers
- `user-badge-collection`: Index of badges owned by each user

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-BADGE-DOES-NOT-EXIST | Badge ID not found |
| u102 | ERR-DUPLICATE-BADGE-MINT | Badge already exists |
| u103 | ERR-INVALID-ISSUER-CREDENTIALS | Invalid issuer authorization |
| u104 | ERR-MISSING-REQUIRED-METADATA | Required metadata field is empty |
| u105 | ERR-INVALID-PRINCIPAL | Invalid principal address |
| u106 | ERR-INVALID-RECIPIENT | Invalid recipient address |

## Public Functions

### grant-issuer-privileges

Grants badge issuance privileges to a new principal.

**Parameters:**
- `new-issuer` (principal): The address to authorize as an issuer

**Authorization:** Contract deployer only

**Returns:** `(ok bool)` or error

```clarity
(contract-call? .achievement-badge grant-issuer-privileges 'SP1234...)
```

### revoke-issuer-privileges

Revokes badge issuance privileges from a principal.

**Parameters:**
- `issuer-to-revoke` (principal): The issuer address to revoke

**Authorization:** Contract deployer only

**Returns:** `(ok bool)` or error

```clarity
(contract-call? .achievement-badge revoke-issuer-privileges 'SP1234...)
```

### issue-achievement-badge

Mints a new achievement badge NFT with comprehensive metadata.

**Parameters:**
- `badge-recipient` (principal): Address receiving the badge
- `badge-name` (string-ascii 64): Name of the achievement
- `badge-description` (string-ascii 256): Detailed description
- `badge-image-uri` (string-ascii 256): URI to badge image
- `achievement-criteria` (string-ascii 256): Criteria for earning the badge
- `issuing-organization` (string-ascii 64): Name of issuing organization
- `issuer-website` (string-ascii 256): Issuer's website URL
- `skill-tags` (list 10 string-ascii 32): List of relevant skill tags
- `proficiency-level` (string-ascii 16): Skill level (e.g., "beginner", "expert")
- `expiration-timestamp` (optional uint): Block height when badge expires
- `supporting-evidence-url` (optional string-ascii 256): URL to evidence
- `cryptographic-verification-hash` (string-ascii 64): Hash for verification

**Authorization:** Authorized issuers only

**Returns:** `(ok uint)` with new badge ID or error

**Validations:**
- All required metadata fields must be non-empty
- Skill tags list must contain at least one valid tag
- Expiration timestamp must be in the future if provided
- Recipient must be a valid standard principal

### transfer-badge-ownership

Transfers badge ownership from one principal to another.

**Parameters:**
- `badge-identifier` (uint): The badge ID to transfer
- `current-owner` (principal): Current badge holder
- `new-owner` (principal): New badge holder

**Authorization:** Current badge owner only

**Returns:** `(ok bool)` or error

```clarity
(contract-call? .achievement-badge transfer-badge-ownership u1 tx-sender 'SP5678...)
```

## Read-Only Functions

### get-badge-metadata

Retrieves the complete metadata for a specific badge.

**Parameters:**
- `badge-identifier` (uint): The badge ID

**Returns:** Optional badge metadata object

### get-badge-issuance-details

Retrieves the issuance record for a specific badge.

**Parameters:**
- `badge-identifier` (uint): The badge ID

**Returns:** Optional issuance details object

### get-current-badge-holder

Returns the current owner of a badge NFT.

**Parameters:**
- `badge-identifier` (uint): The badge ID

**Returns:** Optional principal (badge owner)

### get-user-badge-collection

Retrieves all badges earned by a specific user.

**Parameters:**
- `user-principal` (principal): The user's address

**Returns:** Optional list of badge IDs (up to 100)

### check-issuer-authorization

Checks if a principal has issuer authorization.

**Parameters:**
- `principal-to-check` (principal): Address to check

**Returns:** Boolean (true if authorized)

### get-total-badges-issued

Returns the total number of badges issued.

**Returns:** uint (total badge count)

### get-complete-badge-information

Retrieves comprehensive information about a badge including metadata, issuance details, and current ownership.

**Parameters:**
- `badge-identifier` (uint): The badge ID

**Returns:** Object containing metadata, recipient info, and current owner