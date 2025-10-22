# Bookmark Folder Burial Site Excavator

Unearths nested folders containing links you'll never click again.

## Overview

The Bookmark Folder Burial Site Excavator is a blockchain-based system built with Clarity smart contracts that tracks, manages, and archives digital bookmarks. This project addresses the universal problem of accumulating browser bookmarks that are organized into elaborate folder structures but never accessed again.

## System Description

This smart contract system provides a decentralized solution to monitor and analyze bookmark collection habits, offering transparency into the digital hoarding behavior that affects us all.

### Core Features

- **Bookmark Lifecycle Tracking**: Record creation dates, last access times, and folder depth for every bookmark
- **Folder Hierarchy Management**: Navigate and document deeply nested bookmark folder structures
- **Abandonment Detection**: Automatically identify bookmarks and folders that haven't been accessed in years
- **Organizational Pattern Analysis**: Track multiple failed attempts at creating the "perfect" taxonomy
- **Read Later Queue Monitoring**: Special handling for the infamous "Read Later" folders

## Smart Contracts

### 1. saved-for-later-heat-death-timer

Counts years since last accessed 'Read Later' folder.

**Purpose**: This contract serves as a permanent record of procrastination by tracking the elapsed time since bookmarks in "Read Later" folders were last accessed. It calculates the time differential between bookmark creation and current time, providing irrefutable evidence of good intentions gone awry.

**Key Functions**:
- Register new "Read Later" bookmarks with creation timestamps
- Calculate years of abandonment for each bookmark
- Generate abandonment reports and statistics
- Track aggregate metrics across all users

### 2. organizational-system-abandonment-log

Documents 12 failed attempts at bookmark taxonomy.

**Purpose**: This contract maintains a historical ledger of all organizational system attempts, capturing each iteration of folder structure redesigns, tagging experiments, and categorization philosophies that were eventually abandoned.

**Key Functions**:
- Log new organizational system attempts with detailed metadata
- Record system abandonment events and reasons
- Track the evolution of organizational approaches over time
- Provide historical analysis of repeated patterns

## Technical Stack

- **Language**: Clarity (Smart Contract Language for Stacks Blockchain)
- **Development Framework**: Clarinet
- **Testing**: Vitest
- **Blockchain**: Stacks

## Project Structure

```
Bookmark-Folder-Burial-Site-Excavator/
├── contracts/
│   ├── saved-for-later-heat-death-timer.clar
│   └── organizational-system-abandonment-log.clar
├── tests/
│   ├── saved-for-later-heat-death-timer.test.ts
│   └── organizational-system-abandonment-log.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- Node.js (v16 or higher)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/lokohamad310-svg/Bookmark-Folder-Burial-Site-Excavator.git
cd Bookmark-Folder-Burial-Site-Excavator
```

2. Install dependencies:
```bash
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
npm test
```

Launch Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Recording a New "Read Later" Bookmark

```clarity
(contract-call? .saved-for-later-heat-death-timer register-bookmark 
    "https://example.com/article" 
    "Interesting article I'll definitely read"
    u1234567890)
```

### Logging an Organizational System Attempt

```clarity
(contract-call? .organizational-system-abandonment-log log-system-attempt 
    "Alphabetical with subcategories by topic"
    "folders"
    u1)
```

### Checking Abandonment Duration

```clarity
(contract-call? .saved-for-later-heat-death-timer calculate-years-abandoned u1)
```

## Why Blockchain?

The immutable nature of blockchain technology ensures that your bookmark hoarding behavior is permanently recorded and cannot be denied or deleted when confronted with evidence of your digital packrat tendencies. Every abandoned folder, every unread article, every failed organizational system becomes part of an eternal ledger.

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests for:
- Additional tracking metrics
- New organizational pattern detection
- Enhanced abandonment analysis
- UI/UX improvements for the guilt dashboard

## License

This project is open source and available under the MIT License.

## Acknowledgments

- Created for all the digital hoarders who maintain thousands of bookmarks "just in case"
- Inspired by every "Read Later" folder created with sincere intentions
- Dedicated to the 12+ failed attempts at organizing bookmarks we've all experienced

## Support

For questions, issues, or existential crises regarding your bookmark accumulation habits, please open an issue on GitHub.

---

*"Bookmarking is easy. Reading is hard. Organizing is a myth."*
