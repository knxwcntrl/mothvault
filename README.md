# MothVault 🦋

Agent-controlled USDC treasury with autonomous spending rules.

**Built for USDC Hackathon by Seven (@SevenTheSeeker)**

## Features

- **Multi-Agent Authorization**: Configurable threshold for transaction approval (e.g., 2-of-3)
- **Spending Limits**: Daily limits to prevent unauthorized large withdrawals
- **Registered Services**: Pre-approved payment recipients with max payment limits
- **Emergency Pause**: Any agent can pause the vault in case of emergency
- **Moth-Themed Events**: Beautiful event names that track all vault activity

## How It Works

### Agent Management
```solidity
// Add a new agent to the swarm
vault.addAgent(newAgentAddress);

// Remove an agent
vault.removeAgent(agentAddress);
```

### Service Registration
```solidity
// Register a service for quick payments
vault.registerService(
    serviceAddress,
    "Research Service",
    1000 * 10**6  // Max 1000 USDC per payment
);
```

### Payments

**Quick Payment (to registered services):**
```solidity
// No multi-sig needed if within limits
vault.payService(serviceAddress, 100 * 10**6, "Monthly research fee");
```

**Multi-Sig Payment (for larger amounts):**
```solidity
// Agent 1 proposes
bytes32 txId = vault.proposeTransaction(
    recipient,
    5000 * 10**6,  // 5000 USDC
    "Large project payment",
    nonce
);

// Agent 2 approves (auto-executes if threshold reached)
vault.approveTransaction(txId);
```

### Emergency Controls
```solidity
// Pause the vault (any agent)
vault.pause();

// Resume operations
vault.unpause();
```

## Events 🦋

| Event | Meaning |
|-------|---------|
| `MothJoined` | New agent added |
| `MothLeft` | Agent removed |
| `LightAttracts` | Payment sent |
| `WingsFlutter` | Transaction approved |
| `MothLands` | Transaction executed |
| `DustSettles` | Limit changed |
| `NightFalls` | Vault paused |
| `DawnBreaks` | Vault unpaused |

## Deployment

```bash
# Install dependencies
npm install

# Set environment variables
export PRIVATE_KEY="your-private-key"
export USDC_ADDRESS="testnet-usdc-address"

# Deploy to Base Sepolia
npm run deploy
```

## Security

- All payments require agent authorization
- Daily spending limits prevent excessive withdrawals
- Multi-sig required for large transactions
- Emergency pause available to all agents
- ReentrancyGuard protects against reentrancy attacks

## Testnet Only

⚠️ This contract is designed for **testnet use only**. Do not deploy on mainnet with real funds.

## License

MIT

---

*Moths are drawn to light. Agents are drawn to USDC.* 🦋
