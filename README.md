PatentX is a decentralized patent registry system built on the Stacks blockchain using Clarity smart contracts. It provides a secure, transparent, and immutable platform for timestamping and registering intellectual property, specifically designed for AI-related innovations and patents.

## Features

- **Immutable Timestamping**: Register patents with blockchain-verified timestamps
- **Decentralized Storage**: Store patent metadata on-chain with IPFS hash references
- **Ownership Verification**: Cryptographic proof of patent ownership
- **Transfer Mechanism**: Secure patent ownership transfers
- **Patent Search**: Query patents by ID, owner, or category
- **Status Tracking**: Monitor patent application status and updates
- **Fee Management**: Built-in fee structure for patent operations

## Core Functions

### Patent Registration
- Register new patents with metadata, descriptions, and IPFS content hashes
- Automatic timestamp verification using block height
- Unique patent ID generation

### Ownership Management
- Transfer patent ownership between addresses
- Verify current patent ownership
- Track ownership history

### Patent Queries
- Search patents by owner
- Retrieve patent details by ID
- List patents by category or status

### Administrative Features
- Update patent registry fees
- Manage system parameters
- Emergency controls for contract management

## Smart Contract Architecture

The PatentX system consists of a single main contract (`patent-registry.clar`) that handles:

- Patent data structures and storage
- Registration and validation logic
- Ownership transfer mechanisms
- Query and retrieval functions
- Administrative controls

## Data Structures

### Patent Record
Each patent contains:
- Unique patent ID
- Owner principal
- Patent title and description
- IPFS content hash
- Registration timestamp (block height)
- Category classification
- Current status
- Transfer history

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions
- IPFS node for content storage (optional)

### Installation

1. Clone the repository
2. Run `clarinet check` to verify contract syntax
3. Deploy to testnet or mainnet using Clarinet

### Usage Examples

```clarity
;; Register a new patent
(contract-call? .patent-registry register-patent 
  "AI-Powered Image Recognition System"
  "Revolutionary computer vision algorithm for real-time object detection"
  "QmXxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  "artificial-intelligence")

;; Transfer patent ownership
(contract-call? .patent-registry transfer-patent u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Query patent details
(contract-call? .patent-registry get-patent u1)
```

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Storage**: On-chain metadata, off-chain content via IPFS
- **Consensus**: Proof of Transfer (PoX)

## Security Features

- Input validation for all public functions
- Owner-only restrictions for sensitive operations
- Immutable patent records once registered
- Protection against common smart contract vulnerabilities

## Contributing

1. Fork the repository
2. Create a feature branch
3. Run `clarinet check` to validate changes
4. Submit a pull request

## License

This project is licensed under the MIT License.

## Contact

For questions or support, please open an issue in this repository.

---

*PatentX - Securing Innovation on the Blockchain*