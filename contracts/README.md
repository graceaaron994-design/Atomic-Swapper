# ⚡ WattShare - Atomic Swap Smart Contract

## 🔄 Overview

**WattShare** is a Clarity smart contract that enables secure atomic swaps between STX and BTC using Hash Time Lock Contracts (HTLC). This implementation provides trustless cross-chain asset exchanges with built-in safety mechanisms.

## 🎯 What is an Atomic Swap?

Atomic swaps allow two parties to exchange cryptocurrencies across different blockchains without requiring a trusted third party. The swap either completes fully or fails completely - there's no middle ground.

## 🔐 HTLC Pattern

This contract implements Hash Time Lock Contracts with two key security features:

- **Hash Lock**: Requires knowledge of a secret to claim funds
- **Time Lock**: Ensures funds can be refunded after expiration

## ✨ Features

- 🔒 **Secure Hash Locks** - SHA256-based secret verification
- ⏰ **Time-Based Expiration** - Automatic refund capability
- 🔗 **Cross-Chain Ready** - Designed for STX ↔ BTC swaps
- 🛡️ **Protected State** - Prevents double-claiming and double-refunding
- 📊 **Status Tracking** - Real-time swap state monitoring

## 🚀 Core Functions

### Initiate a Swap

```clarity
(contract-call? .wattshare initiate-swap
  participant-principal
  amount-in-microstx
  hash-lock-buff32
  timelock-block-height)
```

**Parameters:**
- `participant`: The recipient's principal
- `amount`: STX amount in microstacks (1 STX = 1,000,000 microstacks)
- `hash-lock`: SHA256 hash of the secret
- `timelock`: Block height when refund becomes available

**Returns:** Unique swap ID

### Claim a Swap

```clarity
(contract-call? .wattshare claim-swap
  swap-id-buff32
  secret-buff32)
```

**Parameters:**
- `swap-id`: The unique identifier for the swap
- `secret`: The preimage that hashes to the hash-lock

**Requirements:**
- Must be called by the participant
- Secret must match the hash-lock
- Swap must not be expired

### Refund a Swap

```clarity
(contract-call? .wattshare refund-swap
  swap-id-buff32)
```

**Parameters:**
- `swap-id`: The unique identifier for the swap

**Requirements:**
- Must be called by the initiator
- Timelock must have expired
- Swap must not be claimed

## 📖 Usage Example

### Step 1: Alice Initiates (STX Chain)

```clarity
;; Alice creates a secret
(define-constant secret 0x1234567890abcdef...)

;; Alice generates hash-lock
(define-constant hash-lock (sha256 secret))

;; Alice initiates swap with Bob
(contract-call? .wattshare initiate-swap
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1000000  ;; 1 STX
  hash-lock
  u1000)    ;; Expires at block 1000
```

### Step 2: Bob Participates (BTC Chain)

Bob creates a corresponding HTLC on the Bitcoin network using the same hash-lock.

### Step 3: Alice Claims (BTC Chain)

Alice claims Bob's BTC by revealing the secret on the Bitcoin HTLC.

### Step 4: Bob Claims (STX Chain)

```clarity
;; Bob observes Alice's secret from Bitcoin blockchain
;; Bob claims Alice's STX using the revealed secret
(contract-call? .wattshare claim-swap
  swap-id
  secret)
```

## 🔍 Read-Only Functions

### Get Swap Details

```clarity
(contract-call? .wattshare get-swap swap-id)
```

### Check if Claimable

```clarity
(contract-call? .wattshare is-swap-claimable swap-id)
```

### Check if Refundable

```clarity
(contract-call? .wattshare is-swap-refundable swap-id)
```

### Verify Secret

```clarity
(contract-call? .wattshare verify-secret swap-id secret)
```

### Get Swap Status

```clarity
(contract-call? .wattshare get-swap-status swap-id)
```

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner |
| u101 | err-swap-not-found | Swap doesn't exist |
| u102 | err-swap-already-exists | Swap ID collision |
| u103 | err-invalid-secret | Secret doesn't match hash |
| u104 | err-swap-expired | Past timelock |
| u105 | err-swap-not-expired | Before timelock |
| u106 | err-swap-already-claimed | Already claimed |
| u107 | err-swap-already-refunded | Already refunded |
| u108 | err-invalid-amount | Amount must be > 0 |
| u109 | err-invalid-timelock | Timelock in the past |
| u110 | err-unauthorized | Wrong caller |

## 🛠️ Development Setup

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet new atomic-swapper
cd atomic-swapper
# Copy wattshare.clar to contracts/
# Copy Clarinet.toml configuration
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## 🔐 Security Considerations

1. **Secret Management**: Keep your secret secure until ready to claim
2. **Timelock Buffer**: Set adequate timelock to account for network delays
3. **Amount Verification**: Always verify swap amounts before initiating
4. **Hash Verification**: Double-check hash-lock matches between chains

## 📚 Learn More

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [HTLC Pattern Explained](https://en.bitcoin.it/wiki/Hash_Time_Locked_Contracts)
- [Atomic Swap Tutorial](https://academy.binance.com/en/articles/atomic-swaps-explained)

## 📄 License

MIT License - Feel free to use and modify

## 🤝 Contributing

Contributions welcome! Please open issues or submit PRs.

---

Built with ⚡ by the Stacks community
