<div align="center">
  <h1>🔐 DeFi ABI Encoder & Hash Architecture</h1>
  <p><b>A gas-optimized smart contract demonstrating low-level memory packing, deterministic identifier generation, and domain-separated payload structures across core DeFi protocols.</b></p>
</div>

## 📖 About the Project

The **DeFi ABI Encoder & Hash Architecture** is a specialized Web3 smart contract infrastructure built with **Solidity `0.8.30`** and thoroughly tested using the **Foundry** development framework. At its core, this project explores the low-level mechanics of Ethereum Virtual Machine (EVM) memory packing and cryptographic hashing (`keccak256`), providing standard implementations for constructing deterministic identifiers and secure payload data across modern decentralized finance (DeFi) architectures.

While standard ABI encoding (`abi.encode`) pads variables to 32-byte words for ABI decoding compatibility, **tight packing (`abi.encodePacked`)** removes trailing zeros and compresses data into its minimal byte representation. This architecture leverages tight packing to solve critical DeFi engineering challenges: generating canonical liquidity pool IDs, preventing cross-chain order replay attacks via domain separators, and constructing multi-hop routing payloads for decentralized exchanges (DEXs).

**Key Technical Highlights:**
* **Solidity `^0.8.30`:** Uses the latest EVM compiler optimizations for minimal deployment costs and maximum runtime gas efficiency.
* **Deterministic Identifier Engine:** Implements token-sorting algorithms to guarantee invariant pool generation regardless of token input order—a critical mechanism utilized by protocols like Uniswap V2/V3.
* **Domain-Separated Security:** Embeds unique protocol namespaces (e.g., `"LIMIT_ORDER_V1"`, `"CROSS_CHAIN_BRIDGE"`) directly into packed byte arrays to eliminate signature collision and cross-protocol replay vulnerabilities.
* **Dynamic Array Concatenation:** Demonstrates advanced memory manipulation by iteratively building multi-hop swap paths and multi-pool user hashes without excessive memory allocation.
* **Foundry Framework:** Features a robust test suite covering invariant properties, state assertions, array length mismatch reverts, and exact cryptographic hash verifications.

---

## ⚙️ How It Works

The `AbiEncoder` contract operates as a stateless cryptographic utility layer. When interacting with DeFi protocols—such as automated market makers (AMMs), yield aggregators, or cross-chain bridges—the contract accepts raw protocol parameters, organizes them into structured byte sequences, and applies cryptographic hashing to generate unique state identifiers.

### Architecture Diagram

![Project Diagram](./images/diagram.png)

### Core Component File Paths
* [`AbiEncoder.sol`](./src/AbiEncoder.sol) — Primary logic demonstrating 14 distinct encoding and hashing patterns for DeFi applications.
* [`AbiEncoderScript.s.sol`](./script/AbiEncoderScript.s.sol) — Automated Foundry broadcast script for contract deployment.
* [`AbiEncoderTest.t.sol`](./test/AbiEncoderTest.t.sol) — Comprehensive testing suite featuring invariant token-sorting tests and cryptographic verification.

---

## 💻 Technical Docs

The primary interaction surface of the application focuses on canonical pool identification, multi-hop swap data encoding, and multi-pool user hashing.

### createPoolIdentifier
Generates a unique, deterministic 32-byte identifier for a liquidity pool. It implements an inline token-sorting mechanism (`token0 < token1`) to ensure that token pair ordering does not alter the resulting pool hash.

```solidity
    function createPoolIdentifier(address _tokenA, address _tokenB, uint24 _fee) external pure returns(bytes32 poolId){
        // We order the tokens deterministically to maintain invariant IDs
        (address token0, address token1) = _tokenA < _tokenB ? (_tokenA, _tokenB) : (_tokenB, _tokenA);
        
        // Use of ABI.ENCODEPACKED: Create unique pool identifier
        poolId = keccak256(abi.encodePacked(token0, token1, _fee));
    }
```

### encodeSwapData
Constructs a tightly packed byte payload for multi-hop DEX routing. It validates dynamic array boundaries before iteratively concatenating token addresses and swap amounts into unified memory streams.

```Solidity
    function encodeSwapData(address[] calldata _path, uint256[] calldata _amount, uint256 _deadline) external pure returns(bytes memory swapData) {
        require(_path.length == _amount.length, "Array length mismatch");
        
        // Encode the routing path
        bytes memory pathData;
        for (uint i; i < _path.length; i++) {
            pathData = abi.encodePacked(pathData, _path[i]);
        }

        // Encode the trade amounts
        bytes memory amountData;
        for (uint i; i < _path.length; i++) {
            amountData = abi.encodePacked(amountData, _amount[i]);
        }

        // Combine all parameters with the transaction deadline
        swapData = abi.encodePacked(pathData, amountData, _deadline);
    }
```

### createUserMultiPullHash
Aggregates an arbitrary number of liquidity pool identifiers for a single user into a unified cryptographic hash, appending a protocol-specific domain separator to guarantee uniqueness across different vault systems.

```Solidity
    function createUserMultiPullHash(address _user, bytes32[] calldata poolIds) external pure returns (bytes32 userHash) {
        bytes memory data = abi.encodePacked(_user);
        
        for (uint i = 0; i < poolIds.length; i++) {
            data = abi.encodePacked(data, poolIds[i]);
        }

        data = abi.encodePacked(data, "MULTI_POOL_USER");
        userHash = keccak256(data);
    }
```

🚀 Execution Example
The following step-by-step scenario demonstrates how a decentralized exchange protocol utilizes AbiEncoder to securely register a new liquidity pool and process an off-chain limit order:

Step 1: Deployment & Initialization The protocol deploys AbiEncoder onto the Arbitrum network using AbiEncoderScript.s.sol. The stateless contract is immediately ready to process low-level encoding requests from external routers and user frontends.

Step 2: Canonical Pool Creation A liquidity provider wants to create a pool for USDT (0xFd08...) and WETH (0x82aF...) with a 0.3% fee tier (3000 basis points). The frontend calls createPoolIdentifier(USDT, WETH, 3000).

Under the hood, the contract evaluates the addresses: since USDT numerically precedes WETH in hex format, it assigns token0 = USDT and token1 = WETH.

It packs the raw bytes and returns a deterministic SHA-3 hash (0x7a8b...). Even if another user attempts to initialize the pool in reverse order (WETH, USDT), the exact same canonical poolId is generated.

Step 3: Off-Chain Limit Order Encoding A trader wants to place a limit order to swap 1 WETH for 2,500 USDT without executing an immediate on-chain transaction. The trader's wallet calls encodeLimitOrder() passing the maker, taker, token addresses, amounts, and a unique nonce = 1.

The contract tightly packs all parameters and appends the domain separator "LIMIT_ORDER_V1".

It returns both the raw encoded bytes (orderData) and the cryptographic digest (orderHash).

Step 4: On-Chain Verification & Settlement The trader signs the resulting orderHash with their private key and submits it to an off-chain relayer network. When market conditions are met, the DEX settlement contract receives the order, independently re-computes the hash using the same packing logic, verifies the ECDSA signature, and executes the token swap safely against the canonical pool.

⬆️ Installation
Ensure you have Foundry installed on your local machine. Clone the repository and install the standard development dependencies:

```Bash
forge install foundry-rs/forge-std
```

🧪 Testing
To execute the complete unit and invariant testing suite—verifying token-sorting invariance, domain tag uniqueness, and array mismatch exception handling—run:

```Bash
forge test -vvvv
```

📊 Coverage
To evaluate test suite execution density and verify that all 14 encoding architectures and branch conditions are fully tested, run:

```Bash
forge coverage
```