# Decentralized Carpooling Rewards Smart Contract

## Overview

The Decentralized Carpooling Rewards Smart Contract is a blockchain-based system that incentivizes carpooling through a tokenized rewards mechanism. Users earn CarpoolReward (CPR) tokens by participating in carpooling activities as either drivers or passengers.

## Token Information

- **Token Name**: CarpoolReward
- **Symbol**: CPR
- **Decimals**: 6
- **Base Reward**: 1,000,000 micro-tokens (1 CPR token)

## Key Features

### User Management
- User registration system with reputation tracking
- Profile management including ride statistics and carbon credits
- Reputation scoring system based on completed rides

### Ride Management
- Create carpooling rides with origin/destination coordinates
- Join available rides as passengers
- Ride capacity management and validation
- Ride status tracking (active, completed, cancelled)

### Rewards System
- Distance-based token rewards
- Driver bonus multiplier (2x rewards)
- Automatic reward distribution upon ride completion
- Carbon credit tracking for environmental impact

### Validation System
- Ride completion validation with actual distance tracking
- Time-based validation windows
- Participant confirmation system

## Contract Constants

```clarity
BASE-REWARD: 1,000,000 (1 CPR token)
DRIVER-BONUS-MULTIPLIER: 2
DISTANCE-REWARD-RATE: 100 (tokens per km)
VALIDATION-WINDOW: 144 blocks (~24 hours)
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-NOT-AUTHORIZED | User not authorized for action |
| 101 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| 102 | ERR-RIDE-NOT-FOUND | Ride ID does not exist |
| 103 | ERR-RIDE-ALREADY-COMPLETED | Ride already completed |
| 104 | ERR-RIDE-ALREADY-CANCELLED | Ride already cancelled |
| 105 | ERR-INVALID-PARTICIPANT | Invalid participant for ride |
| 106 | ERR-RIDE-CAPACITY-EXCEEDED | Ride has reached maximum capacity |
| 107 | ERR-RIDE-NOT-ACTIVE | Ride is not in active status |
| 108 | ERR-INVALID-AMOUNT | Invalid amount provided |
| 109 | ERR-USER-NOT-REGISTERED | User not registered in system |
| 110 | ERR-USER-ALREADY-REGISTERED | User already registered |
| 111 | ERR-INVALID-COORDINATES | Invalid coordinate data |
| 112 | ERR-RIDE-ALREADY-JOINED | User already joined this ride |
| 113 | ERR-CANNOT-JOIN-OWN-RIDE | Driver cannot join their own ride |
| 114 | ERR-RIDE-NOT-STARTED | Ride has not started yet |
| 115 | ERR-VALIDATION-EXPIRED | Validation window has expired |

## Public Functions

### User Registration
- `register-user()`: Register a new user in the system

### Ride Management
- `create-ride(origin-lat, origin-lng, destination-lat, destination-lng, departure-time, max-passengers, distance-km)`: Create a new carpooling ride
- `join-ride(ride-id)`: Join an existing ride as a passenger
- `complete-ride(ride-id, actual-distance)`: Complete and validate a ride (driver only)
- `cancel-ride(ride-id)`: Cancel a ride before it starts (driver only)

### Token Operations
- `mint-tokens(recipient, amount)`: Mint new tokens (contract owner only)
- `transfer-tokens(recipient, amount)`: Transfer tokens between users

## Read-Only Functions

- `get-user-profile(user)`: Retrieve user profile information
- `get-token-balance(user)`: Get user's token balance
- `get-ride-details(ride-id)`: Get detailed ride information
- `is-ride-participant(ride-id, user)`: Check if user is a ride participant
- `get-ride-validation(ride-id)`: Get ride validation details
- `get-contract-stats()`: Get contract statistics
- `get-token-info()`: Get token information

## Data Structures

### User Profile
```clarity
{
    registered: bool,
    reputation-score: uint,
    total-rides-completed: uint,
    total-distance-traveled: uint,
    carbon-credits-earned: uint
}
```

### Ride Information
```clarity
{
    driver: principal,
    origin-lat: int,
    origin-lng: int,
    destination-lat: int,
    destination-lng: int,
    departure-time: uint,
    max-passengers: uint,
    current-passengers: uint,
    reward-per-passenger: uint,
    status: string-ascii,
    distance-km: uint,
    created-at: uint
}
```

### Ride Participant
```clarity
{
    joined-at: uint,
    confirmed: bool,
    completed: bool
}
```

## Usage Flow

### For Drivers
1. Register using `register-user()`
2. Create a ride using `create-ride()` with route details
3. Wait for passengers to join
4. Complete the ride using `complete-ride()` with actual distance
5. Receive token rewards with driver bonus

### For Passengers
1. Register using `register-user()`
2. Browse available rides using `get-ride-details()`
3. Join a ride using `join-ride()`
4. Participate in the carpooling trip
5. Receive token rewards upon ride completion

## Reward Calculation

### Driver Rewards
```
Driver Reward = Actual Distance × Distance Rate × Driver Multiplier
Driver Reward = Actual Distance × 100 × 2 tokens per km
```

### Passenger Rewards
```
Passenger Reward = Actual Distance × Distance Rate
Passenger Reward = Actual Distance × 100 tokens per km
```

## Security Features

- User registration requirement for all operations
- Ride capacity validation
- Owner-only token minting
- Driver authorization for ride completion
- Participant validation system
- Balance checks for token transfers

## Environmental Impact

The contract tracks carbon credits earned through carpooling, promoting environmental awareness and sustainable transportation practices.

## Development Notes

- Built for Stacks blockchain using Clarity smart contract language
- Uses block height for time-based operations
- Implements comprehensive error handling
- Designed for scalability and gas efficiency

## Contract Owner Functions

The contract owner (deployer) has special privileges for:
- Minting initial token supply
- System maintenance operations