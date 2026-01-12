# Sanctuary iOS - Development Guidelines

## Code Organization

- **Modular file structure**: Break out functions into their own modules rather than building up a single file into a large monolithic file. Prefer smaller, focused files over large ones.

- **Extensibility**: Design code with extensibility in mind. Use protocols, dependency injection, and composition to make code easy to extend without modification.

## Project Structure

- Follow the existing directory structure under `Sanctuary/`
- Core infrastructure goes in `Core/`
- Feature-specific code goes in `Features/`
- Shared components go in `Shared/`

## Architecture

- Use MVVM with SwiftUI
- Use `@Observable` macro for view models (iOS 17+)
- Use SwiftData for local persistence
- Use async/await for networking

## Security

- Store sensitive data in Keychain only
- Never log sensitive information
- Use biometric authentication where appropriate
