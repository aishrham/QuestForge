# QuestForge 🎮⚔️

**A Decentralized Gaming Guild Treasury Protocol on Stacks Blockchain**

QuestForge is a trustless guild funding platform that connects adventurers (service providers) with sponsors (funders) through a collateralized quest system. Built on the Stacks blockchain, it enables transparent, automated payments for gaming guild services with built-in accountability mechanisms.

## Overview

QuestForge creates a marketplace where:
- **Adventurers** post quests (service requests) and stake collateral as commitment
- **Sponsors** fund quests they want to support
- **Guild Masters** maintain the protocol and earn commission
- Smart contracts automate payments and handle disputes through expiry mechanisms

---

## Key Features

### 🔒 Collateralized Commitments
Adventurers must stake at least 150% of the requested reward amount as equipment collateral, ensuring skin in the game.

### ⏰ Time-Bound Quests
Each quest has a time limit. If adventurers don't complete on time, sponsors can reclaim their funds plus the adventurer's collateral.

### 💰 Bonus System
Adventurers can offer bonus percentages to attract sponsors, with bonuses calculated automatically.

### 📊 Reputation Tracking
The protocol tracks statistics for all participants:
- Total quests completed
- Total rewards earned
- Total funding provided

### 🏛️ Guild Treasury
A small commission (default 2.5%) funds the guild treasury for protocol maintenance.

---

## How It Works

### For Adventurers (Service Providers)

1. **Post a Quest**: Define your service, reward amount, bonus percentage, and time commitment
2. **Stake Collateral**: Lock up at least 150% of the reward as equipment stake
3. **Wait for Sponsor**: Your quest becomes available for sponsors to fund
4. **Complete Quest**: Deliver the service within the time limit
5. **Claim Rewards**: Receive sponsor payment + bonus, get your collateral back

### For Sponsors (Funders)

1. **Browse Quests**: View available quests from adventurers
2. **Fund Quest**: Transfer the reward amount to activate the quest
3. **Monitor Progress**: Quest enters active state with expiry timer
4. **Receive Completion**: Get paid the reward + bonus if quest completes
5. **Claim Expired**: If time runs out, reclaim funds + adventurer's collateral

---

## Quest Lifecycle

```
┌─────────────┐
│  AVAILABLE  │ ← Adventurer posts quest + stakes collateral
└──────┬──────┘
       │ Sponsor funds quest
       ▼
┌─────────────┐
│   ACTIVE    │ ← Timer starts
└──────┬──────┘
       │
       ├─── Completed on time → ┌───────────┐
       │                         │ COMPLETED │
       │                         └───────────┘
       │
       └─── Time expired ─────→ ┌──────────┐
                                 │ EXPIRED  │
                                 └──────────┘
```

---

## Smart Contract Functions

### Read-Only Functions

#### `get-quest (quest-id uint)`
Retrieves all details about a specific quest.

#### `get-quest-index`
Returns the current quest counter.

#### `get-guild-commission`
Returns the current commission rate (in basis points).

#### `get-adventurer-quest-count (adventurer principal)`
Returns total quests posted by an adventurer.

#### `get-adventurer-total-rewards (adventurer principal)`
Returns total rewards earned by an adventurer.

#### `get-sponsor-total-funded (sponsor principal)`
Returns total amount funded by a sponsor.

#### `calculate-quest-reward (quest-id uint)`
Calculates total reward including bonus for a quest.

#### `is-quest-expired (quest-id uint)`
Checks if a quest has passed its expiry block.

### Public Functions

#### `post-quest`
```clarity
(post-quest 
  (reward-amount uint) 
  (equipment-staked uint) 
  (bonus-percentage uint) 
  (time-limit uint))
```
Creates a new quest. Requires staking at least 150% of reward amount.

**Parameters:**
- `reward-amount`: Base payment for quest completion
- `equipment-staked`: Collateral amount (≥ 1.5x reward)
- `bonus-percentage`: Incentive bonus in basis points (500 = 5%)
- `time-limit`: Duration in blocks before expiry

#### `sponsor-quest`
```clarity
(sponsor-quest (quest-id uint))
```
Funds an available quest, making it active.

#### `complete-quest`
```clarity
(complete-quest (quest-id uint))
```
Called by adventurer to mark quest complete and claim rewards. Automatically:
- Transfers reward + bonus to sponsor
- Pays guild commission
- Returns collateral to adventurer

#### `claim-expired-quest`
```clarity
(claim-expired-quest (quest-id uint))
```
Allows sponsor to reclaim funds + collateral if quest expires.

#### `cancel-quest-posting`
```clarity
(cancel-quest-posting (quest-id uint))
```
Allows adventurer to cancel unfunded quest and retrieve collateral.

#### `update-guild-commission`
```clarity
(update-guild-commission (new-commission uint))
```
Guild Master only. Updates commission rate (max 10%).

---

## Economic Model

### Collateral Requirements
- **Minimum Stake**: 150% of reward amount
- **Purpose**: Ensures adventurer commitment and provides recourse for sponsors

### Commission Structure
- **Default Rate**: 2.5% (250 basis points)
- **Maximum Rate**: 10% (1000 basis points)
- **Recipient**: Guild Master treasury

### Bonus Mechanics
- Specified in basis points (10000 = 100%)
- Example: 500 basis points = 5% bonus
- Paid from adventurer's reward to sponsor upon completion

### Example Economics

**Quest Setup:**
- Reward: 1,000 STX
- Equipment Stake: 1,500 STX (150%)
- Bonus: 5% (500 basis points)

**On Completion:**
- Total Reward: 1,050 STX (1,000 + 5% bonus)
- Guild Commission: 26.25 STX (2.5% of 1,050)
- Sponsor Receives: 1,023.75 STX
- Adventurer Gets Back: 1,500 STX (collateral)
- Net to Adventurer: 500 STX profit (1,000 - 26.25 - collateral returned)

**On Expiry:**
- Sponsor Reclaims: 1,500 STX (adventurer's collateral)
- Sponsor's Original Cost: 1,000 STX
- Sponsor's Profit: 500 STX

---

## Use Cases

### Gaming Guilds
- Fund players for in-game services
- Pay for achievement completions
- Reward tournament participation

### Esports Teams
- Performance-based payments
- Training milestone rewards
- Content creation bounties

### Play-to-Earn Communities
- Scholar programs
- Asset lending arrangements
- Yield farming cooperatives

### Service Marketplaces
- Coaching sessions
- Account boosting
- Strategy guide creation

---

## Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for transactions and staking
- Clarity smart contract deployment environment

### Deployment

1. Deploy the contract to Stacks blockchain:
```bash
clarinet contract publish questforge.clar
```

2. Initialize with guild master address

3. Start posting or sponsoring quests!

### Example Usage

**Post a Quest (Adventurer):**
```clarity
(contract-call? .questforge post-quest 
  u1000000  ;; 1 STX reward (in microSTX)
  u1500000  ;; 1.5 STX collateral
  u500      ;; 5% bonus
  u144)     ;; ~24 hours (144 blocks)
```

**Sponsor a Quest:**
```clarity
(contract-call? .questforge sponsor-quest u1)
```

**Complete a Quest:**
```clarity
(contract-call? .questforge complete-quest u1)
```

---

## Security Considerations

### Collateral Protection
The 150% minimum stake ensures sponsors have recourse if quests aren't completed.

### Time-Lock Mechanism
Expiry blocks prevent indefinite quest states and enable sponsor recovery.

### Access Controls
- Only adventurers can complete their own quests
- Only sponsors can claim expired quests
- Only guild master can update commission

### No Reentrancy
All state updates occur after transfers, following checks-effects-interactions pattern.

### Known Limitations
- No dispute resolution beyond expiry mechanism
- No partial completion tracking
- No quest modification after sponsorship
- Commission updates don't affect existing quests

---

## Contract Architecture

### Data Structures

**Quest Map:**
```clarity
{
  adventurer: principal,
  sponsor: (optional principal),
  reward-amount: uint,
  equipment-staked: uint,
  bonus-percentage: uint,
  time-limit: uint,
  state: uint,
  posted-at: uint,
  sponsored-at: (optional uint),
  completed-at: (optional uint),
  expiry-block: (optional uint)
}
```

**Quest States:**
- `0` - AVAILABLE: Posted, awaiting sponsor
- `1` - ACTIVE: Funded, in progress
- `2` - COMPLETED: Successfully finished
- `3` - EXPIRED: Time limit exceeded

### Statistics Tracking
- Per-adventurer quest counts and total rewards
- Per-sponsor funding totals
- Protocol-wide quest volume and treasury metrics

---

## Roadmap

- [ ] Multi-asset support (SIP-010 tokens)
- [ ] Quest templates and categories
- [ ] Reputation NFTs for top performers
- [ ] Dispute resolution mechanism
- [ ] Quest milestone tracking
- [ ] Bulk quest operations
- [ ] Guild governance token

---

## Contributing

Contributions are welcome! Please submit pull requests or open issues for:
- Bug fixes
- Feature suggestions
- Documentation improvements
- Security audits

---