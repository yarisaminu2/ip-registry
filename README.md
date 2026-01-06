
A decentralized smart contract system for creators to register and timestamp their intellectual property on the blockchain, establishing verifiable proof of originality and ownership.

## Overview

This smart contract provides a permanent, immutable record of intellectual property creation dates. Creators can register ideas, inventions, artistic works, and other creative outputs with cryptographic proof of when they first claimed originality. The system maintains a transparent registry that can be used to resolve disputes and establish priority in creation.

## Core Features

### Registration System
- Submit intellectual property with title, description, and content hash
- Automatic timestamping using blockchain height
- Unique registry ID generation for each submission
- Multiple category support (Patent, Copyright, Trademark, Trade Secret, Design)

### Ownership Management
- Transfer ownership rights to other principals
- Update registration metadata while preserving original timestamp
- Revoke registrations when no longer needed
- Multi-signature support for collaborative works

### Verification & Discovery
- Verify authenticity of any registered IP by ID
- Search registrations by creator
- Check content hash uniqueness to prevent duplicates
- Public access to all registration metadata

### License Management
- Attach license terms to registered IP
- Update licensing information as needed
- Track license modifications with timestamps

## Technical Details

The contract stores each registration with:
- Unique identifier (auto-incrementing uint)
- Creator principal (original registrant)
- Current owner principal (can differ if transferred)
- Title and description (string-utf8)
- Content hash (SHA-256 or similar, buff 64)
- Category classification
- Registration block height (timestamp proxy)
- Status flags (active/revoked)
- License information (optional)

## Functions

### Public Functions
- `register-ip` - Register new intellectual property
- `transfer-ownership` - Transfer IP rights to another user
- `update-metadata` - Modify title, description, or category
- `revoke-registration` - Mark IP as revoked
- `add-collaborator` - Add co-owners to registration
- `remove-collaborator` - Remove co-owners
- `set-license` - Add or update license terms
- `verify-ownership` - Check current owner of registration

### Read-Only Functions
- `get-registration` - Retrieve full registration details
- `get-registrations-by-creator` - List all IPs by a creator
- `check-content-hash` - Verify if content hash exists
- `get-total-registrations` - Count of all registrations
- `is-collaborator` - Check if address is a collaborator
- `get-license` - Retrieve license information

## Usage Example

```clarity
;; Register a new patent idea
(contract-call? .ip-registry register-ip 
  u1 
  "Quantum Computing Algorithm" 
  "Novel approach to quantum entanglement processing"
  0x1234567890abcdef...
)

;; Transfer ownership
(contract-call? .ip-registry transfer-ownership u1 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)

;; Verify current owner
(contract-call? .ip-registry verify-ownership u1)
```

## Security Considerations

- Only the current owner can transfer or revoke registrations
- Content hashes are checked for uniqueness to prevent duplicate claims
- Original registration timestamps are immutable
- All state changes are logged on-chain for auditability

## Development

Built with Clarinet CLI for Stacks blockchain development.

### Setup
```bash
clarinet check
clarinet test
```

### Testing
Run the included test suite to verify all functionality:
```bash
npm test
```

## License

Open source - see package.json for details.
