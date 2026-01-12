# Sanctuary iOS App Design Plan

## Overview

Design an iOS app that integrates with the Sanctuary Bitcoin wallet coordinator via its mobile gateway API. The app will provide a secure, intuitive interface for managing Bitcoin wallets, viewing transactions, and signing transactions using hardware wallets through Bluetooth, NFC, QR codes, and file import/export.

---

## Sanctuary Architecture Understanding

### Backend Services
- **Mobile Gateway** (port 4000): JWT-authenticated REST API with rate limiting
- **WebSocket**: Real-time updates for transactions, balance changes, block notifications
- **Push Notifications**: APNs support for transaction alerts

### API Capabilities (via Gateway)
- Authentication (login, register, profile)
- Wallet management (list, create, view, stats)
- Device/hardware wallet registration
- Transaction viewing and address generation
- UTXO and address management
- Label management (CRUD)
- Price data (multi-currency, multi-provider)

### Gateway Security Features
- JWT Bearer token authentication
- Rate limiting (60 req/min default, 5 login/15min)
- Route whitelisting (blocks admin/backup/user management)
- TLS required

### Current Real-time Capabilities
- **WebSocket Events**: Transaction, Balance, Confirmation, Sync, Block, NewBlock, Mempool
- **Push Notifications**: APNs (iOS) and FCM (Android) via gateway
- **Event Flow**: Backend detects tx → emits WebSocket event → Gateway receives → sends push to registered devices

### Gaps Requiring Sanctuary Backend Changes

The following endpoints exist in the backend but are **NOT whitelisted** in the mobile gateway:

| Missing Endpoint | Purpose |
|-----------------|---------|
| `POST /wallets/:id/transactions/create` | Build unsigned PSBT |
| `POST /wallets/:id/transactions/estimate` | Preview fees before signing |
| `POST /wallets/:id/transactions/broadcast` | Broadcast signed tx |
| `POST /wallets/:id/psbt/create` | Alternative PSBT creation |
| `POST /wallets/:id/psbt/broadcast` | Broadcast signed PSBT |
| `GET /devices` | List hardware wallets |
| `POST /devices` | Register hardware wallet |
| `PATCH /devices/:id` | Update device |
| `DELETE /devices/:id` | Remove device |

**WebSocket Limitation**: Gateway does not relay WebSocket to mobile - only push notifications available.

---

## Required Sanctuary Backend Enhancements

### 1. Gateway Route Whitelist Additions
File: `gateway/src/routes/proxy.ts`

```typescript
// Transaction building & broadcasting
'POST /api/v1/wallets/:id/transactions/create',
'POST /api/v1/wallets/:id/transactions/estimate',
'POST /api/v1/wallets/:id/transactions/broadcast',
'POST /api/v1/wallets/:id/psbt/create',
'POST /api/v1/wallets/:id/psbt/broadcast',

// Hardware wallet device management
'GET /api/v1/devices',
'POST /api/v1/devices',
'PATCH /api/v1/devices/:id',
'DELETE /api/v1/devices/:id',
```

### 2. WebSocket Relay for Mobile (Optional)
Add WebSocket proxy capability to gateway:
- File: `gateway/src/services/websocketRelay.ts` (new)
- Authenticate mobile WebSocket connections via JWT
- Relay wallet-specific events to subscribed mobile clients

### 3. Enhanced Push Notification Events
Add new push event types in `gateway/src/services/push/`:
- `transaction.broadcast.success` - When broadcast succeeds
- `transaction.broadcast.failed` - When broadcast fails
- `psbt.signing.required` - For multisig when co-signer action needed

### 4. Rate Limit Adjustments
Consider mobile-specific rate limits:
- Transaction creation: 10/min
- Transaction broadcast: 5/min
- Device registration: 3/hour

### 5. Mobile Permissions System (Per-User, Per-Wallet)

Add granular permission controls for mobile app access, configurable from the web interface.

#### Permission Model
```typescript
interface MobilePermission {
  id: string;
  userId: string;
  walletId: string | null;  // null = applies to all wallets
  permissions: {
    view: boolean;          // View balance, transactions, addresses
    receive: boolean;       // Generate new addresses
    send: boolean;          // Create and broadcast transactions
    manageDevices: boolean; // Add/remove hardware wallets
  };
  sendLimits?: {
    maxPerTransaction: number;  // Max sats per transaction
    dailyLimit: number;         // Max sats per day
    requireWebApproval: boolean; // Require confirmation from web UI
  };
  timeRestrictions?: {
    enabled: boolean;
    allowedDays: number[];      // 0=Sunday, 1=Monday, ..., 6=Saturday
    startTime: string;          // "09:00" in user's timezone
    endTime: string;            // "17:00"
    timezone: string;           // e.g., "America/New_York"
  };
  locationRestrictions?: {
    enabled: boolean;
    mode: 'allowlist' | 'blocklist';
    ipRanges?: string[];        // CIDR notation: ["192.168.1.0/24"]
    countries?: string[];       // ISO country codes: ["US", "CA"]
    requireVPN: boolean;
  };
  approvalWorkflow?: {
    enabled: boolean;
    thresholdSats: number;      // Transactions above this need approval
    approvers: string[];        // User IDs who can approve
    expiresAfterMinutes: number;
    notifyVia: ('push' | 'telegram' | 'email')[];
  };
  enabled: boolean;
  expiresAt?: Date;
}
```

#### Permission Hierarchy
1. **Global default**: User sets default mobile permissions for all wallets
2. **Per-wallet override**: Specific wallets can have stricter or looser permissions
3. **Most restrictive wins**: If global says "no send" but wallet allows, "no send" applies

#### Example Configurations
| Scenario | Config |
|----------|--------|
| View-only mobile | `view: true, receive: false, send: false` |
| Receive-only | `view: true, receive: true, send: false` |
| Limited send | `sendLimits: { maxPerTransaction: 100000, dailyLimit: 500000 }` |
| Business hours only | `timeRestrictions: { allowedDays: [1,2,3,4,5], startTime: "09:00", endTime: "17:00" }` |
| Office network only | `locationRestrictions: { mode: "allowlist", ipRanges: ["10.0.0.0/8"] }` |
| US/Canada only | `locationRestrictions: { mode: "allowlist", countries: ["US", "CA"] }` |
| Multi-sig approval | `approvalWorkflow: { thresholdSats: 1000000, approvers: ["user2", "user3"] }` |

#### New Backend Components

**Database**: New tables (mobile_permissions, mobile_permission_approvers, pending_transaction_approvals, mobile_audit_log)

**New API Endpoints** (web-only):
- `GET/POST/PATCH/DELETE /api/v1/mobile-permissions` - CRUD for permissions
- `GET /api/v1/mobile-permissions/audit-log` - View mobile action history
- `POST/DELETE /api/v1/mobile-permissions/:id/approvers` - Manage approvers
- `GET /api/v1/pending-approvals` - List pending transaction approvals
- `POST /api/v1/pending-approvals/:id/approve|reject` - Handle approvals

**Mobile-accessible Endpoints** (via gateway):
- `GET /api/v1/mobile/permissions` - Get own effective permissions
- `GET /api/v1/mobile/pending-approvals` - Get status of own pending approvals

**Gateway Middleware**: `checkMobilePermissions.ts`
- Permission checking with specific error codes
- Time restriction validation
- Location/IP restriction with GeoIP lookup
- Spending limit enforcement
- Audit logging

**Gateway Service**: `approvalWorkflowService.ts`
- Creates pending approvals
- Sends notifications to approvers
- Handles expiration
- Broadcasts on approval

**Web UI**: Settings → Mobile Access
- Permission configuration (basic + time + location + approval)
- Per-wallet overrides
- Approver management
- Mobile activity log
- Pending approvals dashboard

#### iOS App Changes
- Handle 403 errors with specific codes (PERMISSION_DENIED, TIME_RESTRICTED, LOCATION_RESTRICTED, AMOUNT_EXCEEDED, DAILY_LIMIT_EXCEEDED, APPROVAL_REQUIRED)
- Show permission badges ("View Only", "Limited", "Business Hours Only")
- Display spending limits and remaining daily allowance
- Show time restrictions with countdown
- Pending approval status with notifications

---

## iOS App Architecture

### Tech Stack (Confirmed)
- **UI Framework**: SwiftUI
- **Minimum iOS**: iOS 17+ (enables SwiftData, latest SwiftUI features, Observation framework)
- **Device Support**: Universal (iPhone + iPad with adaptive layouts)
- **Architecture**: MVVM with Observation framework (iOS 17 native)
- **Networking**: URLSession with async/await
- **Local Storage**: SwiftData for offline caching and persistence
- **Security**: Keychain for JWT storage, CryptoKit for local encryption
- **Signing Methods**: All methods (Bluetooth, NFC, QR Code, File) with equal priority
- **Offline Mode**: View-only (cached wallets, transactions, addresses viewable offline)
- **Networks**: Mainnet + Testnet/Signet support with settings toggle

### Security Features

#### Authentication & Access Control
1. **Face ID / Touch ID** - Biometric authentication to unlock app
2. **Passcode Fallback** - 6-digit PIN when biometrics unavailable
3. **Auto-lock** - Configurable timeout (immediate, 1min, 5min, 15min)
4. **Secure JWT Storage** - Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
5. **Session Management** - Token refresh, secure logout (clear all sensitive data)
6. **Jailbreak Detection** - Warn users on compromised devices
7. **Screenshot Prevention** - Blur sensitive screens in app switcher
8. **Clipboard Protection** - Auto-clear copied addresses/amounts after timeout

#### Network Security
1. **Certificate Pinning** - Pin gateway's TLS certificate
2. **No HTTP Fallback** - Enforce HTTPS only
3. **Request Signing** - Optional HMAC for request integrity

---

## Hardware Wallet Signing Methods

Since iOS doesn't support WebUSB/WebHID/WebSerial, we need alternative approaches:

### 1. Bluetooth Low Energy (BLE)
**Supported Devices**: Ledger Nano X, Trezor Safe 3/5/7, ColdCard Mk4, Jade

**Implementation**:
- CoreBluetooth framework for BLE communication
- Implement device-specific protocols (Ledger APDU, Trezor protobuf)
- Background BLE for signing workflows
- Device pairing flow with secure bonding

**Flow**:
1. Scan for compatible devices
2. Pair and bond (one-time)
3. Send PSBT to device via BLE
4. User confirms on hardware wallet screen
5. Receive signed PSBT
6. Broadcast via gateway

### 2. NFC (Near Field Communication)
**Supported Devices**: ColdCard Mk4, Keystone, Foundation Passport, Tapsigner

**Implementation**:
- Core NFC framework
- NDEF message exchange for PSBT
- UR (Uniform Resources) encoding for larger payloads

**Flow**:
1. Create PSBT in app
2. Tap NFC-enabled hardware wallet
3. Wallet reads PSBT, signs offline
4. Tap again to retrieve signature
5. Broadcast via gateway

### 3. QR Code Signing (Air-Gapped)
**Supported Devices**: All air-gapped wallets (ColdCard, Keystone, Passport, Jade, SeedSigner)

**Implementation**:
- AVFoundation for camera scanning
- Animated QR display for large PSBTs (BBQr or UR format)
- BC-UR (Blockchain Commons Uniform Resources) encoding

**Flow**:
1. Create PSBT in app
2. Display as animated QR sequence
3. Scan with hardware wallet camera
4. Sign on device
5. Scan signed PSBT QR from device
6. Broadcast via gateway

### 4. SD Card / File Import-Export
**Supported Devices**: ColdCard, Passport, any PSBT-compatible wallet

**Implementation**:
- UIDocumentPickerViewController for file selection
- Files app integration
- Support .psbt and .txn file formats

**Flow**:
1. Export unsigned PSBT to Files app
2. Transfer to hardware wallet SD card
3. Sign on device
4. Import signed PSBT from SD card
5. Broadcast via gateway

---

## App Screens & Features

### Onboarding
- Welcome/intro screens
- Server connection setup (gateway URL)
- Login / Registration
- Biometric enrollment
- Passcode setup

### Dashboard (Home)
- Total portfolio balance (BTC + fiat)
- Wallet list with balances
- Recent transactions
- Quick actions (Send, Receive, Scan)
- Price chart widget
- Push notification status

### Wallet Detail
- Balance (confirmed/unconfirmed)
- Transaction history with filtering
- Address list (receive/change)
- UTXO management view
- Wallet settings

### Receive
- Generate new address
- QR code display
- Address copy with confirmation
- Share address via system sheet
- Address labels

### Send / Transaction Builder
- Address input (paste, scan QR, contacts)
- Amount input (BTC/sats toggle, fiat conversion)
- Fee selection (priority levels)
- Coin selection (optional advanced)
- PSBT preview
- Signing method selection
- Hardware wallet signing flow

### Hardware Wallets
- Device list
- Add device (Bluetooth scan, manual)
- Device details
- Connection status
- Remove device

### Signing Flows
- Bluetooth signing screen
- NFC tap interface
- QR display/scan interface
- File picker interface
- Signing progress indicator
- Success/failure states

### Settings
- Profile & preferences
- Security settings (biometrics, passcode, auto-lock)
- Network settings (gateway URL, testnet toggle)
- Push notifications configuration
- Theme selection (match Sanctuary's 14 themes)
- Currency preference
- About & version info

### Notifications
- Transaction received alerts
- Transaction confirmed alerts
- Price alerts (optional)
- Deep linking to transaction details

---

## Project Structure

```
sanctuary-ios/
├── App/
│   ├── SanctuaryApp.swift
│   └── AppDelegate.swift (push notifications)
├── Core/
│   ├── Network/
│   │   ├── APIClient.swift
│   │   ├── WebSocketClient.swift
│   │   ├── Endpoints.swift
│   │   └── Models/
│   ├── Security/
│   │   ├── KeychainService.swift
│   │   ├── BiometricAuth.swift
│   │   ├── SecureStorage.swift
│   │   └── JailbreakDetection.swift
│   ├── Signing/
│   │   ├── SigningCoordinator.swift
│   │   ├── Bluetooth/
│   │   │   ├── BLEManager.swift
│   │   │   ├── LedgerBLE.swift
│   │   │   └── TrezorBLE.swift
│   │   ├── NFC/
│   │   │   └── NFCSigningManager.swift
│   │   ├── QRCode/
│   │   │   ├── QRGenerator.swift
│   │   │   ├── QRScanner.swift
│   │   │   └── UREncoder.swift
│   │   └── File/
│   │       └── PSBTFileManager.swift
│   └── Storage/
│       ├── LocalCache.swift
│       └── Models/
├── Features/
│   ├── Onboarding/
│   ├── Dashboard/
│   ├── Wallet/
│   ├── Send/
│   ├── Receive/
│   ├── HardwareWallets/
│   ├── Signing/
│   └── Settings/
├── Shared/
│   ├── Components/
│   ├── Extensions/
│   └── Utilities/
└── Resources/
    ├── Assets.xcassets
    ├── Localizable.strings
    └── Info.plist
```

---

## Dependencies (Swift Packages)

1. **Bitcoin Libraries**
   - `swift-bitcoin` or `BitcoinKit` - PSBT parsing, address validation
   - `URKit` - Blockchain Commons UR encoding

2. **Networking**
   - Native URLSession (no external dependency needed)
   - `Starscream` - WebSocket client (or native URLSessionWebSocketTask)

3. **Security**
   - Native Keychain Services
   - Native CryptoKit
   - `IOSSecuritySuite` - Jailbreak detection

4. **UI**
   - Native SwiftUI
   - `CodeScanner` - QR code scanning (or AVFoundation directly)

---

## Implementation Phases

### Phase 1: Foundation
- Project setup with SwiftUI
- Core networking layer (APIClient, JWT handling)
- Keychain integration for secure storage
- Basic authentication flow (login/register)
- Biometric authentication

### Phase 2: Core Wallet Features
- Dashboard with wallet list
- Wallet detail view
- Transaction history
- Address generation and display
- Receive flow with QR codes

### Phase 3: Hardware Wallet Integration
- Bluetooth device scanning and pairing
- PSBT creation and parsing
- QR code signing flow (display + scan)
- NFC signing flow
- File import/export

### Phase 4: Transaction Building
- Send flow UI
- Address validation
- Fee estimation
- PSBT building
- Signing coordinator integration

### Phase 5: Real-time & Notifications
- WebSocket connection
- Push notification registration
- Transaction alerts
- Balance update streaming

### Phase 6: Polish & Security Hardening
- All security features (auto-lock, screenshot protection, etc.)
- Theme system
- Offline mode handling
- Error handling and edge cases
- Accessibility
- Localization

---

## Confirmed Decisions

| Decision | Choice |
|----------|--------|
| UI Framework | SwiftUI |
| Minimum iOS Version | iOS 17+ |
| Device Support | Universal (iPhone + iPad) |
| Hardware Wallet Signing | All methods (Bluetooth, NFC, QR, File) |
| Offline Mode | View-only caching |
| Networks | Mainnet + Testnet/Signet |

---

## Verification Plan

1. **Unit Tests**: Network layer, PSBT handling, security utilities
2. **UI Tests**: Critical flows (login, send, receive)
3. **Integration Tests**: Gateway API connectivity
4. **Hardware Testing**: Physical device testing for BLE, NFC, QR
5. **Security Audit**: Review keychain usage, data at rest, network security

---

# Task List

## Phase 0: Sanctuary Backend Enhancements (Required)

### Gateway Whitelist Updates
- [ ] Update gateway/src/routes/proxy.ts whitelist with transaction endpoints
- [ ] Update gateway/src/routes/proxy.ts whitelist with device management endpoints
- [ ] Configure mobile-specific rate limits for transaction endpoints

### Push Notification Enhancements
- [ ] Add transaction.broadcast.success push event type
- [ ] Add transaction.broadcast.failed push event type
- [ ] Add psbt.signing.required push event type (for multisig)

### Mobile Permissions System - Core
- [ ] Create Prisma migration for mobile_permissions table
- [ ] Create Prisma migration for mobile_permission_approvers table
- [ ] Create Prisma migration for pending_transaction_approvals table
- [ ] Create Prisma migration for mobile_audit_log table
- [ ] Create server/src/models/mobilePermission.ts
- [ ] Create server/src/repositories/mobilePermissionRepository.ts
- [ ] Create server/src/services/mobilePermissionService.ts
- [ ] Create server/src/api/mobilePermissions.ts (web-only endpoints)
- [ ] Create gateway/src/middleware/checkMobilePermissions.ts
- [ ] Add daily spending tracker to Redis
- [ ] Create GET /api/v1/mobile/permissions endpoint (for app to query its permissions)

### Mobile Permissions System - Time Restrictions
- [ ] Add time restriction fields to Prisma schema
- [ ] Implement timezone-aware time checking in gateway middleware
- [ ] Add time restriction UI to web frontend

### Mobile Permissions System - Location Restrictions
- [ ] Add location restriction fields to Prisma schema
- [ ] Integrate MaxMind GeoIP database (or similar)
- [ ] Implement IP range checking (CIDR)
- [ ] Implement country code checking
- [ ] Add location restriction UI to web frontend

### Mobile Permissions System - Approval Workflow
- [ ] Create server/src/services/approvalWorkflowService.ts
- [ ] Create server/src/api/pendingApprovals.ts
- [ ] Implement approval notification via push/telegram/email
- [ ] Implement approval expiration job
- [ ] Create gateway/src/services/approvalWorkflowService.ts
- [ ] Create GET /api/v1/mobile/pending-approvals endpoint
- [ ] Add pending approvals dashboard to web frontend
- [ ] Add approver management UI to web frontend

### Mobile Permissions System - Audit & UI
- [ ] Implement audit logging in gateway middleware
- [ ] Create GET /api/v1/mobile-permissions/audit-log endpoint
- [ ] Add mobile permissions UI to web frontend (Settings → Mobile Access)
- [ ] Add mobile activity log viewer to web frontend

### Optional Enhancements
- [ ] Create gateway/src/services/websocketRelay.ts for real-time streaming
- [ ] Add web approval flow for transactions exceeding limits

### Testing & Deployment
- [ ] Write unit tests for permission checking logic
- [ ] Write integration tests for gateway middleware
- [ ] Test gateway changes with mobile API client
- [ ] Deploy updated backend and gateway

## Phase 1: Foundation
- [ ] Create Xcode project with SwiftUI lifecycle
- [ ] Configure project for iOS 17+ universal deployment
- [ ] Add Swift Package dependencies (BitcoinKit, URKit, IOSSecuritySuite)
- [ ] Create Core/Network/APIClient.swift with async/await
- [ ] Create Core/Network/Endpoints.swift with gateway routes
- [ ] Create Core/Network/Models/ for API response types
- [ ] Create Core/Network/Models/MobilePermission.swift
- [ ] Create Core/Security/KeychainService.swift
- [ ] Create Core/Security/BiometricAuth.swift (Face ID/Touch ID)
- [ ] Create Core/Security/SecureStorage.swift
- [ ] Create Core/Permissions/PermissionManager.swift
- [ ] Implement permission fetching on login
- [ ] Create Features/Onboarding/WelcomeView.swift
- [ ] Create Features/Onboarding/ServerSetupView.swift
- [ ] Create Features/Onboarding/LoginView.swift
- [ ] Create Features/Onboarding/RegisterView.swift
- [ ] Create Features/Onboarding/BiometricEnrollmentView.swift
- [ ] Create Features/Onboarding/PasscodeSetupView.swift
- [ ] Implement JWT token storage and refresh logic
- [ ] Add Info.plist entries for Face ID usage description

## Phase 2: Core Wallet Features
- [ ] Create Core/Storage/LocalCache.swift with SwiftData
- [ ] Create SwiftData models (Wallet, Transaction, Address, UTXO)
- [ ] Create Features/Dashboard/DashboardView.swift
- [ ] Create Features/Dashboard/WalletListView.swift
- [ ] Create Features/Dashboard/RecentTransactionsView.swift
- [ ] Create Features/Dashboard/QuickActionsView.swift (respect permissions)
- [ ] Create Features/Wallet/WalletDetailView.swift
- [ ] Create Features/Wallet/TransactionHistoryView.swift
- [ ] Create Features/Wallet/AddressListView.swift
- [ ] Create Features/Wallet/UTXOListView.swift
- [ ] Create Shared/Components/PermissionBadgeView.swift ("View Only", "Limited", etc.)
- [ ] Create Features/Receive/ReceiveView.swift (check receive permission)
- [ ] Create Features/Receive/AddressQRView.swift
- [ ] Create Shared/Components/QRCodeView.swift
- [ ] Create Shared/Components/BitcoinAmountView.swift
- [ ] Implement WebSocket connection for real-time updates
- [ ] Add offline data caching with SwiftData

## Phase 3: Hardware Wallet Integration
- [ ] Create Core/Signing/SigningCoordinator.swift (protocol)
- [ ] Create Core/Signing/Bluetooth/BLEManager.swift
- [ ] Create Core/Signing/Bluetooth/LedgerBLE.swift
- [ ] Create Core/Signing/Bluetooth/TrezorBLE.swift
- [ ] Create Core/Signing/NFC/NFCSigningManager.swift
- [ ] Create Core/Signing/QRCode/QRGenerator.swift (animated UR)
- [ ] Create Core/Signing/QRCode/QRScanner.swift
- [ ] Create Core/Signing/QRCode/UREncoder.swift
- [ ] Create Core/Signing/File/PSBTFileManager.swift
- [ ] Create Features/HardwareWallets/DeviceListView.swift
- [ ] Create Features/HardwareWallets/AddDeviceView.swift
- [ ] Create Features/HardwareWallets/BluetoothScanView.swift
- [ ] Create Features/HardwareWallets/DeviceDetailView.swift
- [ ] Create Features/Signing/SigningMethodPickerView.swift
- [ ] Create Features/Signing/BluetoothSigningView.swift
- [ ] Create Features/Signing/NFCSigningView.swift
- [ ] Create Features/Signing/QRSigningView.swift
- [ ] Create Features/Signing/FileSigningView.swift
- [ ] Add Info.plist entries for Bluetooth, NFC, Camera permissions
- [ ] Add entitlements for NFC tag reading

## Phase 4: Transaction Building
- [ ] Create Features/Send/SendView.swift (check send permission first)
- [ ] Create Features/Send/AddressInputView.swift
- [ ] Create Features/Send/AmountInputView.swift (show spending limits if applicable)
- [ ] Create Features/Send/FeeSelectionView.swift
- [ ] Create Features/Send/CoinSelectionView.swift (advanced)
- [ ] Create Features/Send/PSBTPreviewView.swift
- [ ] Create Features/Send/TransactionConfirmView.swift
- [ ] Create Features/Send/SpendingLimitWarningView.swift
- [ ] Create Features/Send/TimeRestrictionWarningView.swift
- [ ] Create Features/Send/PendingApprovalView.swift
- [ ] Implement PSBT creation logic
- [ ] Implement address validation
- [ ] Implement fee estimation from gateway
- [ ] Implement permission check before sending (amount limits, daily limits)
- [ ] Implement time restriction checking with countdown display
- [ ] Handle 403 permission errors with specific error codes:
  - [ ] PERMISSION_DENIED handling
  - [ ] TIME_RESTRICTED handling (show when access resumes)
  - [ ] LOCATION_RESTRICTED handling
  - [ ] AMOUNT_EXCEEDED handling
  - [ ] DAILY_LIMIT_EXCEEDED handling (show reset time)
  - [ ] APPROVAL_REQUIRED handling (show pending status)
- [ ] Implement pending approval polling and push notification handling
- [ ] Integrate signing coordinator with send flow
- [ ] Implement transaction broadcast via gateway

## Phase 5: Real-time & Notifications
- [ ] Create App/AppDelegate.swift for push notifications
- [ ] Configure APNs in Xcode project
- [ ] Implement push device registration with gateway
- [ ] Create Core/Network/WebSocketClient.swift
- [ ] Implement transaction received notifications
- [ ] Implement transaction confirmed notifications
- [ ] Add deep linking to transaction details
- [ ] Create notification handling for background/foreground

## Phase 6: Polish & Security Hardening
- [ ] Create Core/Security/JailbreakDetection.swift
- [ ] Implement auto-lock with configurable timeout
- [ ] Implement screenshot prevention (blur in app switcher)
- [ ] Implement clipboard auto-clear
- [ ] Create Features/Settings/SettingsView.swift
- [ ] Create Features/Settings/SecuritySettingsView.swift
- [ ] Create Features/Settings/NetworkSettingsView.swift
- [ ] Create Features/Settings/ThemeSettingsView.swift
- [ ] Implement theme system (14 themes from Sanctuary)
- [ ] Add testnet/signet toggle in settings
- [ ] Implement certificate pinning
- [ ] Add accessibility labels and hints
- [ ] Add localization support
- [ ] Write unit tests for network layer
- [ ] Write unit tests for PSBT handling
- [ ] Write unit tests for security utilities
- [ ] Write UI tests for critical flows
- [ ] Perform security review
