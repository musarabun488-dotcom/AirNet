AirNet is a decentralized blockchain-based air quality monitoring system built on Stacks using Clarity smart contracts. The system enables verification and tracking of pollution levels through a network of registered monitoring stations, providing transparent and tamper-proof environmental data.

## Features

### Core Functionality
- **Monitoring Station Registration**: Authorized entities can register air quality monitoring stations
- **Real-time Data Recording**: Stations can submit air quality readings with timestamps
- **Pollution Level Verification**: Automatic categorization of air quality levels (Good, Moderate, Unhealthy, Hazardous)
- **Historical Data Access**: Query past air quality measurements for any location
- **Station Management**: Enable/disable monitoring stations and manage their status

### Data Types Tracked
- **PM2.5 Levels**: Fine particulate matter measurements
- **PM10 Levels**: Coarse particulate matter measurements  
- **NO2 Levels**: Nitrogen dioxide concentrations
- **O3 Levels**: Ozone concentrations
- **CO Levels**: Carbon monoxide measurements
- **SO2 Levels**: Sulfur dioxide concentrations

### Air Quality Index (AQI) Categories
- **Good (0-50)**: Air quality is satisfactory
- **Moderate (51-100)**: Air quality is acceptable for most people
- **Unhealthy for Sensitive Groups (101-150)**: Members of sensitive groups may experience health effects
- **Unhealthy (151-200)**: Everyone may begin to experience health effects
- **Very Unhealthy (201-300)**: Health warnings of emergency conditions
- **Hazardous (301+)**: Health alert - everyone may experience serious health effects

## Smart Contract Architecture

### Main Contract: `air-quality-monitor.clar`
The core contract handles all air quality monitoring functionality including:
- Station registration and management
- Data recording and validation
- Air quality level calculations
- Historical data storage
- Access control for authorized operations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation
1. Clone this repository
2. Navigate to the AirNet directory
3. Run `clarinet check` to validate contracts
4. Use `clarinet test` to run the test suite

### Usage

#### Register a Monitoring Station
```clarity
(contract-call? .air-quality-monitor register-station u1 "Downtown Station" "Main St & 1st Ave")
```

#### Submit Air Quality Reading
```clarity
(contract-call? .air-quality-monitor submit-reading u1 u45 u78 u25 u30 u15 u10)
```

#### Get Current Air Quality
```clarity
(contract-call? .air-quality-monitor get-station-info u1)
```

## Project Structure

```
AirNet/
├── contracts/
│   └── air-quality-monitor.clar    # Main smart contract
├── tests/
│   └── air-quality-monitor_test.ts # Contract tests
├── settings/
│   ├── Devnet.toml                # Development network settings
│   ├── Testnet.toml               # Testnet configuration
│   └── Mainnet.toml               # Mainnet configuration
├── docs/                          # Documentation files
├── Clarinet.toml                  # Project configuration
└── README.md                      # This file
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run `clarinet check` to ensure validity
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Environmental Impact

AirNet contributes to environmental monitoring and awareness by:
- Providing transparent air quality data
- Enabling community-driven environmental monitoring
- Supporting public health initiatives
- Facilitating data-driven environmental policy decisions

---

Built with ❤️ for a cleaner, more transparent world.