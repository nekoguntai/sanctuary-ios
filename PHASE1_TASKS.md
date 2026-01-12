# Phase 1: iOS Foundation - Task List

## Overview
Set up the iOS project foundation including project structure, networking layer, security infrastructure, and authentication flows.

**Target**: Working app with login/logout, biometric auth, and connection to Sanctuary gateway.

---

## 1. Project Setup

### 1.1 Create Xcode Project
- [ ] Create new Xcode project "Sanctuary" with SwiftUI lifecycle
- [ ] Configure for iOS 17.0+ deployment target
- [ ] Enable Universal (iPhone + iPad) deployment
- [ ] Set bundle identifier (e.g., `com.sanctuary.wallet`)
- [ ] Configure app icons and launch screen placeholder
- [ ] Add `.gitignore` for Xcode/Swift projects

### 1.2 Project Structure
Create the following directory structure:
```
Sanctuary/
├── App/
│   ├── SanctuaryApp.swift
│   ├── AppDelegate.swift
│   └── AppState.swift
├── Core/
│   ├── Network/
│   ├── Security/
│   ├── Permissions/
│   └── Storage/
├── Features/
│   └── Onboarding/
├── Shared/
│   ├── Components/
│   ├── Extensions/
│   └── Utilities/
└── Resources/
    ├── Assets.xcassets
    └── Localizable.xcstrings
```

- [ ] Create App/ directory with entry point files
- [ ] Create Core/ directory structure
- [ ] Create Features/ directory structure
- [ ] Create Shared/ directory structure
- [ ] Create Resources/ directory

### 1.3 Swift Package Dependencies
Add the following packages via Swift Package Manager:

| Package | Purpose | URL |
|---------|---------|-----|
| IOSSecuritySuite | Jailbreak detection | `https://github.com/nicklockwood/iOSSecuritySuite` |

**Note**: Use native frameworks where possible:
- URLSession for networking (no Alamofire needed)
- Keychain Services for secure storage
- CryptoKit for encryption
- Combine/async-await for reactive patterns

- [ ] Add IOSSecuritySuite package
- [ ] Verify all packages resolve correctly

---

## 2. Core Networking Layer

### 2.1 API Configuration
**File**: `Core/Network/APIConfig.swift`

- [ ] Create APIConfig struct with:
  - Gateway base URL (configurable for dev/prod)
  - API version prefix (`/api/v1`)
  - Default timeout values
  - Retry configuration

### 2.2 API Client
**File**: `Core/Network/APIClient.swift`

- [ ] Create APIClient actor with async/await
- [ ] Implement request builder with:
  - HTTP method support (GET, POST, PATCH, DELETE)
  - JSON encoding/decoding
  - Bearer token injection
  - Custom headers (X-Platform: iOS, X-App-Version)
- [ ] Implement response handling:
  - Success (200-299)
  - Auth errors (401) → trigger re-auth
  - Permission errors (403) → parse error codes
  - Rate limiting (429) → exponential backoff
  - Server errors (500+) → retry logic
- [ ] Add request/response logging (debug builds only)

### 2.3 API Endpoints
**File**: `Core/Network/Endpoints.swift`

- [ ] Define Endpoint enum with all gateway routes:
  ```swift
  enum Endpoint {
      // Auth
      case login
      case refresh
      case logout
      case me
      case updatePreferences

      // Wallets
      case wallets
      case wallet(id: UUID)
      case syncWallet(id: UUID)

      // Transactions
      case transactions(walletId: UUID)
      case transaction(walletId: UUID, txId: UUID)

      // Addresses
      case addresses(walletId: UUID)
      case generateAddress(walletId: UUID)

      // UTXOs
      case utxos(walletId: UUID)

      // Labels
      case labels(walletId: UUID)
      case createLabel(walletId: UUID)
      case updateLabel(id: UUID)
      case deleteLabel(id: UUID)

      // Bitcoin
      case bitcoinStatus
      case fees

      // Price
      case price

      // Push
      case registerPush
      case unregisterPush
      case pushDevices

      // Mobile permissions
      case mobilePermissions
      case mobilePermissionsForWallet(walletId: UUID)
      case pendingApprovals
  }
  ```
- [ ] Implement path, method, and body for each endpoint

### 2.4 API Models
**Directory**: `Core/Network/Models/`

Create Codable models for API requests/responses:

- [ ] `AuthModels.swift`:
  - LoginRequest, LoginResponse
  - RefreshRequest, RefreshResponse
  - User, UserPreferences

- [ ] `WalletModels.swift`:
  - Wallet, WalletStats
  - Network (mainnet/testnet/signet)
  - ScriptType (p2wpkh, p2wsh, p2tr, etc.)

- [ ] `TransactionModels.swift`:
  - Transaction, TransactionInput, TransactionOutput
  - TransactionStatus, TransactionType

- [ ] `AddressModels.swift`:
  - Address, AddressType

- [ ] `UTXOModels.swift`:
  - UTXO

- [ ] `LabelModels.swift`:
  - Label, LabelType

- [ ] `BitcoinModels.swift`:
  - BitcoinStatus, FeeEstimates

- [ ] `PriceModels.swift`:
  - PriceResponse

- [ ] `PermissionModels.swift`:
  - MobilePermission, PermissionError
  - PendingApproval

- [ ] `ErrorModels.swift`:
  - APIError with error codes (PERMISSION_DENIED, TIME_RESTRICTED, etc.)

---

## 3. Security Infrastructure

### 3.1 Keychain Service
**File**: `Core/Security/KeychainService.swift`

- [ ] Create KeychainService for secure storage:
  - Save/retrieve/delete generic items
  - Use `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
  - Support for storing:
    - JWT access token
    - JWT refresh token
    - Gateway URL
    - User preferences

### 3.2 Biometric Authentication
**File**: `Core/Security/BiometricAuth.swift`

- [ ] Create BiometricAuth service:
  - Check biometric availability (Face ID / Touch ID)
  - Authenticate with biometrics
  - Handle fallback to passcode
  - Store biometric enrollment status
- [ ] Add `NSFaceIDUsageDescription` to Info.plist

### 3.3 Secure Storage
**File**: `Core/Security/SecureStorage.swift`

- [ ] Create SecureStorage wrapper combining:
  - Keychain for sensitive data (tokens)
  - UserDefaults for non-sensitive preferences
  - Encrypted file storage for larger data (if needed)

### 3.4 Jailbreak Detection
**File**: `Core/Security/JailbreakDetection.swift`

- [ ] Integrate IOSSecuritySuite
- [ ] Create detection service that checks on app launch
- [ ] Define behavior when jailbreak detected (warn, not block)

### 3.5 Session Manager
**File**: `Core/Security/SessionManager.swift`

- [ ] Create SessionManager to handle:
  - Login state
  - Token refresh logic
  - Auto-logout on token expiry
  - Secure session cleanup on logout

---

## 4. Permissions Layer

### 4.1 Permission Manager
**File**: `Core/Permissions/PermissionManager.swift`

- [ ] Create PermissionManager to:
  - Fetch permissions on login
  - Cache permissions locally
  - Check permissions before actions
  - Handle permission errors gracefully

### 4.2 Permission Models
**File**: `Core/Permissions/PermissionModels.swift`

- [ ] Create local permission types:
  - WalletPermission (view, receive, send, manageDevices)
  - SpendingLimits (maxPerTx, dailyLimit, remaining)
  - TimeRestrictions (allowedDays, startTime, endTime, nextAllowedTime)
  - PermissionStatus (allowed, restricted, requiresApproval)

---

## 5. App State Management

### 5.1 App State
**File**: `App/AppState.swift`

- [ ] Create AppState ObservableObject:
  - `isAuthenticated: Bool`
  - `isLocked: Bool` (for biometric lock)
  - `currentUser: User?`
  - `gatewayURL: URL?`
  - `networkMode: Network` (mainnet/testnet)

### 5.2 App Delegate
**File**: `App/AppDelegate.swift`

- [ ] Configure for push notifications (basic setup)
- [ ] Handle app lifecycle for security:
  - Lock app on background (after timeout)
  - Clear sensitive data from memory on terminate

### 5.3 Main App Entry
**File**: `App/SanctuaryApp.swift`

- [ ] Set up app entry point
- [ ] Configure environment objects
- [ ] Implement root view switching:
  - Onboarding (if not configured)
  - Lock screen (if locked)
  - Main app (if authenticated)

---

## 6. Onboarding Feature

### 6.1 Welcome Screen
**File**: `Features/Onboarding/WelcomeView.swift`

- [ ] Create welcome screen with:
  - App logo/branding
  - Brief description
  - "Get Started" button
  - Version number

### 6.2 Server Setup Screen
**File**: `Features/Onboarding/ServerSetupView.swift`

- [ ] Create server configuration screen:
  - Gateway URL input field
  - URL validation
  - Connection test button
  - Error display
  - Network selector (mainnet/testnet/signet)

### 6.3 Login Screen
**File**: `Features/Onboarding/LoginView.swift`

- [ ] Create login screen:
  - Username field
  - Password field (secure)
  - Login button with loading state
  - Error display
  - "Create Account" link (optional, if registration enabled)

### 6.4 Biometric Enrollment Screen
**File**: `Features/Onboarding/BiometricEnrollmentView.swift`

- [ ] Create biometric setup screen:
  - Explain benefits
  - "Enable Face ID/Touch ID" button
  - "Skip" option
  - Success confirmation

### 6.5 Passcode Setup Screen
**File**: `Features/Onboarding/PasscodeSetupView.swift`

- [ ] Create passcode setup screen:
  - 6-digit PIN entry
  - Confirmation entry
  - Error handling for mismatch
  - Success → proceed to main app

### 6.6 Lock Screen
**File**: `Features/Onboarding/LockScreenView.swift`

- [ ] Create lock screen:
  - Biometric prompt on appear
  - Passcode fallback option
  - "Forgot Passcode" → logout

### 6.7 Onboarding Coordinator
**File**: `Features/Onboarding/OnboardingCoordinator.swift`

- [ ] Create coordinator to manage onboarding flow:
  - Track current step
  - Handle navigation
  - Persist completion status

---

## 7. Shared Components

### 7.1 UI Components
**Directory**: `Shared/Components/`

- [ ] `LoadingButton.swift` - Button with loading state
- [ ] `SecureTextField.swift` - Password field with show/hide
- [ ] `ErrorBanner.swift` - Dismissible error display
- [ ] `PasscodeField.swift` - 6-digit PIN entry

### 7.2 Extensions
**Directory**: `Shared/Extensions/`

- [ ] `View+Extensions.swift` - Common view modifiers
- [ ] `String+Extensions.swift` - Validation helpers
- [ ] `URL+Extensions.swift` - URL validation

### 7.3 Utilities
**Directory**: `Shared/Utilities/`

- [ ] `Logger.swift` - Logging wrapper (disabled in release)
- [ ] `Constants.swift` - App constants

---

## 8. Info.plist Configuration

- [ ] Add `NSFaceIDUsageDescription` for Face ID
- [ ] Add `ITSAppUsesNonExemptEncryption` = NO (if no custom crypto)
- [ ] Configure URL schemes (for deep linking later)
- [ ] Add App Transport Security exceptions if needed for dev

---

## 9. Testing

### 9.1 Unit Tests
- [ ] Test APIClient request building
- [ ] Test KeychainService save/retrieve/delete
- [ ] Test BiometricAuth availability check
- [ ] Test SessionManager token refresh logic
- [ ] Test PermissionManager caching

### 9.2 UI Tests
- [ ] Test onboarding flow completion
- [ ] Test login success/failure
- [ ] Test biometric enrollment
- [ ] Test lock screen unlock

---

## 10. Verification Checklist

Before moving to Phase 2, verify:

- [ ] App launches without crashes
- [ ] Can configure gateway URL
- [ ] Can login with valid credentials
- [ ] JWT token stored securely in Keychain
- [ ] Biometric auth works (simulator: enrolled)
- [ ] Passcode setup and verification works
- [ ] App locks when backgrounded (after timeout)
- [ ] Logout clears all sensitive data
- [ ] API requests include auth headers
- [ ] 401 errors trigger re-auth flow
- [ ] Jailbreak detection shows warning (on jailbroken device)

---

## File Summary

| Category | Files to Create |
|----------|-----------------|
| App | 3 files |
| Core/Network | 4+ files |
| Core/Security | 5 files |
| Core/Permissions | 2 files |
| Features/Onboarding | 7 files |
| Shared | 8+ files |
| **Total** | ~30 files |

---

## Dependencies on Backend

Phase 1 requires these gateway endpoints (already whitelisted):
- `POST /api/v1/auth/login`
- `POST /api/v1/auth/refresh`
- `POST /api/v1/auth/logout`
- `GET /api/v1/auth/me`

Phase 1 will prepare for (but not use until backend ready):
- `GET /api/v1/mobile/permissions`
